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

package main

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"

	auditv1 "buf.build/gen/go/antinvestor/audit/protocolbuffers/go/audit/v1"
	"github.com/antinvestor/common/auditverify"
	"github.com/stretchr/testify/require"
	"google.golang.org/protobuf/types/known/timestamppb"
)

// writeChain produces a signed bundle file and the matching key file, and
// applies mutate to the entries before they are written.
func writeChain(t *testing.T, dir string, mutate func([]*auditv1.AuditEntryObject)) (bundlePath, keysPath string) {
	t.Helper()
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	require.NoError(t, err)

	prev := ""
	entries := make([]*auditv1.AuditEntryObject, 0, 3)
	for i := range 3 {
		e := &auditv1.AuditEntryObject{}
		e.SetTenantId("tenant")
		e.SetSeq(int64(i + 1))
		e.SetCanonVersion(auditverify.CanonVersionV2)
		e.SetProfileId("person")
		e.SetAction("create")
		e.SetResourceType("thing")
		e.SetService("svc")
		e.SetKeyId("k1")
		e.SetCreatedAt(timestamppb.New(time.Date(2026, 9, 12, 12, 0, i, 0, time.UTC)))
		e.SetPreviousHash(prev)
		e.SetEntryHash(auditverify.EntryHashV2(e, prev))
		raw, derr := hex.DecodeString(e.GetEntryHash())
		require.NoError(t, derr)
		e.SetSignature(hex.EncodeToString(ed25519.Sign(priv, raw)))
		prev = e.GetEntryHash()
		entries = append(entries, e)
	}
	if mutate != nil {
		mutate(entries)
	}

	h := &auditv1.ExportAuditEntriesResponse_Header{}
	h.SetTenantId("tenant")
	h.SetStartSeq(1)
	h.SetEndSeq(3)
	hdr := &auditv1.ExportAuditEntriesResponse{}
	hdr.SetHeader(h)
	msgs := []*auditv1.ExportAuditEntriesResponse{hdr}
	for _, e := range entries {
		m := &auditv1.ExportAuditEntriesResponse{}
		m.SetEntry(e)
		msgs = append(msgs, m)
	}

	var buf bytes.Buffer
	require.NoError(t, auditverify.WriteBundle(&buf, msgs))
	bundlePath = filepath.Join(dir, "export.bin")
	require.NoError(t, os.WriteFile(bundlePath, buf.Bytes(), 0o600))

	doc := auditverify.KeyDocument{Keys: []auditverify.KeyEntry{
		{KeyID: "k1", Algorithm: "ed25519", PublicKeyHex: hex.EncodeToString(pub)},
	}}
	raw, err := json.Marshal(doc)
	require.NoError(t, err)
	keysPath = filepath.Join(dir, "audit-keys.json")
	require.NoError(t, os.WriteFile(keysPath, raw, 0o600))
	return bundlePath, keysPath
}

func TestCLI(t *testing.T) {
	good, keys := writeChain(t, t.TempDir(), nil)
	bad, badKeys := writeChain(t, t.TempDir(), func(entries []*auditv1.AuditEntryObject) {
		entries[1].SetAction("delete")
	})

	tests := []struct {
		name string
		args []string
		code int
		out  string
	}{
		{"a sound chain verifies", []string{"-keys", keys, good}, exitVerified, "VERIFIED"},
		{"a tampered chain exits non-zero", []string{"-keys", badKeys, bad}, exitTampered, "entry_modified"},
		{"keys are required", []string{good}, exitUsage, "-keys is required"},
		{"a missing bundle is a usage error", []string{"-keys", keys, "/no/such/file"}, exitUsage, "auditverify:"},
		{"the bundle argument is required", []string{"-keys", keys}, exitUsage, "usage:"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			var stdout, stderr bytes.Buffer
			require.Equal(t, tc.code, run(tc.args, &stdout, &stderr))
			require.Contains(t, stdout.String()+stderr.String(), tc.out)
		})
	}
}

func TestCLI_JSONReport(t *testing.T) {
	good, keys := writeChain(t, t.TempDir(), nil)
	var stdout, stderr bytes.Buffer
	require.Equal(t, exitVerified, run([]string{"-keys", keys, "-json", good}, &stdout, &stderr))

	var out output
	require.NoError(t, json.Unmarshal(stdout.Bytes(), &out))
	require.True(t, out.Valid)
	require.Equal(t, "tenant", out.TenantID)
	require.Equal(t, int64(3), out.EntriesVerified)
	require.Equal(t, []string{"k1"}, out.KeyIDs)
	require.NotEmpty(t, out.EndHash)
}
