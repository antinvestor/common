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

package auditverify

import (
	"bufio"
	"crypto/ed25519"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"sort"
	"time"

	auditv1 "buf.build/gen/go/antinvestor/audit/protocolbuffers/go/audit/v1"
	"google.golang.org/protobuf/proto"
)

// KeySet maps key ids to public keys, with no rotation window. Build it
// from the bundle header, from GET /.well-known/audit-keys.json, or from a
// pinned copy. Use Keyring when keys rotate over a sequence range.
type KeySet map[string]ed25519.PublicKey

// KeySetFromProto converts published keys into a KeySet.
func KeySetFromProto(keys []*auditv1.SigningKey) (KeySet, error) {
	ks := KeySet{}
	for _, k := range keys {
		raw, err := hex.DecodeString(k.GetPublicKey())
		if err != nil || len(raw) != ed25519.PublicKeySize {
			return nil, fmt.Errorf("key %q: invalid public key", k.GetKeyId())
		}
		ks[k.GetKeyId()] = ed25519.PublicKey(raw)
	}
	return ks, nil
}

// Report is the outcome of verifying a bundle.
type Report struct {
	TenantID            string
	FirstSeq            int64
	LastSeq             int64
	EntriesVerified     int64
	CheckpointsVerified int64
	KeyIDs              []string
	// Valid is false when a break was found; Break says exactly what and where.
	Valid bool
	// Break is the typed failure. It is nil when Valid, and otherwise
	// unwraps to the class sentinel and to ErrTampered, so a caller can
	// branch with errors.Is or on Break.Class.
	Break *BreakError
	// Class and Reason mirror Break for callers that only log the outcome.
	Class           Class
	FirstInvalidSeq int64
	Reason          string
	// EndHash is the entry hash at LastSeq, for anchoring or continuation.
	EndHash string
}

// Err returns the typed failure, or nil when the bundle verified. It lets a
// caller write `if err := rep.Err(); errors.Is(err, auditverify.ErrEntryRemoved)`.
func (r *Report) Err() error {
	if r == nil || r.Break == nil {
		return nil
	}
	return r.Break
}

// Options tune verification.
type Options struct {
	// Keys overrides the keys carried in the bundle header. Use it to verify
	// against keys obtained out of band (pinned or from the well-known URL)
	// so a forged bundle cannot supply its own keys.
	Keys KeySet
	// Keyring is Keys with rotation windows, and takes precedence over it.
	Keyring *Keyring
	// TrustHeaderKeys allows the bundle's own keys when neither Keyring nor
	// Keys is set. A bundle that supplies its own keys proves only internal
	// consistency, never provenance.
	TrustHeaderKeys bool
	// Checkpoints are additional checkpoints (from ListCheckpoints or a
	// pinned anchor) that must agree with the entries in this bundle. A
	// checkpoint whose seq falls inside the verified range must name the
	// hash at that seq; one outside the range is only signature-checked.
	Checkpoints []*auditv1.AuditCheckpoint
}

// ErrNoKeys is returned when neither Options.Keys nor trusted header keys exist.
var ErrNoKeys = errors.New("auditverify: no verification keys available")

