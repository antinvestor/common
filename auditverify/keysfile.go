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
	"bytes"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"time"
)

// KeyDocument is the JSON the audit service publishes unauthenticated at
// GET /.well-known/audit-keys.json, plus the optional sequence windows a
// verifier may pin locally. Save that response to a file and hand it to
// ParseKeyring (or cmd/auditverify -keys) to verify a bundle against keys
// the bundle did not supply.
type KeyDocument struct {
	Keys []KeyEntry `json:"keys"`
}

// KeyEntry is one published key. public_key_hex is the name the well-known
// document uses; public_key is the name the proto uses. Either is accepted.
type KeyEntry struct {
	KeyID        string     `json:"key_id"`
	Algorithm    string     `json:"algorithm"`
	PublicKeyHex string     `json:"public_key_hex,omitempty"`
	PublicKey    string     `json:"public_key,omitempty"`
	ValidFrom    *time.Time `json:"valid_from,omitempty"`
	RetiredAt    *time.Time `json:"retired_at,omitempty"`
	// FromSeq and ToSeq are the local rotation policy: the chain positions
	// this key was allowed to sign. They are not published by the service.
	FromSeq int64 `json:"from_seq,omitempty"`
	ToSeq   int64 `json:"to_seq,omitempty"`
}

// ParseKeyring reads a KeyDocument (or a bare array of KeyEntry) and builds
// the keyring to verify against.
func ParseKeyring(r io.Reader) (*Keyring, error) {
	raw, err := io.ReadAll(r)
	if err != nil {
		return nil, fmt.Errorf("auditverify: read keys: %w", err)
	}
	doc := KeyDocument{}
	trimmed := bytes.TrimLeft(raw, " \t\r\n")
	if len(trimmed) > 0 && trimmed[0] == '[' {
		if err = json.Unmarshal(raw, &doc.Keys); err != nil {
			return nil, fmt.Errorf("auditverify: parse keys: %w", err)
		}
	} else if err = json.Unmarshal(raw, &doc); err != nil {
		return nil, fmt.Errorf("auditverify: parse keys: %w", err)
	}
	if len(doc.Keys) == 0 {
		return nil, fmt.Errorf("auditverify: key document has no keys")
	}
	keys := make([]Key, 0, len(doc.Keys))
	for _, e := range doc.Keys {
		encoded := e.PublicKeyHex
		if encoded == "" {
			encoded = e.PublicKey
		}
		pub, derr := hex.DecodeString(encoded)
		if derr != nil {
			return nil, fmt.Errorf("auditverify: key %q: public key is not hex", e.KeyID)
		}
		k := Key{ID: e.KeyID, Public: pub, Algorithm: e.Algorithm, FromSeq: e.FromSeq, ToSeq: e.ToSeq}
		if e.ValidFrom != nil {
			k.NotBefore = *e.ValidFrom
		}
		if e.RetiredAt != nil {
			k.NotAfter = *e.RetiredAt
		}
		keys = append(keys, k)
	}
	return NewKeyring(keys...)
}
