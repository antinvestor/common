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
	"errors"
	"fmt"
)

// Class names the kind of break a verification found. It is the stable
// string a caller branches on, logs, or shows an auditor; the sentinel
// errors below carry the same taxonomy for errors.Is.
type Class string

// The tamper classes. Every break a bundle can exhibit maps to exactly one.
const (
	// ClassEntryModified: the entry re-hashes to something other than its
	// own entry_hash, so its content was changed after signing.
	ClassEntryModified Class = "entry_modified"
	// ClassEntryRemoved: a sequence number is missing from the range.
	ClassEntryRemoved Class = "entry_removed"
	// ClassEntryReordered: every sequence number is present but they do not
	// arrive in ascending order.
	ClassEntryReordered Class = "entry_reordered"
	// ClassChainForked: a validly signed entry whose previous_hash names a
	// different predecessor than the one that precedes it here, or two
	// entries claiming the same sequence with different hashes.
	ClassChainForked Class = "chain_forked"
	// ClassUnregisteredKey: the entry or checkpoint names a key_id that is
	// not in the verifier's keyring.
	ClassUnregisteredKey Class = "unregistered_key"
	// ClassKeyNotValidForSeq: the key_id is registered but was not valid for
	// this sequence number or at this entry time (rotation).
	ClassKeyNotValidForSeq Class = "key_not_valid_for_seq"
	// ClassSignatureInvalid: the signature does not verify under the key the
	// entry or checkpoint names.
	ClassSignatureInvalid Class = "signature_invalid"
	// ClassCheckpointMismatch: a checkpoint's entry_hash is not the hash of
	// the entry at its sequence, or it sits outside the range it claims.
	ClassCheckpointMismatch Class = "checkpoint_mismatch"
	// ClassUnsupportedCanonVersion: the entry declares an encoding this
	// verifier cannot reproduce.
	ClassUnsupportedCanonVersion Class = "unsupported_canon_version"
)

// ErrTampered is the root every verification failure unwraps to, so a
// caller that only needs "the chain does not verify" tests one error.
var ErrTampered = errors.New("auditverify: chain does not verify")

// One sentinel per class. Each wraps ErrTampered.
var (
	ErrEntryModified           = fmt.Errorf("%w: an entry was modified", ErrTampered)
	ErrEntryRemoved            = fmt.Errorf("%w: an entry was removed", ErrTampered)
	ErrEntryReordered          = fmt.Errorf("%w: entries were reordered", ErrTampered)
	ErrChainForked             = fmt.Errorf("%w: the chain forked", ErrTampered)
	ErrUnregisteredKey         = fmt.Errorf("%w: signed by an unregistered key", ErrTampered)
	ErrKeyNotValidForSeq       = fmt.Errorf("%w: signed by a key not valid for that position", ErrTampered)
	ErrSignatureInvalid        = fmt.Errorf("%w: a signature is invalid", ErrTampered)
	ErrCheckpointMismatch      = fmt.Errorf("%w: a checkpoint does not match its range", ErrTampered)
	ErrUnsupportedCanonVersion = fmt.Errorf("%w: unsupported canonical encoding", ErrTampered)
)

// sentinels maps a class to the error it unwraps to.
var sentinels = map[Class]error{
	ClassEntryModified:           ErrEntryModified,
	ClassEntryRemoved:            ErrEntryRemoved,
	ClassEntryReordered:          ErrEntryReordered,
	ClassChainForked:             ErrChainForked,
	ClassUnregisteredKey:         ErrUnregisteredKey,
	ClassKeyNotValidForSeq:       ErrKeyNotValidForSeq,
	ClassSignatureInvalid:        ErrSignatureInvalid,
	ClassCheckpointMismatch:      ErrCheckpointMismatch,
	ClassUnsupportedCanonVersion: ErrUnsupportedCanonVersion,
}

// BreakError is the typed failure of a verification: which class of tamper,
// at which sequence, and a human detail. It unwraps to the class sentinel
// and through it to ErrTampered.
type BreakError struct {
	Class Class
	// Seq is the chain position the break was found at (0 for a break that
	// has no position, such as a malformed header).
	Seq int64
	// Detail explains the break in words; it is never used for branching.
	Detail string
	// KeyID is set for the key and signature classes.
	KeyID string
}

func (e *BreakError) Error() string {
	if e.Seq > 0 {
		return fmt.Sprintf("auditverify: %s at seq %d: %s", e.Class, e.Seq, e.Detail)
	}
	return fmt.Sprintf("auditverify: %s: %s", e.Class, e.Detail)
}

// Unwrap maps the break to its class sentinel (and so to ErrTampered).
func (e *BreakError) Unwrap() error {
	if s, ok := sentinels[e.Class]; ok {
		return s
	}
	return ErrTampered
}

func newBreak(class Class, seq int64, format string, args ...any) *BreakError {
	return &BreakError{Class: class, Seq: seq, Detail: fmt.Sprintf(format, args...)}
}
