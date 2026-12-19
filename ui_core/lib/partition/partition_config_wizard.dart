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

import 'package:material_ui/material_ui.dart';

import 'package:antinvestor_ui_core/actions/admin_action.dart';
import 'package:antinvestor_ui_core/partition/partition_config.dart';
import 'package:antinvestor_ui_core/widgets/page_header.dart';

/// Drives [PartitionConfigStep]s for one existing partition:
/// check -> plan -> apply -> verify, per step or for every ready step, with
/// a readiness report.
///
/// Steps are composed in code by the host; they never change. The wizard
/// reads and writes only the selected partition.
class PartitionConfigWizard extends StatefulWidget {
  const PartitionConfigWizard({
    super.key,
    required this.context,
    required this.steps,
    this.input = const PartitionConfigInput(),
    this.title = 'Configure partition',
    this.breadcrumbs = const [],
    this.onReport,
  });

  final PartitionConfigContext context;
  final List<PartitionConfigStep> steps;
  final PartitionConfigInput input;
  final String title;
  final List<String> breadcrumbs;

  /// Called after every run with the readiness report (JSON-ready).
  final ValueChanged<PartitionConfigReport>? onReport;

  @override
  State<PartitionConfigWizard> createState() => PartitionConfigWizardState();
}

class _StepState {
  PartitionConfigCheck? check;
  PartitionConfigPlan? plan;
  PartitionConfigResult? result;
  PartitionConfigVerification? verification;
  bool busy = false;
  String? error;
}

/// Public so a host can read [report] through a GlobalKey.
class PartitionConfigWizardState extends State<PartitionConfigWizard> {
  final _states = <String, _StepState>{};

  @override
  void initState() {
    super.initState();
    for (final step in widget.steps) {
      _states[step.id] = _StepState();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAll());
  }

  /// The latest readiness report.
  PartitionConfigReport get report => PartitionConfigReport(
    tenantId: widget.context.tenantId,
    partitionId: widget.context.partitionId,
    generatedAt: DateTime.now(),
    steps: [
      for (final step in widget.steps)
        PartitionConfigStepReport(
          id: step.id,
          title: step.title,
          check: _states[step.id]?.check ?? const PartitionConfigCheck(),
          plan: _states[step.id]?.plan,
          result: _states[step.id]?.result,
          verification: _states[step.id]?.verification,
          error: _states[step.id]?.error,
        ),
    ],
  );

  Future<void> _run(
    String id,
    Future<void> Function(_StepState state) work,
  ) async {
    final state = _states[id];
    if (state == null || state.busy) return;
    setState(() {
      state.busy = true;
      state.error = null;
    });
    try {
      await work(state);
    } catch (e) {
      state.error = e.toString();
    } finally {
      if (mounted) {
        setState(() => state.busy = false);
        widget.onReport?.call(report);
      }
    }
  }

  Future<void> _check(PartitionConfigStep step) => _run(step.id, (state) async {
    state.check = await step.check(widget.context);
  });

  Future<void> _plan(PartitionConfigStep step) => _run(step.id, (state) async {
    state.plan = await step.plan(widget.context, widget.input);
  });

  Future<void> _apply(PartitionConfigStep step) => _run(step.id, (state) async {
    final plan = state.plan ?? await step.plan(widget.context, widget.input);
    state.plan = plan;
    state.result = await step.apply(widget.context, plan);
    // Re-read so the page shows the post-apply truth, not what we hoped.
    state.check = await step.check(widget.context);
  });

  Future<void> _verify(PartitionConfigStep step) =>
      _run(step.id, (state) async {
        state.verification = await step.verify(widget.context);
      });

  Future<void> _checkAll() async {
    for (final step in widget.steps) {
      await _check(step);
    }
  }

  /// Plans and applies every step that has something to create or repair and
  /// is not blocked. Runs in the declared order (ledger before a rail).
  Future<void> _applyReady() async {
    for (final step in widget.steps) {
      final state = _states[step.id];
      if (state == null || state.busy || state.error != null) continue;
      final findings =
          state.check?.findings ?? const <PartitionConfigFinding>[];
      if (findings.any((f) => f.status == PartitionConfigStatus.blocked)) {
        continue;
      }
      if (!findings.any((f) => f.canApply)) continue;
      await _plan(step);
      await _apply(step);
    }
  }

