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

/// Configuring one existing partition: the contract every capability pack
/// implements (payments, notifications, access, ...).
///
/// A step is a pure Dart object that can [check] what exists, [plan] what it
/// would change, [apply] the plan idempotently and [verify] that the
/// integration really works. The wizard shell drives the steps; hosts compose
/// them in code.
library;

/// Where one requirement stands.
enum PartitionConfigStatus {
  ok('OK'),
  missing('Missing'),
  drift('Changed'),
  blocked('Blocked'),
  needsAttention('Needs attention');

  const PartitionConfigStatus(this.label);

  final String label;

  /// Not ok and not something apply can fix.
  bool get isProblem => this != PartitionConfigStatus.ok;

  /// Apply can create or repair it.
  bool get canApply =>
      this == PartitionConfigStatus.missing ||
      this == PartitionConfigStatus.drift;
}

/// One requirement and its state (a setting, a route, a ledger account, a
/// template, a client, ...).
class PartitionConfigFinding {
  const PartitionConfigFinding({
    required this.resource,
    required this.status,
    this.detail = '',
    this.current,
    this.desired,
  });

  /// Stable name, e.g. `setting:checkout/payment_methods/default`.
  final String resource;
  final PartitionConfigStatus status;
  final String detail;

  /// What exists and what is wanted, for a reviewable diff. Never a secret.
  final Object? current;
  final Object? desired;

  bool get canApply => status.canApply;
}

/// The read-only answer of a step's [PartitionConfigStep.check].
class PartitionConfigCheck {
  const PartitionConfigCheck({this.findings = const [], this.error});

  final List<PartitionConfigFinding> findings;

  /// Set when the check itself failed (service unreachable, permission).
  final String? error;

  bool get ok =>
      error == null &&
      findings.every((f) => f.status == PartitionConfigStatus.ok);

  Map<PartitionConfigStatus, int> get counts {
    final out = <PartitionConfigStatus, int>{};
    for (final f in findings) {
      out[f.status] = (out[f.status] ?? 0) + 1;
    }
    return out;
  }
}

/// One change apply would make.
class PartitionConfigPlanItem {
  const PartitionConfigPlanItem({
    required this.action,
    required this.resource,
    this.detail = '',
  });

  /// `create`, `update`, `delete` or `noop`.
  final String action;
  final String resource;
  final String detail;
}

/// The side-effect-free answer of a step's [PartitionConfigStep.plan].
class PartitionConfigPlan {
  const PartitionConfigPlan({this.items = const [], this.note = ''});

  final List<PartitionConfigPlanItem> items;
  final String? note;

  bool get empty => items.every((i) => i.action == 'noop');
}

/// One failed resource in an apply.
class PartitionConfigFailure {
  const PartitionConfigFailure({required this.resource, required this.message});

  final String resource;
  final String message;
}

/// The answer of a step's [PartitionConfigStep.apply].
class PartitionConfigResult {
  const PartitionConfigResult({
    this.applied = const [],
    this.failed = const [],
    this.skipped = const [],
  });

  final List<String> applied;
  final List<PartitionConfigFailure> failed;
  final List<String> skipped;

  bool get ok => failed.isEmpty;
}

/// The answer of a step's [PartitionConfigStep.verify]: does the integration
/// really work?
class PartitionConfigVerification {
  const PartitionConfigVerification({
    required this.passed,
    this.checks = const [],
  });

  final bool passed;
  final List<PartitionConfigFinding> checks;
}

/// Everything a step may read: the selected partition and the clients the
/// host injected.
class PartitionConfigContext {
  const PartitionConfigContext({
    required this.tenantId,
    required this.partitionId,
    this.partitionName = '',
    this.operatorId = '',
    this.services = const {},
    this.values = const {},
  });

  final String tenantId;
  final String partitionId;
  final String partitionName;

  /// The signed-in admin (profile or service account).
  final String operatorId;

  /// Injected clients by name (`settings`, `checkout`, `tenancy`, ...).
  final Map<String, Object?> services;

