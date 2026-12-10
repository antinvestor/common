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


package freshlogin_test

import (
	"context"
	"encoding/json"
	"strconv"
	"testing"
	"time"

	"connectrpc.com/connect/v2"
	"github.com/pitabwire/frame/v3/security"
	"github.com/stretchr/testify/require"

	"github.com/antinvestor/common/freshlogin"
)

func humanClaims(authTime any) *security.AuthenticationClaims {
	ext := map[string]any{"profile_id": "profile-1", "session_id": "login-1"}
	if authTime != nil {
		ext[freshlogin.ClaimAuthTime] = authTime
	}
	return &security.AuthenticationClaims{ProfileID: "profile-1", Roles: []string{"user"}, Ext: ext}
}

func serviceAccountClaims() *security.AuthenticationClaims {
	return &security.AuthenticationClaims{
		ProfileID: "bot-1",
		Roles:     []string{"internal"},
		Ext:       map[string]any{"profile_id": "bot-1", "service_account_id": "sa-1"},
	}
}

func verified(claims *security.AuthenticationClaims) context.Context {
	return security.VerifiedTokenClaimsToContext(context.Background(), claims)
}

func TestRequire(t *testing.T) {
	now := time.Now()
	ago := func(d time.Duration) float64 { return float64(now.Add(-d).Unix()) }

	tests := []struct {
		name   string
		ctx    context.Context
		maxAge time.Duration
		ok     bool
		want   string
	}{
		{name: "human fresh login passes", ctx: verified(humanClaims(ago(10 * time.Second))), ok: true},
		{name: "human fresh login as int64 passes", ctx: verified(humanClaims(now.Add(-time.Minute).Unix())), ok: true},
		{name: "human fresh login as json.Number passes", ctx: verified(humanClaims(json.Number(strconv.FormatInt(now.Add(-time.Minute).Unix(), 10)))), ok: true},
		{name: "human within clock skew past max age passes", ctx: verified(humanClaims(ago(5*time.Minute + 20*time.Second))), ok: true},
		{name: "human beyond max age plus skew is stale", ctx: verified(humanClaims(ago(5*time.Minute + 40*time.Second))), want: "fresh login required (max_age=300)"},
		{name: "human stale by an hour", ctx: verified(humanClaims(ago(time.Hour))), want: "fresh login required (max_age=300)"},
		{name: "human auth_time slightly in the future (skew) passes", ctx: verified(humanClaims(float64(now.Add(20 * time.Second).Unix()))), ok: true},
		{name: "human auth_time far in the future is rejected", ctx: verified(humanClaims(float64(now.Add(2 * time.Minute).Unix()))), want: "fresh login required (max_age=300)"},
		{name: "human missing auth_time is rejected", ctx: verified(humanClaims(nil)), want: "fresh login required (max_age=300)"},
		{name: "human zero auth_time is rejected", ctx: verified(humanClaims(float64(0))), want: "fresh login required (max_age=300)"},
		{name: "human non-numeric auth_time is rejected", ctx: verified(humanClaims("yesterday")), want: "fresh login required (max_age=300)"},
		{name: "custom max age is honoured and named", ctx: verified(humanClaims(ago(2 * time.Minute))), maxAge: time.Minute, want: "fresh login required (max_age=60)"},
		{name: "custom max age passes a fresher login", ctx: verified(humanClaims(ago(20 * time.Second))), maxAge: time.Minute, ok: true},
		{
			name: "root admin human with the internal role still needs a fresh login",
			ctx: verified(&security.AuthenticationClaims{
				ProfileID: "p", Roles: []string{"owner", "internal"}, Ext: map[string]any{"profile_id": "p"},
			}),
			want: "fresh login required (max_age=300)",
		},
		{name: "service account is exempt", ctx: verified(serviceAccountClaims()), ok: true},
		{name: "no verified token is rejected", ctx: context.Background(), want: "fresh login required (max_age=300)"},
		{
			name: "unverified claims alone are not trusted",
			ctx:  serviceAccountClaims().ClaimsToContext(context.Background()),
			want: "fresh login required (max_age=300)",
		},
		{
			name: "empty service_account_id is a human",
			ctx: verified(&security.AuthenticationClaims{
				ProfileID: "p", Ext: map[string]any{"service_account_id": " "},
			}),
			want: "fresh login required (max_age=300)",
		},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			err := freshlogin.Require(tc.ctx, tc.maxAge)
			if tc.ok {
				require.NoError(t, err)
				return
			}
			require.Error(t, err)
			require.Equal(t, connect.CodeUnauthenticated, connect.CodeOf(err))
			var cerr *connect.Error
			require.ErrorAs(t, err, &cerr)
			require.Equal(t, tc.want, cerr.Message())
		})
	}
}

func TestRequire_DefaultMaxAgeIsFiveMinutes(t *testing.T) {
	require.Equal(t, 5*time.Minute, freshlogin.DefaultMaxAge)
}
