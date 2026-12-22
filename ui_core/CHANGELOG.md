## 0.10.1

- Analytics change detection: `KpiSpec` gains `comparePrevious` (also queries
  the equal-length previous window and fills `MetricValue.previousValue`,
  `trend` and `changePercent`) and `warnAbove` / `criticalAbove` /
  `warnBelow` / `criticalBelow` thresholds (`MetricValue.severity`,
  `trendIsUnhealthy`, `isNewActivity`). Metric cards color by severity and
  show new activity as `new`.
- Add `ChangeSummary`, the "what changed" strip listing the largest KPI moves
  with their previous → current values.
- `AnalyticsDashboard` gains `initialTimeRange` and shows when the data was
  last updated next to the refresh action.

## 0.10.0

- **Breaking:** built on `material_ui` instead of `package:flutter/material.dart`,
  which Flutter 3.47 deprecated. Apps must import Material from `material_ui`
  too: the two have separate `Theme` and `TextTheme` types, so a mix does not
  pick up the app's theme.
- **Breaking:** moves to `go_router` 18, `flutter_secure_storage` 11,
  `geocoding` 5 and `google_fonts` 9. `flutter_secure_storage` 11 cannot read
  data written by versions before 10.

## 0.9.0

- Add the partition configuration wizard contract: `PartitionConfigStep`
  (`check` / `plan` / `apply` / `verify`), findings with
  `ok`/`missing`/`drift`/`blocked`/`needsAttention`, plans, results,
  verifications and a JSON readiness report.
- Add `PartitionConfigWizard`: drives steps for one existing partition, per
  step or all ready steps, with the admin action kit.

## 0.8.0

- Add partition-aware admin theming: `AdminBranding` (from the shared
  `branding_*` partition properties), `AdminTheme.tune` / `AdminTheme.build`
  with readable foregrounds, and the `adminThemesProvider` /
  `adminThemeModeProvider`.
- Add the admin entry contract: `AdminEntryContext` (redirect / popup / embed,
  origin-allowlisted `return_to`, source label, partition, section, theme
  hint), `AdminEntryScope`, `AdminReturnButton` and the web/stub return
  implementation.

## 0.7.0

- Add reusable admin building blocks: `AdminAction` / `AdminActionBar`
  (permission, destructive confirmation, fresh-login step-up, busy state),
  `AdminSettingsPage` with typed text/JSON/secret/toggle/choice fields,
  validation and write-only secrets, `AdminTenantPicker`,
  `showAdminConfirmDialog`, and `freshLoginRequestProvider` for host step-up.

## 0.6.0

- **Breaking:** moves to connect-dart 2 and the protobuf 6 runtime:
  `connectrpc ^2.0.0`, `protobuf ^6.1.0`, `antinvestor_api_common ^2.0.0`,
  `fixnum ^1.1.1`. Apps that depend on ui_core must use the 2.x
  `antinvestor_api_*` SDKs; well-known types now come from
  `package:protobuf/well_known_types/...` through `antinvestor_api_common`.
  No ui_core API changes.

## 0.5.1

- `AdminEntityListPage` gains an optional `filters` slot, rendered below
  the header/search so per-page filter chips sit under the breadcrumb
  instead of floating above the page. Backwards compatible (defaults to none).

## 0.5.0

- Add `ThesaAnalyticsDataSource`, the standard `AnalyticsDataSource` backed
  by the Thesa BFF analytics API (`POST /api/analytics/query/{scalar,
  timeseries,grouped,topn}`). Takes an `AnalyticsTransport` function so each
  app plugs in its own authenticated client; ui_core stays auth-agnostic.
  Requests follow the server contract exactly (nested `time_range`, `step`
  granularity) and reserved tenancy filters (`tenant_id`/`partition_id`,
  any dot or underscore spelling) are stripped client-side — tenant scoping
  is injected server-side from the JWT.
- Add `AnalyticsQueryException` carrying the HTTP status and server error
  message for non-200 analytics responses.
- Add `ServiceAnalyticsSpec` + `KpiSpec`: a per-service metric catalog
  (KPI scalar queries, charts, top-N tables) composing the existing
  `ChartConfig`/`TableConfig` dashboard config types.
- Add `AnalyticsAggregation` enum with API wire names.
- `ChartConfig` and `TableConfig` gain optional `aggregation` and `filters`;
  `TableConfig.topN` gains `groupBy` (required by the Thesa top-N endpoint).

## 0.4.0

- Make money display helpers polymorphic over generated `Money` types from
  any service SDK (`formatMoney`, `moneyToAmountString`, `moneyCurrency`,
  `AmountDisplay.amount` now accept `dynamic`). Eliminates per-package
  `bridgeMoney`/`fmtMoney` shims.
- Add `setMoneyFields(target, amount, currencyCode)` for populating an
  existing service-specific `Money` proto in place — preferred over
  `moneyFromString` when constructing request fields.

## 0.1.0

- Initial release
- Shared design system with Stitch theme, AdminEntityListPage, analytics framework, permission system