// Verify checks a bundle given as the ordered export messages.
//
// The walk starts at the header's start checkpoint (whose signature is
// checked) or at genesis when the bundle begins at seq 1. Every sequence in
// the range must be present exactly once and in order; every entry must
// link to the previous hash, re-hash under its canon_version and verify
// under a key that is registered and valid for its position. Checkpoints
// inside the range must name the hash at their sequence.
//
// A break never returns an error: it is reported in Report.Break, typed by
// class. A returned error means the bundle could not be verified at all
// (malformed, or no keys).
func Verify(msgs []*auditv1.ExportAuditEntriesResponse, opts Options) (*Report, error) {
	if len(msgs) == 0 || msgs[0].GetHeader() == nil {
		return nil, errors.New("auditverify: bundle must start with a header")
	}
	header := msgs[0].GetHeader()
	ring, err := resolveKeyring(header, opts)
	if err != nil {
		return nil, err
	}

	entries := make([]*auditv1.AuditEntryObject, 0, len(msgs)-1)
	for _, m := range msgs[1:] {
		e := m.GetEntry()
		if e == nil {
			return nil, errors.New("auditverify: unexpected non-entry message after header")
		}
		entries = append(entries, e)
	}

	rep := &Report{TenantID: header.GetTenantId(), Valid: true}
	expectSeq := int64(1)
	prevHash := ""
	if cp := header.GetStartCheckpoint(); cp != nil {
		if b := verifyCheckpointSignature(cp, ring); b != nil {
			return fail(rep, b), nil
		}
		rep.CheckpointsVerified++
		expectSeq = cp.GetSeq() + 1
		prevHash = cp.GetEntryHash()
	} else if header.GetStartSeq() > 1 {
		return nil, fmt.Errorf("auditverify: bundle starts at seq %d without a start checkpoint", header.GetStartSeq())
	}
	if header.GetStartSeq() > 0 && header.GetStartSeq() != expectSeq {
		return nil, fmt.Errorf("auditverify: header start_seq %d does not follow checkpoint seq %d", header.GetStartSeq(), expectSeq-1)
	}

	// Presence and order are decided over the whole range first, so a
	// removal, a reordering and a fork are told apart rather than all
	// surfacing as "the sequence is not what I expected".
	if b := orderBreak(entries, expectSeq); b != nil {
		return fail(rep, b), nil
	}

	hashAt := make(map[int64]string, len(entries))
	keyIDs := map[string]struct{}{}
	for _, e := range entries {
		if b := verifyEntry(e, prevHash, ring); b != nil {
			return fail(rep, b), nil
		}
		keyIDs[e.GetKeyId()] = struct{}{}
		if rep.FirstSeq == 0 {
			rep.FirstSeq = e.GetSeq()
		}
		hashAt[e.GetSeq()] = e.GetEntryHash()
		rep.LastSeq, rep.EndHash = e.GetSeq(), e.GetEntryHash()
		rep.EntriesVerified++
		prevHash = e.GetEntryHash()
		expectSeq++
	}
	// A bundle truncated at the tail leaves the walk consistent; only the
	// header's declared end exposes it.
	if end := header.GetEndSeq(); end > 0 && rep.EntriesVerified > 0 && rep.LastSeq != end {
		return fail(rep, newBreak(ClassEntryRemoved, rep.LastSeq+1,
			"header declares the range ends at seq %d but the last entry is seq %d", end, rep.LastSeq)), nil
	}

	checkpoints := append([]*auditv1.AuditCheckpoint{header.GetEndCheckpoint()}, opts.Checkpoints...)
	for _, cp := range checkpoints {
		if cp == nil {
			continue
		}
		n, b := verifyCheckpoint(cp, ring, hashAt, rep)
		if b != nil {
			return fail(rep, b), nil
		}
		rep.CheckpointsVerified += n
	}

	for k := range keyIDs {
		rep.KeyIDs = append(rep.KeyIDs, k)
	}
	sort.Strings(rep.KeyIDs)
	return rep, nil
}

// resolveKeyring picks the keys to verify with, most trusted first.
func resolveKeyring(header *auditv1.ExportAuditEntriesResponse_Header, opts Options) (*Keyring, error) {
	switch {
	case opts.Keyring != nil:
		return opts.Keyring, nil
	case opts.Keys != nil:
		return opts.Keys.Keyring(), nil
	case opts.TrustHeaderKeys:
		return KeyringFromProto(header.GetKeys())
	default:
		return nil, ErrNoKeys
	}
}

// orderBreak reports the first presence or ordering break in the range that
// starts at start: a duplicated sequence, a missing one, or a swap.
func orderBreak(entries []*auditv1.AuditEntryObject, start int64) *BreakError {
	seen := make(map[int64]string, len(entries))
	inOrder := true
	for i, e := range entries {
		seq := e.GetSeq()
		if prior, dup := seen[seq]; dup {
			if prior != e.GetEntryHash() {
				return newBreak(ClassChainForked, seq, "two different entries claim seq %d", seq)
			}
			return newBreak(ClassEntryReordered, seq, "seq %d appears twice in the bundle", seq)
		}
		seen[seq] = e.GetEntryHash()
		if seq != start+int64(i) {
			inOrder = false
		}
	}
	if inOrder {
		return nil
	}
	complete := true
	for i := range entries {
		if _, ok := seen[start+int64(i)]; !ok {
			complete = false
			break
		}
	}
	for i, e := range entries {
		want := start + int64(i)
		if e.GetSeq() == want {
			continue
		}
		if complete {
			return newBreak(ClassEntryReordered, e.GetSeq(),
				"position %d of the bundle should hold seq %d but holds seq %d", i+1, want, e.GetSeq())
		}
		return newBreak(ClassEntryRemoved, want, "seq %d is missing from the bundle", want)
	}
	return nil
}

// verifyEntry checks one entry against its predecessor's hash.
//
// The order of the checks is what makes the classes distinct: content that
// no longer matches its own hash is a modification; content that matches
// and verifies but points at a different predecessor is a fork.
func verifyEntry(e *auditv1.AuditEntryObject, prevHash string, ring *Keyring) *BreakError {
	seq := e.GetSeq()
	if e.GetCanonVersion() != CanonVersionV2 {
		return newBreak(ClassUnsupportedCanonVersion, seq, "canon_version %d is not supported", e.GetCanonVersion())
	}
	var at time.Time
	if e.GetCreatedAt() != nil {
		at = e.GetCreatedAt().AsTime()
	}
	pub, b := ring.lookup(e.GetKeyId(), seq, at)
	if b != nil {
		return b
	}
	if EntryHashV2(e, e.GetPreviousHash()) != e.GetEntryHash() {
		return newBreak(ClassEntryModified, seq, "entry_hash does not match the canonical content")
	}
	if !VerifySignature(pub, e.GetEntryHash(), e.GetSignature(), e.GetCanonVersion()) {
		sb := newBreak(ClassSignatureInvalid, seq, "signature does not verify under key %q", e.GetKeyId())
		sb.KeyID = e.GetKeyId()
		return sb
	}
	if e.GetPreviousHash() != prevHash {
		return newBreak(ClassChainForked, seq,
			"previous_hash %q names a different predecessor than the entry at seq %d (%q)",
			short(e.GetPreviousHash()), seq-1, short(prevHash))
	}
	return nil
}

