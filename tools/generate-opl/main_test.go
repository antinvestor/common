package main

import (
	"os"
	"strings"
	"testing"

	commonv1 "github.com/antinvestor/common/v1"
)

// roleModerator mirrors common.v1.StandardRole ROLE_MODERATOR = 7. The tool is
// a separate module pinned to a published common release, so the value is cast
// from its number rather than referenced by name.
const roleModerator = commonv1.StandardRole(7)

func TestGenerateOPL_EmitsModeratorRelation(t *testing.T) {
	sp := &commonv1.ServicePermissions{
		Namespace:   "service_test",
		Permissions: []string{"moderation_manage"},
	}

	out := generateOPL(sp)

	if !strings.Contains(out, "    moderator: profile_user[]\n") {
		t.Fatalf("moderator relation missing from OPL:\n%s", out)
	}
	viewer := strings.Index(out, "    viewer: profile_user[]")
	moderator := strings.Index(out, "    moderator: profile_user[]")
	member := strings.Index(out, "    member: profile_user[]")
	if !(viewer < moderator && moderator < member) {
		t.Fatalf("moderator must sit between viewer and member (viewer=%d moderator=%d member=%d)", viewer, moderator, member)
	}
}

func TestGenerateOPL_ModeratorPermitsBoundPermission(t *testing.T) {
	sp := &commonv1.ServicePermissions{
		Namespace:   "service_test",
		Permissions: []string{"moderation_manage", "other_view"},
		RoleBindings: []*commonv1.RoleBinding{
			{Role: roleModerator, Permissions: []string{"moderation_manage"}},
			{Role: commonv1.StandardRole_ROLE_OWNER, Permissions: []string{"moderation_manage", "other_view"}},
		},
	}

	out := generateOPL(sp)

	wantModeration := "    moderation_manage: (ctx: Context): boolean =>\n" +
		"      this.related.moderator.includes(ctx.subject) ||\n" +
		"      this.related.owner.includes(ctx.subject) ||\n" +
		"      this.related.granted_moderation_manage.includes(ctx.subject),\n"
	if !strings.Contains(out, wantModeration) {
		t.Fatalf("moderation_manage permit wrong, got:\n%s", out)
	}
	if strings.Contains(out[strings.Index(out, "    other_view:"):], "moderator") {
		t.Fatalf("moderator leaked into other_view permit:\n%s", out)
	}
}

func TestGenerateOPL_MatchesGolden(t *testing.T) {
	sp := &commonv1.ServicePermissions{
		Namespace:   "service_widgets",
		Permissions: []string{"widget_view", "widget_moderate"},
		RoleBindings: []*commonv1.RoleBinding{
			{Role: commonv1.StandardRole_ROLE_OWNER, Permissions: []string{"widget_view", "widget_moderate"}},
			{Role: roleModerator, Permissions: []string{"widget_moderate", "widget_view"}},
			{Role: commonv1.StandardRole_ROLE_MEMBER, Permissions: []string{"widget_view"}},
		},
	}

	want, err := os.ReadFile("testdata/service_widgets.opl.ts.golden")
	if err != nil {
		t.Fatalf("read golden: %v", err)
	}
	if got := generateOPL(sp); got != string(want) {
		t.Fatalf("OPL differs from golden file.\n--- got ---\n%s\n--- want ---\n%s", got, want)
	}
}
