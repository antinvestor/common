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
	"crypto/rand"
	"encoding/hex"
	"strings"
)

// Class is the audit class of an RPC: how much the producer owes the chain
// before it may act. It is a plain string so this package stays free of any
// one caller's proto; a caller whose IDL carries the class (GFOS declares
// stawi.v1.audit_class on every method) maps its enum onto these values,
// whose names are the enum's names.
type Class string

// The classes.
const (
	// ClassRequired: the entry must be durably accepted before the handler
	// runs. A refusal fails the RPC closed unless the caller installed a
	// FailureHandler that can park the entry durably instead.
	ClassRequired Class = "AUDIT_REQUIRED"
	// ClassBestEffort: the entry is recorded after the handler; a refusal is
	// logged, counted and handed to the FailureHandler, never propagated.
	ClassBestEffort Class = "AUDIT_BEST_EFFORT"
	// ClassNotApplicable: never audited.
	ClassNotApplicable Class = "AUDIT_NOT_APPLICABLE"
)

// Phase places an entry relative to the command it records. Because a
// required entry is accepted before the work happens, every command writes
// a REQUESTED entry and then a linked COMPLETED or FAILED one, so an entry
// without an outcome reads as "asked, not done" and never as "done".
type Phase string

// The phases.
const (
	PhaseRequested Phase = "REQUESTED"
	PhaseCompleted Phase = "COMPLETED"
	PhaseFailed    Phase = "FAILED"
)

// Reserved detail keys. The audit v1 wire has no columns for the class, the
// phase or the link between a request and its outcome, so they travel in
// details under these exact names. They are exported because the audit
// service, the offline verifier and every producer must agree on them; do
// not use them for anything else.
const (
	DetailClass         = "class"
	DetailPhase         = "phase"
	DetailLinkedEntryID = "linked_entry_id"
	DetailSigningKeyID  = "signing_key_id"
	DetailTenantID      = "tenant_id"
	DetailPartitionID   = "partition_id"
)

// WithClass declares the audit class of the call in progress. It overrides
// the interceptor's Classifier for this call, which is how a handler that
// discovers it is doing something weightier than its method declares (an
// override, a manual adjustment) raises its own bar.
func WithClass(ctx context.Context, class Class) context.Context {
	ctx, e := ensureEntry(ctx)
	e.Class = class
	return ctx
}

// ClassFromContext returns the class set by WithClass, if any.
func ClassFromContext(ctx context.Context) Class {
	e := entryFromContext(ctx)
	if e == nil {
		return ""
	}
	return e.Class
}

// WithPhase places the entry in the request/outcome pair. The interceptor
// sets it for the entries it produces; a handler that records an entry of
// its own sets it directly.
func WithPhase(ctx context.Context, phase Phase) context.Context {
	ctx, e := ensureEntry(ctx)
	e.Phase = phase
	return ctx
}

// WithLinkedEntry names the entry this one is the outcome of, so a reader
// can pair a REQUESTED entry with its COMPLETED or FAILED one. The
// interceptor links the pairs it produces; a handler that splits a command
// across entries links them itself.
func WithLinkedEntry(ctx context.Context, entryID string) context.Context {
	ctx, e := ensureEntry(ctx)
	e.LinkedEntryID = entryID
	return ctx
}

// WithSigningKey asks the audit service to chain this entry under a named
// signing key. It is a request, not a guarantee: the service signs with the
// key it has active and records the key_id it actually used, which is what
// the verifier checks. Use it when a tenant pins its own key.
func WithSigningKey(ctx context.Context, keyID string) context.Context {
	ctx, e := ensureEntry(ctx)
	e.SigningKeyID = keyID
	return ctx
}

// WithTenant names the tenant and partition the entry belongs to, for the
// callers whose context carries no claims: an outbox drain replaying an
// entry recorded under a request that has long finished, or a setup job. A
// live request never needs it — the audit service takes the tenant from the
// caller's token and ignores anything else.
func WithTenant(ctx context.Context, tenantID, partitionID string) context.Context {
	ctx, e := ensureEntry(ctx)
	e.TenantID = tenantID
	e.PartitionID = partitionID
	return ctx
}

// newEntryID mints an idempotency key for an entry the interceptor creates,
// so a REQUESTED entry can be named by the outcome that links to it.
func newEntryID() string {
	var b [16]byte
	if _, err := rand.Read(b[:]); err != nil {
		return ""
	}
	return hex.EncodeToString(b[:])
}

// classDetails adds the reserved keys an entry carries, skipping the empty ones.
func classDetails(e *Entry, details map[string]any) {
	if e == nil {
		return
	}
	for k, v := range map[string]string{
		DetailClass:         string(e.Class),
		DetailPhase:         string(e.Phase),
		DetailLinkedEntryID: e.LinkedEntryID,
		DetailSigningKeyID:  e.SigningKeyID,
		DetailTenantID:      e.TenantID,
		DetailPartitionID:   e.PartitionID,
	} {
		if strings.TrimSpace(v) != "" {
			details[k] = v
		}
	}
}
