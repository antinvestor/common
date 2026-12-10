package commonv1_test

import (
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
