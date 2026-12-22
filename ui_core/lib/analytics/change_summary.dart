import 'package:material_ui/material_ui.dart';

import 'analytics_models.dart';
import 'metric_card.dart' show formatMetricValue;

/// A compact "what changed" strip over KPI values that carry a previous
/// period.
///
/// Metrics are ranked by magnitude (new activity first, then the largest
/// absolute percentage move) and capped at [maxItems]. Chips are colored by
/// threshold severity when the metric declares one, otherwise by whether the
/// move is in the unhealthy direction. Renders nothing when no metric has a
/// comparison value, so it is safe to add to every dashboard.
class ChangeSummary extends StatelessWidget {
  const ChangeSummary({super.key, required this.metrics, this.maxItems = 5});

  final List<MetricValue> metrics;
  final int maxItems;

  /// The metrics worth highlighting, biggest change first.
  List<MetricValue> get changes {
    final moved = metrics
        .where(
          (m) =>
              m.previousValue != null &&
              (m.isNewActivity ||
                  (m.changePercent != null && m.changePercent != 0)),
        )
        .toList();
    moved.sort((a, b) => _magnitude(b).compareTo(_magnitude(a)));
    return moved.take(maxItems).toList();
  }

  static double _magnitude(MetricValue m) =>
      m.isNewActivity ? double.infinity : (m.changePercent?.abs() ?? 0);

  @override
  Widget build(BuildContext context) {
    final items = changes;
    if (items.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What changed',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final metric in items) _ChangeChip(metric: metric)],
          ),
        ],
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.metric});

  final MetricValue metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = switch (metric.severity) {
      MetricSeverity.critical => cs.error,
      MetricSeverity.warning => Colors.amber.shade700,
      MetricSeverity.ok =>
        metric.trendIsUnhealthy ? cs.error : Colors.green.shade600,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            metric.trend == MetricTrend.down
                ? Icons.trending_down
                : Icons.trending_up,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(metric.label, style: theme.textTheme.labelSmall),
          const SizedBox(width: 6),
          Text(
            metric.isNewActivity
                ? 'new'
                : '${metric.changePercent!.abs().toStringAsFixed(1)}%',
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${formatMetricValue(metric.previousValue!, metric.unit)}'
            ' → ${formatMetricValue(metric.value, metric.unit)}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
