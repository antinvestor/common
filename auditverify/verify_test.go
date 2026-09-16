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

package auditverify_test

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"

	auditv1 "buf.build/gen/go/antinvestor/audit/protocolbuffers/go/audit/v1"
	"github.com/antinvestor/common/auditverify"
	"github.com/stretchr/testify/require"
	"google.golang.org/protobuf/types/known/structpb"
	"google.golang.org/protobuf/types/known/timestamppb"
)

// fixtureEntry mirrors the fixture in
// service-authentication/apps/audit/service/business/canon_test.go so the
// shared golden vector proves both encoders agree.
func fixtureEntry(t *testing.T) *auditv1.AuditEntryObject {
	t.Helper()
	at := time.Date(2026, 9, 12, 10, 30, 0, 123456789, time.UTC)
	details, err := structpb.NewStruct(map[string]any{
		"z": 1, "a": "b|c", "nested": map[string]any{"y": true, "x": []any{1.5, "ü"}},
	})
	require.NoError(t, err)
	rel := &auditv1.AuditRelation{}
	rel.SetParentType("profile")
	rel.SetParentId("p1")
	rel.SetChildType("contact")
	rel.SetChildId("c1")
	rel.SetAction("added")

	e := &auditv1.AuditEntryObject{}
	e.SetTenantId("tenant")
	e.SetPartitionId("part")
	e.SetProfileId("prof|1")
	e.SetAction("create")
	e.SetResourceType("loan")
	e.SetResourceId("loan-1")
	e.SetService("service_loans")
	e.SetDetails(details)
	e.SetIpAddress("10.0.0.1")
	e.SetUserAgent("ua")
	e.SetDeviceId("dev")
	e.SetTargetProfileId("t")
	e.SetTraceId("tr")
	e.SetSeq(7)
	e.SetCanonVersion(auditverify.CanonVersionV2)
	e.SetEntryId("e-1")
	e.SetOnBehalfOf("obo")
	e.SetActorServiceAccountId("sa")
	e.SetOccurredAt(timestamppb.New(at))
	e.SetReceivedAt(timestamppb.New(at.Add(time.Second)))
	e.SetCreatedAt(timestamppb.New(at.Add(2 * time.Second)))
	e.SetIntentId("intent")
	e.SetPayloadHash("ab")
	e.SetRelations([]*auditv1.AuditRelation{rel})
	return e
}

func TestCanonical_MatchesServiceGoldenVector(t *testing.T) {
	raw, err := os.ReadFile(filepath.Join("testdata", "canon_v2", "fixture.json"))
	require.NoError(t, err)
	var golden struct {
		CanonHex  string `json:"canon_hex"`
		CanonSHA  string `json:"canon_sha256"`
		EntryHash string `json:"entry_hash_genesis"`
	}
	require.NoError(t, json.Unmarshal(raw, &golden))

	e := fixtureEntry(t)
	canon := auditverify.Canonical(e)
	sum := sha256.Sum256(canon)
	require.Equal(t, golden.CanonHex, hex.EncodeToString(canon))
	require.Equal(t, golden.CanonSHA, hex.EncodeToString(sum[:]))
	require.Equal(t, golden.EntryHash, auditverify.EntryHashV2(e, ""))
}

// chainBuilder signs a chain the way the audit service does. Rotate swaps
// the signing key mid-chain so rotation can be exercised.
type chainBuilder struct {
	pub   ed25519.PublicKey
	priv  ed25519.PrivateKey
	keyID string
	prev  string
	seq   int64
	// retired holds the keys this chain has rotated away from.
	retired []*auditv1.SigningKey
}

func newChain(t *testing.T) *chainBuilder {
	t.Helper()
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	require.NoError(t, err)
	return &chainBuilder{pub: pub, priv: priv, keyID: "k1"}
}

// rotate retires the current key and signs everything after it with a new one.
func (c *chainBuilder) rotate(t *testing.T, keyID string) {
	t.Helper()
	c.retired = append(c.retired, c.key())
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	require.NoError(t, err)
	c.pub, c.priv, c.keyID = pub, priv, keyID
}

// keys returns every key the chain has used, retired ones first.
func (c *chainBuilder) keys() []*auditv1.SigningKey {
	return append(append([]*auditv1.SigningKey{}, c.retired...), c.key())
}

