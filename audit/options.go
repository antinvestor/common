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

package audit

import (
	"context"
	"fmt"

	auditv1connect "buf.build/gen/go/antinvestor/audit/connectrpc/go/audit/v1/auditv1connect"
	auditv1 "buf.build/gen/go/antinvestor/audit/protocolbuffers/go/audit/v1"
	"connectrpc.com/connect"
)

// Classifier returns the audit class in force for an RPC. Returning the
// empty class falls through to the Config skip rule, which is what the
// interceptor does when no Classifier is installed.
type Classifier func(spec connect.Spec) Class

// FailureHandler decides what happens when the audit service refuses an
// entry. It is called for every class.
//
// For ClassRequired the returned error is returned to the caller, so the
// default — fail closed with CodeUnavailable — is what a producer with no
// durable fallback wants. A producer that has one (a local audit outbox
// under a declared degraded mode) parks the entry and returns nil, and the
// command proceeds.
//
// For every other class the returned error is logged and dropped; the
// handler exists there so the same outbox catches those entries too.
type FailureHandler func(ctx context.Context, req *auditv1.CreateAuditEntryRequest, class Class, cause error) error

// FailClosed is the default FailureHandler: a refused entry fails the RPC.
func FailClosed(_ context.Context, _ *auditv1.CreateAuditEntryRequest, class Class, cause error) error {
	if class != ClassRequired {
		return cause
	}
	return connect.NewError(connect.CodeUnavailable,
		fmt.Errorf("audit intake unavailable, %s command refused: %w", class, cause))
}

// Option configures an Interceptor built by NewInterceptorWithOptions.
type Option func(*Interceptor)

// WithConfig sets the skip rule. Without it, idempotent RPCs are skipped.
func WithConfig(cfg Config) Option {
	return func(a *Interceptor) {
		if cfg != nil {
			a.config = cfg
		}
	}
}

// WithClassifier makes the interceptor class-aware: every RPC is recorded
// according to the class the classifier returns, rather than "everything
// non-idempotent, best effort". A required RPC is then recorded before its
// handler runs and its outcome is recorded after, linked to it.
func WithClassifier(c Classifier) Option {
	return func(a *Interceptor) { a.classifier = c }
}

// WithClassMap is WithClassifier for a caller that already has the classes
// keyed by Connect procedure ("/pkg.Service/Method"), which is what reading
// them off the method descriptors produces. A procedure that is absent
// falls through to the Config skip rule.
func WithClassMap(classes map[string]Class) Option {
	return WithClassifier(func(spec connect.Spec) Class { return classes[spec.Procedure] })
}

// WithFailureHandler replaces the fail-closed default; see FailureHandler.
func WithFailureHandler(h FailureHandler) Option {
	return func(a *Interceptor) {
		if h != nil {
			a.onFailure = h
		}
	}
}

// WithDefaultSigningKey asks the audit service to chain every entry this
// interceptor produces under a named key. A handler overrides it for one
// call with WithSigningKey.
func WithDefaultSigningKey(keyID string) Option {
	return func(a *Interceptor) { a.signingKeyID = keyID }
}

// WithDefaultTenant names the tenant and partition for a producer whose
// calls carry no claims (a worker draining an outbox). A live request takes
// its tenant from the caller's token; this never overrides that.
func WithDefaultTenant(tenantID, partitionID string) Option {
	return func(a *Interceptor) {
		a.tenantID, a.partitionID = tenantID, partitionID
	}
}

// NewInterceptorWithOptions creates an audit interceptor from options. It
// is the form new producers use; NewInterceptor and
// NewInterceptorWithConfig remain the shorthand for the common cases.
//
//	interceptor := audit.NewInterceptorWithOptions("finance", auditClient,
//	    audit.WithClassMap(classes),
//	    audit.WithFailureHandler(outbox.Park))
func NewInterceptorWithOptions(
	serviceName string,
	auditClient auditv1connect.AuditServiceClient,
	opts ...Option,
) connect.Interceptor {
	a := &Interceptor{
		serviceName: serviceName,
		auditClient: auditClient,
		config:      DefaultConfig{},
		onFailure:   FailClosed,
		sender:      newSender(serviceName, auditClient),
	}
	for _, opt := range opts {
		if opt != nil {
			opt(a)
		}
	}
	return a
}

// classOf resolves the class of an RPC: the classifier first, then the
// skip rule, which is the behaviour of an interceptor with no classifier.
func (a *Interceptor) classOf(spec connect.Spec) Class {
	if a.classifier != nil {
		if c := a.classifier(spec); c != "" {
			return c
		}
	}
	if a.config.AuditShouldSkipRPC(spec) {
		return ClassNotApplicable
	}
	return ClassBestEffort
}

// applyDefaults seeds an entry with the interceptor-wide selections a
// handler has not already overridden.
func (a *Interceptor) applyDefaults(e *Entry, class Class) {
	if e == nil {
		return
	}
	if e.Class == "" {
		e.Class = class
	}
	if e.SigningKeyID == "" {
		e.SigningKeyID = a.signingKeyID
	}
	if e.TenantID == "" {
		e.TenantID = a.tenantID
	}
	if e.PartitionID == "" {
		e.PartitionID = a.partitionID
	}
}