  /// A snapshot of already-read values (settings, partitions).
  final Map<String, Object?> values;

  PartitionConfigContext copyWith({
    String? tenantId,
    String? partitionId,
    String? partitionName,
    String? operatorId,
    Map<String, Object?>? services,
    Map<String, Object?>? values,
  }) {
    return PartitionConfigContext(
      tenantId: tenantId ?? this.tenantId,
      partitionId: partitionId ?? this.partitionId,
      partitionName: partitionName ?? this.partitionName,
      operatorId: operatorId ?? this.operatorId,
      services: services ?? this.services,
      values: values ?? this.values,
    );
  }
}

/// The operator's choices for one run.
class PartitionConfigInput {
  const PartitionConfigInput({this.values = const {}});

  final Map<String, Object?> values;

  T? value<T>(String key) => values[key] is T ? values[key] as T : null;
}

/// A capability pack step.
///
/// Implementations live in service UI packages (`antinvestor_ui_payment`,
/// `antinvestor_ui_notification`, ...) and are composed by the host in code.
abstract class PartitionConfigStep {
  const PartitionConfigStep();

  /// Stable id, e.g. `payments.dodo`.
  String get id;

  /// Human title, e.g. "Configure Dodo payments".
  String get title;

  String get description => '';

  /// Proto-defined permissions apply needs.
  Set<String> get permissions => const {};

  /// Event names the service records for this step's changes.
  List<String> get auditEvents => const [];

  /// Read-only: present, missing or drifted, with per-resource detail.
  Future<PartitionConfigCheck> check(PartitionConfigContext context);

  /// What apply would do, with no side effects.
  Future<PartitionConfigPlan> plan(
    PartitionConfigContext context,
    PartitionConfigInput input,
  ) async => const PartitionConfigPlan();

  /// Idempotent apply of [plan].
  Future<PartitionConfigResult> apply(
    PartitionConfigContext context,
    PartitionConfigPlan plan,
  ) async => const PartitionConfigResult();

  /// Proves the integration works after apply.
  Future<PartitionConfigVerification> verify(
    PartitionConfigContext context,
  ) async => const PartitionConfigVerification(passed: true);
}

/// The state of one step in a run, for the readiness report.
class PartitionConfigStepReport {
  const PartitionConfigStepReport({
    required this.id,
    required this.title,
    required this.check,
    this.plan,
    this.result,
    this.verification,
    this.error,
  });

  final String id;
  final String title;
  final PartitionConfigCheck check;
  final PartitionConfigPlan? plan;
  final PartitionConfigResult? result;
  final PartitionConfigVerification? verification;
  final String? error;

  bool get ok => error == null && check.ok && (result?.ok ?? true);

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'ok': ok,
    'status': [
      for (final f in check.findings)
        {'resource': f.resource, 'status': f.status.name, 'detail': f.detail},
    ],
    if (error != null) 'error': error,
    if (plan != null)
      'plan': [
        for (final i in plan!.items)
          {'action': i.action, 'resource': i.resource},
      ],
    if (result != null) 'applied': result!.applied,
    if (result != null && result!.failed.isNotEmpty)
      'failed': [
        for (final f in result!.failed)
          {'resource': f.resource, 'message': f.message},
      ],
    if (verification != null) 'verified': verification!.passed,
  };
}

/// A run's readiness report.
class PartitionConfigReport {
  const PartitionConfigReport({
    required this.tenantId,
    required this.partitionId,
    required this.generatedAt,
    required this.steps,
  });

  final String tenantId;
  final String partitionId;
  final DateTime generatedAt;
  final List<PartitionConfigStepReport> steps;

  bool get ready => steps.every((s) => s.ok);

  Map<String, Object?> toJson() => {
    'tenant_id': tenantId,
    'partition_id': partitionId,
    'generated_at': generatedAt.toUtc().toIso8601String(),
    'ready': ready,
    'steps': [for (final s in steps) s.toJson()],
  };
}