func (c *chainBuilder) entry(t *testing.T, action string) *auditv1.AuditEntryObject {
	t.Helper()
	c.seq++
	e := &auditv1.AuditEntryObject{}
	e.SetTenantId("tenant")
	e.SetSeq(c.seq)
	e.SetCanonVersion(auditverify.CanonVersionV2)
	e.SetProfileId("person")
	e.SetAction(action)
	e.SetResourceType("thing")
	e.SetService("svc")
	e.SetKeyId(c.keyID)
	e.SetCreatedAt(timestamppb.New(time.Date(2026, 9, 12, 12, 0, int(c.seq), 0, time.UTC)))
	e.SetPreviousHash(c.prev)
	e.SetEntryHash(auditverify.EntryHashV2(e, c.prev))
	raw, err := hex.DecodeString(e.GetEntryHash())
	require.NoError(t, err)
	e.SetSignature(hex.EncodeToString(ed25519.Sign(c.priv, raw)))
	c.prev = e.GetEntryHash()
	return e
}

func (c *chainBuilder) checkpoint(t *testing.T, seq int64, hash string) *auditv1.AuditCheckpoint {
	t.Helper()
	cp := &auditv1.AuditCheckpoint{}
	cp.SetTenantId("tenant")
	cp.SetSeq(seq)
	cp.SetEntryHash(hash)
	cp.SetKeyId(c.keyID)
	cp.SetCreatedAt(timestamppb.New(time.Date(2026, 9, 12, 13, 0, 0, 0, time.UTC)))
	raw, err := hex.DecodeString(auditverify.CheckpointHash(cp))
	require.NoError(t, err)
	cp.SetSignature(hex.EncodeToString(ed25519.Sign(c.priv, raw)))
	return cp
}

func (c *chainBuilder) key() *auditv1.SigningKey {
	k := &auditv1.SigningKey{}
	k.SetKeyId(c.keyID)
	k.SetAlgorithm("ed25519")
	k.SetPublicKey(hex.EncodeToString(c.pub))
	return k
}

func header(start, end int64, startCP, endCP *auditv1.AuditCheckpoint, keys ...*auditv1.SigningKey) *auditv1.ExportAuditEntriesResponse {
	h := &auditv1.ExportAuditEntriesResponse_Header{}
	h.SetTenantId("tenant")
	h.SetStartSeq(start)
	h.SetEndSeq(end)
	if startCP != nil {
		h.SetStartCheckpoint(startCP)
	}
	if endCP != nil {
		h.SetEndCheckpoint(endCP)
	}
	h.SetKeys(keys)
	m := &auditv1.ExportAuditEntriesResponse{}
	m.SetHeader(h)
	return m
}

func entryMsg(e *auditv1.AuditEntryObject) *auditv1.ExportAuditEntriesResponse {
	m := &auditv1.ExportAuditEntriesResponse{}
	m.SetEntry(e)
	return m
}

// bundle assembles a header plus entries, with the chain's keys published.
func bundle(c *chainBuilder, start, end int64, startCP, endCP *auditv1.AuditCheckpoint,
	entries ...*auditv1.AuditEntryObject) []*auditv1.ExportAuditEntriesResponse {
	msgs := []*auditv1.ExportAuditEntriesResponse{header(start, end, startCP, endCP, c.keys()...)}
	for _, e := range entries {
		msgs = append(msgs, entryMsg(e))
	}
	return msgs
}

func chainOf(t *testing.T, n int) (*chainBuilder, []*auditv1.AuditEntryObject) {
	t.Helper()
	c := newChain(t)
	entries := make([]*auditv1.AuditEntryObject, 0, n)
	for i := range n {
		entries = append(entries, c.entry(t, "act-"+string(rune('a'+i))))
	}
	return c, entries
}

