package commonv1_test

import (
	"encoding/json"
	"strings"
	"testing"

	"google.golang.org/protobuf/encoding/protojson"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/descriptorpb"

	commonv1 "github.com/antinvestor/common/v3/v1"
)

func TestAdminManifestExtension_RoundTripsOnServiceOptions(t *testing.T) {
	want := &commonv1.AdminManifest{
		SchemaVersion: 1,
		Service:       "service_checkout",
		AudiencePath:  "/checkout",
		Wizards: []*commonv1.Wizard{{
			Id:    "payments",
			Scope: commonv1.Scope_PARTITION,
			Check: &commonv1.Rpc{Procedure: "/checkout.v1.CheckoutService/Check"},
			Steps: []*commonv1.Step{{
				Id:     "keys",
				Fields: []*commonv1.Field{{Path: "secret", Type: commonv1.FieldType_SECRET, Required: true}},
			}},
		}},
	}
	opts := &descriptorpb.ServiceOptions{}
	proto.SetExtension(opts, commonv1.E_AdminManifest, want)

	wire, err := proto.Marshal(opts)
	if err != nil {
		t.Fatalf("marshal: %v", err)
	}
	got := &descriptorpb.ServiceOptions{}
	if err := proto.Unmarshal(wire, got); err != nil {
		t.Fatalf("unmarshal: %v", err)
	}
	m, ok := proto.GetExtension(got, commonv1.E_AdminManifest).(*commonv1.AdminManifest)
	if !ok || !proto.Equal(m, want) {
		t.Fatalf("manifest did not round trip: %v", m)
	}
	if n := commonv1.E_AdminManifest.TypeDescriptor().Number(); n != 50001 {
		t.Fatalf("extension number = %d, want 50001", n)
	}
}

func TestAdminManifest_JSONUsesDesignEnumNames(t *testing.T) {
	out, err := protojson.Marshal(&commonv1.Wizard{
		Scope: commonv1.Scope_PLATFORM,
		Steps: []*commonv1.Step{{Fields: []*commonv1.Field{{Type: commonv1.FieldType_TEMPLATE_BODY}}}},
	})
	if err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{`"PLATFORM"`, `"TEMPLATE_BODY"`} {
		if !strings.Contains(string(out), want) {
			t.Fatalf("json %s missing %s", out, want)
		}
	}
}

func TestStandardRole_ModeratorIsSeven(t *testing.T) {
	if commonv1.StandardRole_ROLE_MODERATOR != 7 {
		t.Fatalf("ROLE_MODERATOR = %d, want 7", commonv1.StandardRole_ROLE_MODERATOR)
	}
}

// TestWizardSection_SurvivesFrameStylePublish mirrors frame's
// buildAdminRegistration: the manifest is read from the service options
// extension and protojson-marshalled with the binary's own registry. The
// section must reach the JSON body tenancy receives.
func TestWizardSection_SurvivesFrameStylePublish(t *testing.T) {
	for _, section := range []string{"payments", "members", "some-future-section"} {
		t.Run(section, func(t *testing.T) {
			opts := &descriptorpb.ServiceOptions{}
			proto.SetExtension(opts, commonv1.E_AdminManifest, &commonv1.AdminManifest{
				SchemaVersion: 1,
				Service:       "service_checkout",
				Wizards:       []*commonv1.Wizard{{Id: "w", Section: section}},
			})
			wire, err := proto.Marshal(opts)
			if err != nil {
				t.Fatalf("marshal options: %v", err)
			}
			read := &descriptorpb.ServiceOptions{}
			if err := proto.Unmarshal(wire, read); err != nil {
				t.Fatalf("unmarshal options: %v", err)
			}
			manifest := proto.GetExtension(read, commonv1.E_AdminManifest).(*commonv1.AdminManifest)

			raw, err := protojson.Marshal(manifest)
			if err != nil {
				t.Fatalf("protojson: %v", err)
			}
			var body struct {
				Wizards []map[string]any `json:"wizards"`
			}
			if err := json.Unmarshal(raw, &body); err != nil {
				t.Fatalf("decode %s: %v", raw, err)
			}
			if len(body.Wizards) != 1 || body.Wizards[0]["section"] != section {
				t.Fatalf("section %q lost in %s", section, raw)
			}
		})
	}
}

func TestWizardSection_UnsetIsOmitted(t *testing.T) {
	raw, err := protojson.Marshal(&commonv1.Wizard{Id: "w"})
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(raw), "section") {
		t.Fatalf("unset section should be omitted: %s", raw)
	}
}
