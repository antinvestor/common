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
	"crypto/ed25519"
	"encoding/hex"
	"errors"
	"fmt"
	"sort"
	"time"

	auditv1 "buf.build/gen/go/antinvestor/audit/protocolbuffers/go/audit/v1"
)

// Key is one signing key of the audit service together with the window it
// was valid for. Rotation (design G5) keeps every retired key verifiable:
// an entry signed at seq 900 by the key retired at seq 1000 still verifies
// after the successor takes over at 1001.
//
// Two independent windows may be given and both are enforced when set:
//
//   - FromSeq..ToSeq bounds the chain positions the key may sign. Zero
//     FromSeq means "from genesis", zero ToSeq means "still active". The
//     published key list carries times, not sequences, so a caller supplies
//     these from the rotation policy it pins.
//   - NotBefore..NotAfter bounds the entry time, and is what
//     KeyringFromProto reads out of SigningKey.valid_from / retired_at.
type Key struct {
	ID     string
	Public ed25519.PublicKey
	// Algorithm is informational; only ed25519 is verifiable here.
	Algorithm string

	FromSeq int64
	ToSeq   int64

	NotBefore time.Time
	NotAfter  time.Time
}

// validFor reports whether the key may have signed a chain position at a
// given time, and why not when it may not.
func (k Key) validFor(seq int64, at time.Time) error {
	if k.FromSeq > 0 && seq < k.FromSeq {
		return fmt.Errorf("key %q is valid from seq %d", k.ID, k.FromSeq)
	}
	if k.ToSeq > 0 && seq > k.ToSeq {
		return fmt.Errorf("key %q was retired after seq %d", k.ID, k.ToSeq)
	}
	if !at.IsZero() {
		if !k.NotBefore.IsZero() && at.Before(k.NotBefore) {
			return fmt.Errorf("key %q is valid from %s", k.ID, k.NotBefore.UTC().Format(time.RFC3339))
		}
		if !k.NotAfter.IsZero() && at.After(k.NotAfter) {
			return fmt.Errorf("key %q was retired at %s", k.ID, k.NotAfter.UTC().Format(time.RFC3339))
		}
	}
	return nil
}

// Keyring is the set of keys a verifier trusts. Lookup is by key id, then
// by validity, so a signature made with a key outside its window is a
// distinct failure class from a signature made with a key nobody published.
type Keyring struct {
	keys map[string]Key
}

// NewKeyring builds a keyring, rejecting malformed or duplicate keys.
func NewKeyring(keys ...Key) (*Keyring, error) {
	r := &Keyring{keys: make(map[string]Key, len(keys))}
	for _, k := range keys {
		if k.ID == "" {
			return nil, errors.New("auditverify: key with no key_id")
		}
		if len(k.Public) != ed25519.PublicKeySize {
			return nil, fmt.Errorf("auditverify: key %q: public key must be %d bytes", k.ID, ed25519.PublicKeySize)
		}
		if _, dup := r.keys[k.ID]; dup {
			return nil, fmt.Errorf("auditverify: key %q declared twice", k.ID)
		}
		r.keys[k.ID] = k
	}
	return r, nil
}

// KeyringFromProto builds a keyring from the published key list (the export
// header or GET /.well-known/audit-keys.json). Sequence windows are not on
// that wire, so keys are unbounded by sequence and bounded by
// valid_from/retired_at only.
func KeyringFromProto(keys []*auditv1.SigningKey) (*Keyring, error) {
	out := make([]Key, 0, len(keys))
	for _, k := range keys {
		raw, err := hex.DecodeString(k.GetPublicKey())
		if err != nil {
			return nil, fmt.Errorf("auditverify: key %q: public key is not hex", k.GetKeyId())
		}
		key := Key{ID: k.GetKeyId(), Public: raw, Algorithm: k.GetAlgorithm()}
		if k.GetValidFrom() != nil {
			key.NotBefore = k.GetValidFrom().AsTime()
		}
		if k.GetRetiredAt() != nil {
			key.NotAfter = k.GetRetiredAt().AsTime()
		}
		out = append(out, key)
	}
	return NewKeyring(out...)
}

// Keyring turns a plain KeySet into a keyring whose keys have no window.
func (ks KeySet) Keyring() *Keyring {
	r := &Keyring{keys: make(map[string]Key, len(ks))}
	for id, pub := range ks {
		r.keys[id] = Key{ID: id, Public: pub, Algorithm: "ed25519"}
	}
	return r
}

// IDs returns the key ids in the ring, sorted.
func (r *Keyring) IDs() []string {
	ids := make([]string, 0, len(r.keys))
	for id := range r.keys {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	return ids
}

// lookup resolves the public key that may sign position seq at time at.
func (r *Keyring) lookup(keyID string, seq int64, at time.Time) (ed25519.PublicKey, *BreakError) {
	k, ok := r.keys[keyID]
	if !ok {
		b := newBreak(ClassUnregisteredKey, seq, "key %q is not in the keyring", keyID)
		b.KeyID = keyID
		return nil, b
	}
	if err := k.validFor(seq, at); err != nil {
		b := newBreak(ClassKeyNotValidForSeq, seq, "%s", err.Error())
		b.KeyID = keyID
		return nil, b
	}
	return k.Public, nil
}