func TestVerify_BundleFromGenesisAndFromCheckpoint(t *testing.T) {
	c, entries := chainOf(t, 10)
	cp5 := c.checkpoint(t, 5, entries[4].GetEntryHash())
	cp10 := c.checkpoint(t, 10, entries[9].GetEntryHash())

	msgs := bundle(c, 1, 10, nil, cp10, entries...)
	rep, err := auditverify.Verify(msgs, auditverify.Options{TrustHeaderKeys: true})
	require.NoError(t, err)
	require.True(t, rep.Valid, rep.Reason)
	require.NoError(t, rep.Err())
	require.Equal(t, int64(10), rep.EntriesVerified)
	require.Equal(t, int64(1), rep.CheckpointsVerified, "end checkpoint verified")
	require.Equal(t, entries[9].GetEntryHash(), rep.EndHash)
	require.Equal(t, []string{"k1"}, rep.KeyIDs)

	// Header keys are refused unless trusted or supplied out of band.
	_, err = auditverify.Verify(msgs, auditverify.Options{})
	require.ErrorIs(t, err, auditverify.ErrNoKeys)
	rep, err = auditverify.Verify(msgs, auditverify.Options{Keys: auditverify.KeySet{"k1": c.pub}})
	require.NoError(t, err)
	require.True(t, rep.Valid)

	// From checkpoint 5: entries 6..10.
	partial := bundle(c, 6, 10, cp5, cp10, entries[5:]...)
	rep, err = auditverify.Verify(partial, auditverify.Options{TrustHeaderKeys: true})
	require.NoError(t, err)
	require.True(t, rep.Valid, rep.Reason)
	require.Equal(t, int64(5), rep.EntriesVerified)
	require.Equal(t, int64(2), rep.CheckpointsVerified)

	// A bundle that starts mid-chain without a checkpoint cannot be verified.
	_, err = auditverify.Verify(bundle(c, 6, 10, nil, nil, entries[5:]...), auditverify.Options{TrustHeaderKeys: true})
	require.Error(t, err)

	// A checkpoint held out of band must agree with the range.
	rep, err = auditverify.Verify(msgs, auditverify.Options{TrustHeaderKeys: true,
		Checkpoints: []*auditv1.AuditCheckpoint{cp5}})
	require.NoError(t, err)
	require.True(t, rep.Valid, rep.Reason)
	require.Equal(t, int64(2), rep.CheckpointsVerified)

	// File round trip.
	var buf bytes.Buffer
	require.NoError(t, auditverify.WriteBundle(&buf, msgs))
	rep, err = auditverify.VerifyBundle(&buf, auditverify.Options{TrustHeaderKeys: true})
	require.NoError(t, err)
	require.True(t, rep.Valid)
}

