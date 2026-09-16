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

package audit_test

import (
	"context"
	"errors"
	"sync"
	"testing"

	auditv1 "buf.build/gen/go/antinvestor/audit/protocolbuffers/go/audit/v1"
	"connectrpc.com/connect"
	"github.com/antinvestor/common/audit"
	"github.com/stretchr/testify/require"
)

const (
	mutatingProcedure = "/audit.v1.AuditService/RegisterAuditManifest"
	readProcedure     = "/audit.v1.AuditService/GetAuditManifest"
)

func detail(e *auditv1.CreateAuditEntryRequest, key string) string {
	v, _ := e.GetDetails().AsMap()[key].(string)
	return v
}

func TestInterceptor_RequiredRecordsRequestThenLinkedOutcome(t *testing.T) {
	for _, tc := range []struct {
		name      string
		handleErr error
		wantPhase string
	}{
		{name: "a command that succeeds", wantPhase: string(audit.PhaseCompleted)},
		{name: "a command that fails", handleErr: errors.New("nope"), wantPhase: string(audit.PhaseFailed)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			svc, client := newAuditServer(t)
			interceptor := audit.NewInterceptorWithOptions("service_loans", client,
				audit.WithClassMap(map[string]audit.Class{mutatingProcedure: audit.ClassRequired}))
			p := newProducer(t, interceptor, func(ctx context.Context) error {
				// The handler's enrichment lands on the outcome entry; the
				// request entry was already in the chain before it ran.
				audit.WithResource(ctx, "loan", "loan-1")
				return tc.handleErr
			})

			_, err := p.RegisterAuditManifest(context.Background(), mutating("person-1", "user", ""))
			if tc.handleErr != nil {
				require.Error(t, err)
			} else {
				require.NoError(t, err)
			}

			got := svc.entries()
			require.Len(t, got, 2, "a required command writes a request and an outcome")
			request, outcome := got[0], got[1]

			require.Equal(t, string(audit.ClassRequired), detail(request, audit.DetailClass))
			require.Equal(t, string(audit.PhaseRequested), detail(request, audit.DetailPhase))
			require.NotEmpty(t, request.GetEntryId())
			require.Empty(t, detail(request, audit.DetailLinkedEntryID))
			require.Empty(t, request.GetResourceId(), "the handler had not run yet")

			require.Equal(t, string(audit.ClassBestEffort), detail(outcome, audit.DetailClass))
			require.Equal(t, tc.wantPhase, detail(outcome, audit.DetailPhase))
			require.Equal(t, request.GetEntryId(), detail(outcome, audit.DetailLinkedEntryID),
				"the outcome names the request it answers")
			require.NotEqual(t, request.GetEntryId(), outcome.GetEntryId())
			require.Equal(t, "loan-1", outcome.GetResourceId())
		})
	}
}

func TestInterceptor_RequiredFailsClosedWhenTheIntakeRefuses(t *testing.T) {
	svc, client := newAuditServer(t)
	svc.fail = true
	handlerRan := false
	interceptor := audit.NewInterceptorWithOptions("service_loans", client,
		audit.WithClassMap(map[string]audit.Class{mutatingProcedure: audit.ClassRequired}))
	p := newProducer(t, interceptor, func(_ context.Context) error {
		handlerRan = true
		return nil
	})

	_, err := p.RegisterAuditManifest(context.Background(), mutating("person-1", "user", ""))
	require.Error(t, err)
	require.Equal(t, connect.CodeUnavailable, connect.CodeOf(err))
	require.False(t, handlerRan, "the command must not run when the chain did not take the request")
}

// parking stands in for a durable audit outbox: the producer takes the
// entry itself, so the command proceeds.
type parking struct {
	mu     sync.Mutex
	parked []*auditv1.CreateAuditEntryRequest
}

func (p *parking) Park(_ context.Context, req *auditv1.CreateAuditEntryRequest, _ audit.Class, _ error) error {
	p.mu.Lock()
	defer p.mu.Unlock()
	p.parked = append(p.parked, req)
	return nil
}

func (p *parking) count() int {
	p.mu.Lock()
	defer p.mu.Unlock()
	return len(p.parked)
}

func TestInterceptor_FailureHandlerParksInsteadOfFailingClosed(t *testing.T) {
	svc, client := newAuditServer(t)
	svc.fail = true
	outbox := &parking{}
	handlerRan := false
	interceptor := audit.NewInterceptorWithOptions("service_loans", client,
		audit.WithClassMap(map[string]audit.Class{mutatingProcedure: audit.ClassRequired}),
		audit.WithFailureHandler(outbox.Park))
	p := newProducer(t, interceptor, func(_ context.Context) error {
		handlerRan = true
		return nil
	})

	_, err := p.RegisterAuditManifest(context.Background(), mutating("person-1", "user", ""))
	require.NoError(t, err)
	require.True(t, handlerRan, "a parked entry lets the command proceed")
	require.Equal(t, 2, outbox.count(), "the request and its outcome are both parked")
	require.Equal(t, string(audit.ClassRequired), detail(outbox.parked[0], audit.DetailClass))
	require.Equal(t, string(audit.ClassBestEffort), detail(outbox.parked[1], audit.DetailClass))
}

