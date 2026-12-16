import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

void main() {
  test('a check is ok only when it has findings and all are ok', () {
    expect(const PartitionConfigCheck().ok, isTrue);
    expect(
      const PartitionConfigCheck(
        findings: [
          PartitionConfigFinding(
            resource: 'a',
            status: PartitionConfigStatus.ok,
          ),
        ],
      ).ok,
      isTrue,
    );
    expect(
      const PartitionConfigCheck(
        findings: [
          PartitionConfigFinding(
            resource: 'a',
            status: PartitionConfigStatus.missing,
          ),
        ],
      ).ok,
      isFalse,
    );
    expect(const PartitionConfigCheck(error: 'boom').ok, isFalse);
  });

  test('counts group findings by status', () {
    const check = PartitionConfigCheck(
      findings: [
        PartitionConfigFinding(resource: 'a', status: PartitionConfigStatus.ok),
        PartitionConfigFinding(
          resource: 'b',
          status: PartitionConfigStatus.missing,
        ),
        PartitionConfigFinding(
          resource: 'c',
          status: PartitionConfigStatus.missing,
        ),
      ],
    );
    expect(check.counts, {
      PartitionConfigStatus.ok: 1,
      PartitionConfigStatus.missing: 2,
    });
  });

  test('apply can create or repair, never override a block', () {
    expect(PartitionConfigStatus.missing.canApply, isTrue);
    expect(PartitionConfigStatus.drift.canApply, isTrue);
    expect(PartitionConfigStatus.ok.canApply, isFalse);
    expect(PartitionConfigStatus.blocked.canApply, isFalse);
    expect(PartitionConfigStatus.needsAttention.canApply, isFalse);
  });

  test('a plan is empty when every item is a noop', () {
    expect(const PartitionConfigPlan().empty, isTrue);
    expect(
      const PartitionConfigPlan(
        items: [PartitionConfigPlanItem(action: 'noop', resource: 'r')],
      ).empty,
      isTrue,
    );
    expect(
      const PartitionConfigPlan(
        items: [PartitionConfigPlanItem(action: 'create', resource: 'r')],
      ).empty,
      isFalse,
    );
  });

  test('a report is ready only when every step is ok, and serialises', () {
    const ok = PartitionConfigStepReport(
      id: 'a',
      title: 'A',
      check: PartitionConfigCheck(
        findings: [
          PartitionConfigFinding(
            resource: 'r',
            status: PartitionConfigStatus.ok,
          ),
        ],
      ),
    );
    const missing = PartitionConfigStepReport(
      id: 'b',
      title: 'B',
      check: PartitionConfigCheck(
        findings: [
          PartitionConfigFinding(
            resource: 'r',
            status: PartitionConfigStatus.missing,
          ),
        ],
      ),
    );
    final report = PartitionConfigReport(
      tenantId: 't',
      partitionId: 'p',
      generatedAt: DateTime.utc(2026, 12, 16),
      steps: const [ok, missing],
    );
    expect(report.ready, isFalse);
    expect(report.toJson()['ready'], isFalse);
    expect((report.toJson()['steps'] as List), hasLength(2));

    final ready = PartitionConfigReport(
      tenantId: 't',
      partitionId: 'p',
      generatedAt: DateTime.utc(2026, 12, 16),
      steps: const [ok],
    );
    expect(ready.ready, isTrue);
  });
}