// TestVerify_DetectsEveryTamperClass is the adversarial table: one case per
// class in errors.go, each asserting the class, the sequence blamed, and the
// sentinel a caller branches on.
func TestVerify_DetectsEveryTamperClass(t *testing.T) {
	cases := []struct {
		name     string
		class    auditverify.Class
		sentinel error
		seq      int64
		// build returns the bundle to verify and the keys to trust (nil = header keys).
		build func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring)
	}{
		{
			name:  "a modified entry no longer hashes to its entry_hash",
			class: auditverify.ClassEntryModified, sentinel: auditverify.ErrEntryModified, seq: 3,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				entries[2].SetAction("delete")
				return bundle(c, 1, 4, nil, nil, entries...), nil
			},
		},
		{
			name:  "a removed entry leaves a hole in the sequence",
			class: auditverify.ClassEntryRemoved, sentinel: auditverify.ErrEntryRemoved, seq: 2,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				return bundle(c, 1, 4, nil, nil, entries[0], entries[2], entries[3]), nil
			},
		},
		{
			name:  "a removed tail entry contradicts the header's end_seq",
			class: auditverify.ClassEntryRemoved, sentinel: auditverify.ErrEntryRemoved, seq: 4,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				return bundle(c, 1, 4, nil, nil, entries[:3]...), nil
			},
		},
		{
			name:  "a reordered pair is told apart from a removal",
			class: auditverify.ClassEntryReordered, sentinel: auditverify.ErrEntryReordered, seq: 3,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				return bundle(c, 1, 4, nil, nil, entries[0], entries[2], entries[1], entries[3]), nil
			},
		},
		{
			name:  "a forked chain links to a different predecessor",
			class: auditverify.ClassChainForked, sentinel: auditverify.ErrChainForked, seq: 3,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 2)
				// Branch: a second, differently-worded entry 3 is signed on
				// top of a private continuation, then spliced in.
				fork := *c
				fork.entry(t, "branch-3")
				forked := fork.entry(t, "branch-4")
				forked.SetSeq(3)
				forked.SetEntryHash(auditverify.EntryHashV2(forked, forked.GetPreviousHash()))
				raw, err := hex.DecodeString(forked.GetEntryHash())
				require.NoError(t, err)
				forked.SetSignature(hex.EncodeToString(ed25519.Sign(c.priv, raw)))
				return bundle(c, 1, 3, nil, nil, entries[0], entries[1], forked), nil
			},
		},
		{
			name:  "two entries claiming one sequence are a fork",
			class: auditverify.ClassChainForked, sentinel: auditverify.ErrChainForked, seq: 2,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 3)
				twin := c.entry(t, "twin")
				twin.SetSeq(2)
				return bundle(c, 1, 3, nil, nil, entries[0], entries[1], twin), nil
			},
		},
		{
			name:  "a signature by an unregistered key is refused",
			class: auditverify.ClassUnregisteredKey, sentinel: auditverify.ErrUnregisteredKey, seq: 1,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 3)
				// The bundle publishes its own key; the verifier pins the
				// real one, so the forger's key id is simply not in the ring.
				real, err := auditverify.NewKeyring(auditverify.Key{ID: "real", Public: c.pub})
				require.NoError(t, err)
				return bundle(c, 1, 3, nil, nil, entries...), real
			},
		},
		{
			name:  "a valid key used outside its rotation window is refused",
			class: auditverify.ClassKeyNotValidForSeq, sentinel: auditverify.ErrKeyNotValidForSeq, seq: 3,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				ring, err := auditverify.NewKeyring(auditverify.Key{ID: "k1", Public: c.pub, FromSeq: 1, ToSeq: 2})
				require.NoError(t, err)
				return bundle(c, 1, 4, nil, nil, entries...), ring
			},
		},
		{
			name:  "a re-hashed entry fails the signature",
			class: auditverify.ClassSignatureInvalid, sentinel: auditverify.ErrSignatureInvalid, seq: 2,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 3)
				// The forger rewrites the content and recomputes the hash,
				// but cannot produce a signature over it.
				entries[1].SetAction("delete")
				entries[1].SetEntryHash(auditverify.EntryHashV2(entries[1], entries[1].GetPreviousHash()))
				return bundle(c, 1, 3, nil, nil, entries...), nil
			},
		},
		{
			name:  "a checkpoint that does not match its range is refused",
			class: auditverify.ClassCheckpointMismatch, sentinel: auditverify.ErrCheckpointMismatch, seq: 4,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				bad := c.checkpoint(t, 4, entries[2].GetEntryHash())
				return bundle(c, 1, 4, nil, bad, entries...), nil
			},
		},
		{
			name:  "a checkpoint for another tenant is refused",
			class: auditverify.ClassCheckpointMismatch, sentinel: auditverify.ErrCheckpointMismatch, seq: 4,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 4)
				other := c.checkpoint(t, 4, entries[3].GetEntryHash())
				other.SetTenantId("other-tenant")
				return bundle(c, 1, 4, nil, other, entries...), nil
			},
		},
		{
			name:  "an entry in an encoding this verifier cannot reproduce is refused",
			class: auditverify.ClassUnsupportedCanonVersion, sentinel: auditverify.ErrUnsupportedCanonVersion, seq: 2,
			build: func(t *testing.T) ([]*auditv1.ExportAuditEntriesResponse, *auditverify.Keyring) {
				c, entries := chainOf(t, 3)
				entries[1].SetCanonVersion(99)
				return bundle(c, 1, 3, nil, nil, entries...), nil
			},
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			msgs, ring := tc.build(t)
			rep, err := auditverify.Verify(msgs, auditverify.Options{TrustHeaderKeys: ring == nil, Keyring: ring})
			require.NoError(t, err, "a tampered bundle is a report, not an error")
			require.False(t, rep.Valid)
			require.Equal(t, tc.class, rep.Class)
			require.Equal(t, tc.seq, rep.FirstInvalidSeq)
			require.NotEmpty(t, rep.Reason)

			// The caller branches on the typed error, not on the text.
			err = rep.Err()
			require.ErrorIs(t, err, tc.sentinel)
			require.ErrorIs(t, err, auditverify.ErrTampered)
			var broken *auditverify.BreakError
			require.ErrorAs(t, err, &broken)
			require.Equal(t, tc.class, broken.Class)
			require.Equal(t, tc.seq, broken.Seq)
		})
	}
}

