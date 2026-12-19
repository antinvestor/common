import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

class FakeStep extends PartitionConfigStep {
  FakeStep(
    this.id, {
    List<PartitionConfigFinding> findings = const [],
    this.permissions = const {},
  }) : findings = List.of(findings);

  @override
  final String id;

  @override
  String get title => 'Step $id';

  @override
  final Set<String> permissions;

  List<PartitionConfigFinding> findings;
  int checks = 0;
  int plans = 0;
  int applies = 0;
  int verifies = 0;

  @override
  Future<PartitionConfigCheck> check(PartitionConfigContext context) async {
    checks++;
    return PartitionConfigCheck(findings: List.of(findings));
  }

  @override
  Future<PartitionConfigPlan> plan(
    PartitionConfigContext context,
    PartitionConfigInput input,
  ) async {
    plans++;
    return const PartitionConfigPlan(
      items: [PartitionConfigPlanItem(action: 'create', resource: 'r')],
    );
  }

  @override
  Future<PartitionConfigResult> apply(
    PartitionConfigContext context,
    PartitionConfigPlan plan,
  ) async {
    applies++;
    findings = const [
      PartitionConfigFinding(resource: 'r', status: PartitionConfigStatus.ok),
    ];
    return const PartitionConfigResult(applied: ['r']);
  }

  @override
  Future<PartitionConfigVerification> verify(
    PartitionConfigContext context,
  ) async {
    verifies++;
    return const PartitionConfigVerification(passed: true);
  }
}

Widget host(Widget child, {Set<String> permissions = const {}}) {
  return ProviderScope(
    overrides: [
      userPermissionsProvider.overrideWith((ref) async => permissions),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

const ctx = PartitionConfigContext(tenantId: 't1', partitionId: 'p1');

void main() {
  testWidgets('checks every step on open and shows its status', (tester) async {
    final missing = FakeStep(
      's1',
      findings: const [
        PartitionConfigFinding(
          resource: 'ledger:clr_dodo-USD',
          status: PartitionConfigStatus.missing,
        ),
      ],
    );
    final ok = FakeStep(
      's2',
      findings: const [
        PartitionConfigFinding(
          resource: 'routes:rx-p1',
          status: PartitionConfigStatus.ok,
        ),
      ],
    );
    await tester.pumpWidget(
      host(PartitionConfigWizard(context: ctx, steps: [missing, ok])),
    );
    await tester.pumpAndSettle();

    expect(missing.checks, 1);
    expect(ok.checks, 1);
    expect(find.text('Step s1'), findsOneWidget);
    expect(find.text('Missing'), findsWidgets);
    expect(find.text('OK'), findsWidgets);
  });

  testWidgets('apply plans, applies and re-checks that step', (tester) async {
    final step = FakeStep(
      's1',
      findings: const [
        PartitionConfigFinding(
          resource: 'r',
          status: PartitionConfigStatus.missing,
        ),
      ],
    );
    await tester.pumpWidget(
      host(PartitionConfigWizard(context: ctx, steps: [step])),
    );
    await tester.pumpAndSettle();

    final apply = find.byKey(const ValueKey('admin-action-s1_apply'));
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();

    expect(step.plans, 1);
    expect(step.applies, 1);
    expect(step.checks, 2, reason: 'one on open, one after apply');
    expect(find.text('OK'), findsWidgets);
  });

  testWidgets('verify runs the integration proof', (tester) async {
    final step = FakeStep(
      's1',
      findings: const [
        PartitionConfigFinding(resource: 'r', status: PartitionConfigStatus.ok),
      ],
    );
    await tester.pumpWidget(
      host(PartitionConfigWizard(context: ctx, steps: [step])),
    );
    await tester.pumpAndSettle();

    final verify = find.byKey(const ValueKey('admin-action-s1_verify'));
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await tester.pumpAndSettle();

    expect(step.verifies, 1);
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('apply ready skips ok and blocked steps', (tester) async {
    final missing = FakeStep(
      's1',
      findings: const [
        PartitionConfigFinding(
          resource: 'a',
          status: PartitionConfigStatus.missing,
        ),
      ],
    );
    final ok = FakeStep(
      's2',
      findings: const [
        PartitionConfigFinding(resource: 'b', status: PartitionConfigStatus.ok),
      ],
    );
    final blocked = FakeStep(
      's3',
      findings: const [
        PartitionConfigFinding(
          resource: 'c',
          status: PartitionConfigStatus.blocked,
        ),
      ],
    );
    await tester.pumpWidget(
      host(PartitionConfigWizard(context: ctx, steps: [missing, ok, blocked])),
    );
    await tester.pumpAndSettle();

    final run = find.byKey(const ValueKey('admin-action-apply_ready'));
    await tester.ensureVisible(run);
    await tester.tap(run);
    await tester.pumpAndSettle();

    expect(missing.applies, 1);
    expect(ok.applies, 0);
    expect(blocked.applies, 0);
  });

  testWidgets('an action needing a permission is hidden without it', (
    tester,
  ) async {
    final step = FakeStep(
      's1',
      permissions: const {'service_checkout_methods_manage'},
      findings: const [
        PartitionConfigFinding(
          resource: 'r',
          status: PartitionConfigStatus.missing,
        ),
      ],
    );
    await tester.pumpWidget(
      host(PartitionConfigWizard(context: ctx, steps: [step])),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('admin-action-s1_check')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin-action-s1_apply')), findsNothing);
  });

  testWidgets('reports readiness after each run', (tester) async {
    final step = FakeStep(
      's1',
      findings: const [
        PartitionConfigFinding(resource: 'r', status: PartitionConfigStatus.ok),
      ],
    );
    PartitionConfigReport? report;
    await tester.pumpWidget(
      host(
        PartitionConfigWizard(
          context: ctx,
          steps: [step],
          onReport: (r) => report = r,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(report, isNotNull);
    expect(report!.ready, isTrue);
    expect(report!.toJson()['partition_id'], 'p1');
  });
}