  @override
  Widget build(BuildContext context) {
    final findings = [
      for (final step in widget.steps)
        ...(_states[step.id]?.check?.findings ??
            const <PartitionConfigFinding>[]),
    ];
    final counts = <PartitionConfigStatus, int>{};
    for (final f in findings) {
      counts[f.status] = (counts[f.status] ?? 0) + 1;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: widget.title,
            breadcrumbs: widget.breadcrumbs,
            actions: [
              AdminActionBar(
                compact: true,
                alignment: WrapAlignment.start,
                actions: [
                  AdminAction(
                    id: 'check_all',
                    label: 'Check all',
                    icon: Icons.refresh,
                    onRun: (_) => _checkAll(),
                  ),
                  AdminAction(
                    id: 'apply_ready',
                    label: 'Apply ready',
                    icon: Icons.playlist_add_check,
                    onRun: (_) => _applyReady(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Summary(
            counts: counts,
            ready:
                findings.every((f) => f.status == PartitionConfigStatus.ok) &&
                findings.isNotEmpty,
          ),
          const SizedBox(height: 16),
          for (final step in widget.steps) ...[
            _StepCard(
              step: step,
              state: _states[step.id]!,
              onCheck: () => _check(step),
              onPlan: () => _plan(step),
              onApply: () => _apply(step),
              onVerify: () => _verify(step),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Counts of every status across the run.
class _Summary extends StatelessWidget {
  const _Summary({required this.counts, required this.ready});

  final Map<PartitionConfigStatus, int> counts;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(
          label: ready ? 'Ready' : 'Not ready',
          color: ready ? theme.colorScheme.primary : theme.colorScheme.error,
        ),
        for (final status in PartitionConfigStatus.values)
          if ((counts[status] ?? 0) > 0)
            _Chip(
              label: '${counts[status]} ${status.label}',
              color: _statusColour(theme, status),
            ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.step,
    required this.state,
    required this.onCheck,
    required this.onPlan,
    required this.onApply,
    required this.onVerify,
  });

  final PartitionConfigStep step;
  final _StepState state;
  final VoidCallback onCheck;
  final VoidCallback onPlan;
  final VoidCallback onApply;
  final VoidCallback onVerify;

  PartitionConfigStatus get _overall {
    if (state.error != null) return PartitionConfigStatus.needsAttention;
    final findings = state.check?.findings ?? const <PartitionConfigFinding>[];
    if (findings.isEmpty) return PartitionConfigStatus.needsAttention;
    if (findings.every((f) => f.status == PartitionConfigStatus.ok)) {
      return PartitionConfigStatus.ok;
    }
    for (final s in [
      PartitionConfigStatus.blocked,
      PartitionConfigStatus.drift,
      PartitionConfigStatus.missing,
      PartitionConfigStatus.needsAttention,
    ]) {
      if (findings.any((f) => f.status == s)) return s;
    }
    return PartitionConfigStatus.needsAttention;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overall = _overall;
    final canApply = state.check?.findings.any((f) => f.canApply) ?? false;
    final permissions = step.permissions;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(step.title, style: theme.textTheme.titleMedium),
                ),
                _Chip(
                  label: overall.label,
                  color: _statusColour(theme, overall),
                ),
              ],
            ),
            if (step.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(step.description, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            if (state.busy) const LinearProgressIndicator(),
            if (state.error != null)
              Text(
                state.error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            for (final finding
                in state.check?.findings ?? const <PartitionConfigFinding>[])
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      finding.status == PartitionConfigStatus.ok
                          ? Icons.check_circle
                          : Icons.error_outline,
                      size: 16,
                      color: _statusColour(theme, finding.status),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${finding.resource}${finding.detail.isEmpty ? '' : ' - ${finding.detail}'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            if (state.result != null && state.result!.failed.isNotEmpty)
              for (final failure in state.result!.failed)
                Text(
                  '${failure.resource}: ${failure.message}',
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontSize: 12,
                  ),
                ),
            if (state.verification != null)
              Text(
                state.verification!.passed ? 'Verified' : 'Verification failed',
                style: TextStyle(
                  color: state.verification!.passed
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                  fontSize: 12,
                ),
              ),
            const SizedBox(height: 8),
            AdminActionBar(
              compact: true,
              alignment: WrapAlignment.start,
              actions: [
                AdminAction(
                  id: '${step.id}_check',
                  label: 'Check',
                  enabled: !state.busy,
                  onRun: (_) async => onCheck(),
                ),
                AdminAction(
                  id: '${step.id}_plan',
                  label: 'Plan',
                  enabled: !state.busy && canApply,
                  onRun: (_) async => onPlan(),
                ),
                AdminAction(
                  id: '${step.id}_apply',
                  label: 'Apply',
                  enabled: !state.busy && canApply,
                  permission: permissions.isEmpty ? null : permissions.first,
                  onRun: (_) async => onApply(),
                ),
                AdminAction(
                  id: '${step.id}_verify',
                  label: 'Verify',
                  enabled: !state.busy,
                  onRun: (_) async => onVerify(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

Color _statusColour(ThemeData theme, PartitionConfigStatus status) =>
    switch (status) {
      PartitionConfigStatus.ok => theme.colorScheme.primary,
      PartitionConfigStatus.missing => theme.colorScheme.secondary,
      PartitionConfigStatus.drift => theme.colorScheme.tertiary,
      PartitionConfigStatus.blocked => theme.colorScheme.error,
      PartitionConfigStatus.needsAttention => theme.colorScheme.error,
    };