// VerifyCheckpoint checks a checkpoint's signature against the keyring. It
// is the offline counterpart of the audit service's checkpointer, and is
// exported so an anchor can be checked on its own, without a bundle.
func VerifyCheckpoint(cp *auditv1.AuditCheckpoint, ring *Keyring) error {
	if b := verifyCheckpointSignature(cp, ring); b != nil {
		return b
	}
	return nil
}

func verifyCheckpointSignature(cp *auditv1.AuditCheckpoint, ring *Keyring) *BreakError {
	var at time.Time
	if cp.GetCreatedAt() != nil {
		at = cp.GetCreatedAt().AsTime()
	}
	pub, b := ring.lookup(cp.GetKeyId(), cp.GetSeq(), at)
	if b != nil {
		return b
	}
	if !VerifySignature(pub, CheckpointHash(cp), cp.GetSignature(), CanonVersionV2) {
		sb := newBreak(ClassCheckpointMismatch, cp.GetSeq(),
			"checkpoint signature does not verify under key %q", cp.GetKeyId())
		sb.KeyID = cp.GetKeyId()
		return sb
	}
	return nil
}

// verifyCheckpoint checks a checkpoint's signature and, when its sequence
// falls inside the verified range, that it commits to the hash at that
// sequence. It returns how many checkpoints it counted as verified.
func verifyCheckpoint(cp *auditv1.AuditCheckpoint, ring *Keyring, hashAt map[int64]string, rep *Report) (int64, *BreakError) {
	if rep.TenantID != "" && cp.GetTenantId() != "" && cp.GetTenantId() != rep.TenantID {
		return 0, newBreak(ClassCheckpointMismatch, cp.GetSeq(),
			"checkpoint belongs to tenant %q, the bundle to %q", cp.GetTenantId(), rep.TenantID)
	}
	if b := verifyCheckpointSignature(cp, ring); b != nil {
		return 0, b
	}
	want, inRange := hashAt[cp.GetSeq()]
	if !inRange {
		if cp.GetSeq() > rep.FirstSeq && cp.GetSeq() <= rep.LastSeq {
			return 0, newBreak(ClassCheckpointMismatch, cp.GetSeq(), "no entry at seq %d to check the checkpoint against", cp.GetSeq())
		}
		// Outside the range: the signature is all this bundle can say.
		return 1, nil
	}
	if cp.GetEntryHash() != want {
		return 0, newBreak(ClassCheckpointMismatch, cp.GetSeq(),
			"checkpoint commits to %q but the entry at seq %d hashes to %q",
			short(cp.GetEntryHash()), cp.GetSeq(), short(want))
	}
	return 1, nil
}

func short(h string) string {
	if len(h) > 12 {
		return h[:12]
	}
	return h
}

func fail(rep *Report, b *BreakError) *Report {
	rep.Valid = false
	rep.Break = b
	rep.Class = b.Class
	rep.FirstInvalidSeq = b.Seq
	rep.Reason = b.Detail
	return rep
}

// ReadBundle decodes a length-delimited stream of ExportAuditEntriesResponse
// messages (uvarint length prefix, then protobuf bytes), the format
// WriteBundle produces for files.
func ReadBundle(r io.Reader) ([]*auditv1.ExportAuditEntriesResponse, error) {
	br := bufio.NewReader(r)
	var out []*auditv1.ExportAuditEntriesResponse
	for {
		n, err := binary.ReadUvarint(br)
		if errors.Is(err, io.EOF) {
			return out, nil
		}
		if err != nil {
			return nil, fmt.Errorf("auditverify: read length: %w", err)
		}
		buf := make([]byte, n)
		if _, err = io.ReadFull(br, buf); err != nil {
			return nil, fmt.Errorf("auditverify: read message: %w", err)
		}
		msg := &auditv1.ExportAuditEntriesResponse{}
		if err = proto.Unmarshal(buf, msg); err != nil {
			return nil, fmt.Errorf("auditverify: decode message: %w", err)
		}
		out = append(out, msg)
	}
}

// WriteBundle encodes messages in the ReadBundle format.
func WriteBundle(w io.Writer, msgs []*auditv1.ExportAuditEntriesResponse) error {
	var tmp [binary.MaxVarintLen64]byte
	for _, m := range msgs {
		raw, err := proto.Marshal(m)
		if err != nil {
			return err
		}
		n := binary.PutUvarint(tmp[:], uint64(len(raw)))
		if _, err = w.Write(tmp[:n]); err != nil {
			return err
		}
		if _, err = w.Write(raw); err != nil {
			return err
		}
	}
	return nil
}

// VerifyBundle reads a bundle from r and verifies it.
func VerifyBundle(r io.Reader, opts Options) (*Report, error) {
	msgs, err := ReadBundle(r)
	if err != nil {
		return nil, err
	}
	return Verify(msgs, opts)
}