func TestInterceptor_ClassMapGovernsWhatIsRecorded(t *testing.T) {
	cases := []struct {
		name      string
		classes   map[string]audit.Class
		read      bool
		wantCount int
	}{
		{name: "not applicable is never recorded", classes: map[string]audit.Class{mutatingProcedure: audit.ClassNotApplicable}},
		{name: "best effort records one entry", classes: map[string]audit.Class{mutatingProcedure: audit.ClassBestEffort}, wantCount: 1},
		{name: "required records two", classes: map[string]audit.Class{mutatingProcedure: audit.ClassRequired}, wantCount: 2},
		{
			name:    "a read declared required is recorded even though it is idempotent",
			classes: map[string]audit.Class{readProcedure: audit.ClassRequired}, read: true, wantCount: 2,
		},
		{name: "an unclassified read still falls through to the skip rule", classes: map[string]audit.Class{}, read: true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			svc, client := newAuditServer(t)
			interceptor := audit.NewInterceptorWithOptions("service_loans", client, audit.WithClassMap(tc.classes))
			p := newProducer(t, interceptor, func(_ context.Context) error { return nil })

			var err error
			if tc.read {
				r := connect.NewRequest(&auditv1.GetAuditManifestRequest{})
				r.Header().Set("X-Profile", "person-1")
				_, err = p.GetAuditManifest(context.Background(), r)
			} else {
				_, err = p.RegisterAuditManifest(context.Background(), mutating("person-1", "user", ""))
			}
			require.NoError(t, err)
			require.Len(t, svc.entries(), tc.wantCount)
		})
	}
}

func TestInterceptor_KeyAndTenantSelection(t *testing.T) {
	svc, client := newAuditServer(t)
	interceptor := audit.NewInterceptorWithOptions("service_loans", client,
		audit.WithDefaultSigningKey("tenant-key-1"),
		audit.WithDefaultTenant("t-default", "p-default"))
	p := newProducer(t, interceptor, func(ctx context.Context) error {
		// A handler overrides the interceptor-wide selection per call.
		audit.WithTenant(ctx, "t-replay", "p-replay")
		return nil
	})

	_, err := p.RegisterAuditManifest(context.Background(), mutating("person-1", "user", ""))
	require.NoError(t, err)

	got := svc.entries()
	require.Len(t, got, 1)
	require.Equal(t, "tenant-key-1", detail(got[0], audit.DetailSigningKeyID))
	require.Equal(t, "t-replay", detail(got[0], audit.DetailTenantID))
	require.Equal(t, "p-replay", detail(got[0], audit.DetailPartitionID))
}

func TestWithHelpers_CarryTheReservedDetailKeys(t *testing.T) {
	svc, client := newAuditServer(t)
	interceptor := audit.NewInterceptor("service_loans", client)
	p := newProducer(t, interceptor, func(ctx context.Context) error {
		audit.WithClass(ctx, audit.ClassRequired)
		audit.WithPhase(ctx, audit.PhaseCompleted)
		audit.WithLinkedEntry(ctx, "entry-abc")
		audit.WithSigningKey(ctx, "k9")
		require.Equal(t, audit.ClassRequired, audit.ClassFromContext(ctx))
		return nil
	})

	_, err := p.RegisterAuditManifest(context.Background(), mutating("person-1", "user", ""))
	require.NoError(t, err)

	got := svc.entries()
	require.Len(t, got, 1, "WithClass enriches the entry; it does not re-run the class protocol")
	require.Equal(t, string(audit.ClassRequired), detail(got[0], audit.DetailClass))
	require.Equal(t, string(audit.PhaseCompleted), detail(got[0], audit.DetailPhase))
	require.Equal(t, "entry-abc", detail(got[0], audit.DetailLinkedEntryID))
	require.Equal(t, "k9", detail(got[0], audit.DetailSigningKeyID))
}

func TestInterceptor_RequiredSkipsACallerWhoIsNotAPerson(t *testing.T) {
	svc, client := newAuditServer(t)
	svc.fail = true
	interceptor := audit.NewInterceptorWithOptions("service_loans", client,
		audit.WithClassMap(map[string]audit.Class{mutatingProcedure: audit.ClassRequired}))
	p := newProducer(t, interceptor, func(_ context.Context) error { return nil })

	// A service account with no WithOnBehalfOf is not a human action, so it
	// produces no entry and the refusing intake cannot fail it closed.
	_, err := p.RegisterAuditManifest(context.Background(), mutating("sa-profile", "system_internal", "sa-1"))
	require.NoError(t, err)
	require.Empty(t, svc.entries())
}
