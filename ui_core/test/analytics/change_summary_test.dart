import 'package:antinvestor_ui_core/analytics/analytics_models.dart';
import 'package:antinvestor_ui_core/analytics/change_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('renders nothing when no metric has a previous value', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ChangeSummary(
          metrics: [MetricValue(key: 'a', label: 'A', value: 1)],
        ),
      ),
    );

    expect(find.text('What changed'), findsNothing);
  });

  testWidgets('ranks new activity first, then the largest moves, capped', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ChangeSummary(
          maxItems: 2,
          metrics: [
            MetricValue(
              key: 'small',
              label: 'Small',
              value: 11,
              previousValue: 10,
              trend: MetricTrend.up,
            ),
            MetricValue(
              key: 'new',
              label: 'New',
              value: 5,
              previousValue: 0,
              trend: MetricTrend.up,
            ),
            MetricValue(
              key: 'big',
              label: 'Big',
              value: 300,
              previousValue: 100,
              trend: MetricTrend.up,
            ),
          ],
        ),
      ),
    );

    expect(find.text('New'), findsOneWidget);
    expect(find.text('Big'), findsOneWidget);
    expect(find.text('Small'), findsNothing);
    expect(find.text('new'), findsOneWidget);
    expect(find.text('200.0%'), findsOneWidget);
  });

  testWidgets('shows the previous and current value for each change', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ChangeSummary(
          metrics: [
            MetricValue(
              key: 'errors',
              label: 'Errors',
              value: 12,
              previousValue: 4,
              trend: MetricTrend.up,
            ),
          ],
        ),
      ),
    );

    expect(find.text('4 → 12'), findsOneWidget);
    expect(find.text('200.0%'), findsOneWidget);
  });
}