func TestVerify_KeyRotationKeepsHistoryVerifiable(t *testing.T) {
	// Six entries; the key rotates after the third, as it would on a real
	// rotation: the retired key must still verify seq 1..3 (design G5).
	c := newChain(t)
	entries := make([]*auditv1.AuditEntryObject, 0, 6)
	for i := range 6 {
		if i == 3 {
			c.rotate(t, "k2")
		}
		entries = append(entries, c.entry(t, "act"))
	}
	published := c.keys()
	require.Len(t, published, 2)

	ring, err := auditverify.KeyringFromProto(published)
	require.NoError(t, err)
	require.Equal(t, []string{"k1", "k2"}, ring.IDs())

	rep, err := auditverify.Verify(bundle(c, 1, 6, nil, nil, entries...), auditverify.Options{Keyring: ring})
	require.NoError(t, err)
	require.True(t, rep.Valid, rep.Reason)
	require.Equal(t, []string{"k1", "k2"}, rep.KeyIDs)

	// The same chain under the sequence windows the rotation policy pins.
	k1, k2 := published[0], published[1]
	raw1, err := hex.DecodeString(k1.GetPublicKey())
	require.NoError(t, err)
	raw2, err := hex.DecodeString(k2.GetPublicKey())
	require.NoError(t, err)
	windowed, err := auditverify.NewKeyring(
		auditverify.Key{ID: "k1", Public: raw1, FromSeq: 1, ToSeq: 3},
		auditverify.Key{ID: "k2", Public: raw2, FromSeq: 4},
	)
	require.NoError(t, err)
	rep, err = auditverify.Verify(bundle(c, 1, 6, nil, nil, entries...), auditverify.Options{Keyring: windowed})
	require.NoError(t, err)
	require.True(t, rep.Valid, rep.Reason)

	// A ring that retires k1 one entry too early catches the boundary.
	tooEarly, err := auditverify.NewKeyring(
		auditverify.Key{ID: "k1", Public: raw1, FromSeq: 1, ToSeq: 2},
		auditverify.Key{ID: "k2", Public: raw2, FromSeq: 4},
	)
	require.NoError(t, err)
	rep, err = auditverify.Verify(bundle(c, 1, 6, nil, nil, entries...), auditverify.Options{Keyring: tooEarly})
	require.NoError(t, err)
	require.ErrorIs(t, rep.Err(), auditverify.ErrKeyNotValidForSeq)
	require.Equal(t, int64(3), rep.FirstInvalidSeq)

	// Time windows come off the published key list and are enforced too.
	timed := &auditv1.SigningKey{}
	timed.SetKeyId("k1")
	timed.SetAlgorithm("ed25519")
	timed.SetPublicKey(k1.GetPublicKey())
	timed.SetRetiredAt(timestamppb.New(time.Date(2020, 1, 1, 0, 0, 0, 0, time.UTC)))
	expired, err := auditverify.KeyringFromProto([]*auditv1.SigningKey{timed, k2})
	require.NoError(t, err)
	rep, err = auditverify.Verify(bundle(c, 1, 6, nil, nil, entries...), auditverify.Options{Keyring: expired})
	require.NoError(t, err)
	require.ErrorIs(t, rep.Err(), auditverify.ErrKeyNotValidForSeq)
	require.Equal(t, int64(1), rep.FirstInvalidSeq)
}

func TestKeyring_RejectsMalformedKeys(t *testing.T) {
	_, err := auditverify.NewKeyring(auditverify.Key{ID: "", Public: make([]byte, ed25519.PublicKeySize)})
	require.Error(t, err)
	_, err = auditverify.NewKeyring(auditverify.Key{ID: "k", Public: []byte("short")})
	require.Error(t, err)
	pub := make([]byte, ed25519.PublicKeySize)
	_, err = auditverify.NewKeyring(auditverify.Key{ID: "k", Public: pub}, auditverify.Key{ID: "k", Public: pub})
	require.ErrorContains(t, err, "declared twice")
	bad := &auditv1.SigningKey{}
	bad.SetKeyId("k")
	bad.SetPublicKey("nothex")
	_, err = auditverify.KeyringFromProto([]*auditv1.SigningKey{bad})
	require.Error(t, err)
}

func TestVerifyCheckpoint_StandsAlone(t *testing.T) {
	c, entries := chainOf(t, 3)
	cp := c.checkpoint(t, 3, entries[2].GetEntryHash())
	ring, err := auditverify.KeyringFromProto(c.keys())
	require.NoError(t, err)
	require.NoError(t, auditverify.VerifyCheckpoint(cp, ring))

	cp.SetEntryHash(entries[1].GetEntryHash())
	require.ErrorIs(t, auditverify.VerifyCheckpoint(cp, ring), auditverify.ErrCheckpointMismatch)

	unknown, err := auditverify.NewKeyring(auditverify.Key{ID: "other", Public: c.pub})
	require.NoError(t, err)
	require.ErrorIs(t, auditverify.VerifyCheckpoint(cp, unknown), auditverify.ErrUnregisteredKey)
}
