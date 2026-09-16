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

// Command auditverify verifies an exported audit chain offline.
//
//	auditverify -keys audit-keys.json export.bin
//	auditverify -trust-header-keys export.bin      # consistency only
//
// The bundle is the length-delimited stream of ExportAuditEntriesResponse
// messages that ExportAuditEntries produces; "-" reads it from stdin. The
// key file is the audit service's GET /.well-known/audit-keys.json, which
// may be extended locally with from_seq/to_seq rotation windows.
//
// Exit codes: 0 the chain verifies, 1 it does not (the break is printed
// with its class and sequence), 2 the bundle could not be read at all.
package main

import (
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"

	"github.com/antinvestor/common/auditverify"
)

const (
	exitVerified = 0
	exitTampered = 1
	exitUsage    = 2
)

func main() {
	os.Exit(run(os.Args[1:], os.Stdout, os.Stderr))
}

func run(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("auditverify", flag.ContinueOnError)
	fs.SetOutput(stderr)
	keysPath := fs.String("keys", "", "path to the published audit keys (audit-keys.json); the only trustworthy source")
	trustHeader := fs.Bool("trust-header-keys", false,
		"verify with the keys the bundle itself carries; proves internal consistency only, never provenance")
	asJSON := fs.Bool("json", false, "print the report as JSON")
	fs.Usage = func() {
		writef(stderr, "usage: auditverify [-keys audit-keys.json] [-trust-header-keys] [-json] <bundle|->\n\n")
		fs.PrintDefaults()
	}
	if err := fs.Parse(args); err != nil {
		return exitUsage
	}
	if fs.NArg() != 1 {
		fs.Usage()
		return exitUsage
	}
	if *keysPath == "" && !*trustHeader {
		writef(stderr, "auditverify: -keys is required (or -trust-header-keys to check consistency only)\n")
		return exitUsage
	}

	opts := auditverify.Options{TrustHeaderKeys: *trustHeader}
	if *keysPath != "" {
		ring, err := loadKeys(*keysPath)
		if err != nil {
			writef(stderr, "auditverify: %v\n", err)
			return exitUsage
		}
		opts.Keyring = ring
	}

	bundle, err := open(fs.Arg(0))
	if err != nil {
		writef(stderr, "auditverify: %v\n", err)
		return exitUsage
	}
	defer func() { _ = bundle.Close() }()

	rep, err := auditverify.VerifyBundle(bundle, opts)
	if err != nil {
		writef(stderr, "auditverify: %v\n", err)
		if errors.Is(err, auditverify.ErrNoKeys) {
			return exitUsage
		}
		return exitUsage
	}
	return report(rep, *asJSON, stdout, stderr)
}

// writef writes to a report stream. A failure to print the report cannot
// change the verdict, so the error is deliberately dropped.
func writef(w io.Writer, format string, args ...any) {
	_, _ = fmt.Fprintf(w, format, args...)
}

func loadKeys(path string) (*auditverify.Keyring, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer func() { _ = f.Close() }()
	return auditverify.ParseKeyring(f)
}

func open(path string) (*os.File, error) {
	if path == "-" {
		return os.Stdin, nil
	}
	return os.Open(path)
}

// output is the -json shape; it is stable enough for a CI gate to parse.
type output struct {
	Valid               bool     `json:"valid"`
	TenantID            string   `json:"tenant_id"`
	FirstSeq            int64    `json:"first_seq"`
	LastSeq             int64    `json:"last_seq"`
	EntriesVerified     int64    `json:"entries_verified"`
	CheckpointsVerified int64    `json:"checkpoints_verified"`
	KeyIDs              []string `json:"key_ids"`
	EndHash             string   `json:"end_hash"`
	Class               string   `json:"class,omitempty"`
	FirstInvalidSeq     int64    `json:"first_invalid_seq,omitempty"`
	Reason              string   `json:"reason,omitempty"`
}

func report(rep *auditverify.Report, asJSON bool, stdout, stderr io.Writer) int {
	if asJSON {
		out := output{
			Valid: rep.Valid, TenantID: rep.TenantID, FirstSeq: rep.FirstSeq, LastSeq: rep.LastSeq,
			EntriesVerified: rep.EntriesVerified, CheckpointsVerified: rep.CheckpointsVerified,
			KeyIDs: rep.KeyIDs, EndHash: rep.EndHash, Class: string(rep.Class),
			FirstInvalidSeq: rep.FirstInvalidSeq, Reason: rep.Reason,
		}
		enc := json.NewEncoder(stdout)
		enc.SetIndent("", "  ")
		if err := enc.Encode(out); err != nil {
			writef(stderr, "auditverify: %v\n", err)
			return exitUsage
		}
	} else if rep.Valid {
		writef(stdout, "VERIFIED tenant=%s seq %d..%d entries=%d checkpoints=%d keys=%v end_hash=%s\n",
			rep.TenantID, rep.FirstSeq, rep.LastSeq, rep.EntriesVerified, rep.CheckpointsVerified, rep.KeyIDs, rep.EndHash)
	} else {
		writef(stderr, "TAMPERED tenant=%s: %v\n", rep.TenantID, rep.Err())
		writef(stderr, "  class=%s seq=%d entries verified before the break=%d\n",
			rep.Class, rep.FirstInvalidSeq, rep.EntriesVerified)
	}
	if !rep.Valid {
		return exitTampered
	}
	return exitVerified
}
