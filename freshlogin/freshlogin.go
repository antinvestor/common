// Copyright 2023-2026 Ant Investor Ltd
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//      http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.


// Package freshlogin enforces that a risky action follows a recent
// interactive login.
//
// service-authentication's token hook puts the time of the user's last
// interactive authentication on human access tokens as the claim auth_time
// (unix seconds; Hydra mirrors it under the JWT "ext" claim). Require reads it
// from the verified token only. Service-account tokens carry
// service_account_id, never log in interactively, and are exempt.
//
// Because service-account tokens are exempt, a service that acts on behalf of a
// user must forward that user's own access token to the service that enforces
// Require. Calling with the service's own token would bypass the check.
package freshlogin

import (
	"context"
	"encoding/json"
	"math"
	"strings"
	"time"

	"connectrpc.com/connect/v2"
	"github.com/pitabwire/frame/v3/security"
)

const (
	// ClaimAuthTime is the access-token claim holding the unix time (seconds)
	// of the user's last interactive authentication.
	ClaimAuthTime = "auth_time"
	// DefaultMaxAge is how recent a login must be when maxAge is not positive.
	DefaultMaxAge = 5 * time.Minute
	// ClockSkew is tolerated between the token issuer's clock and ours.
	ClockSkew = 30 * time.Second

	claimServiceAccountID = "service_account_id"
)

// Require returns nil when the caller authenticated interactively within
// maxAge (plus ClockSkew), or is a service account. Otherwise it returns a
// connect CodeUnauthenticated error whose message is
// "fresh login required (max_age=<seconds>)"; clients match that prefix to
// re-authenticate and retry. A non-positive maxAge means DefaultMaxAge.
func Require(ctx context.Context, maxAge time.Duration) error {
	if maxAge <= 0 {
		maxAge = DefaultMaxAge
	}
	claims := security.VerifiedTokenClaimsFromContext(ctx)
	if claims == nil {
		return required(maxAge)
	}
	if isServiceAccount(claims) {
		return nil
	}
	authTime, ok := authTimeOf(claims)
	if !ok {
		return required(maxAge)
	}
	age := time.Since(authTime)
	if age > maxAge+ClockSkew || age < -ClockSkew {
		return required(maxAge)
	}
	return nil
}

func required(maxAge time.Duration) error {
	return connect.Errorf(connect.CodeUnauthenticated,
		"fresh login required (max_age=%d)", int64(maxAge/time.Second))
}

func isServiceAccount(claims *security.AuthenticationClaims) bool {
	id, _ := claims.Ext[claimServiceAccountID].(string)
	return strings.TrimSpace(id) != ""
}

func authTimeOf(claims *security.AuthenticationClaims) (time.Time, bool) {
	var secs int64
	switch v := claims.Ext[ClaimAuthTime].(type) {
	case float64:
		if math.IsNaN(v) || math.IsInf(v, 0) {
			return time.Time{}, false
		}
		secs = int64(v)
	case int64:
		secs = v
	case int:
		secs = int64(v)
	case json.Number:
		n, err := v.Int64()
		if err != nil {
			return time.Time{}, false
		}
		secs = n
	default:
		return time.Time{}, false
	}
	if secs <= 0 {
		return time.Time{}, false
	}
	return time.Unix(secs, 0), true
}
