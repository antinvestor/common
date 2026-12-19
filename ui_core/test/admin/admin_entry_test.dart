import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

void main() {
  const origins = ['https://stawicv.com', 'https://pay.stawi.org'];
  Uri entry(String query) => Uri.parse('https://thesa.stawi.org/$query');

  group('safeReturnTo', () {
    test('accepts an allowlisted origin and keeps the path', () {
      expect(
        safeReturnTo('https://stawicv.com/dashboard/?x=1#h', origins),
        'https://stawicv.com/dashboard/?x=1#h',
      );
    });

    test('normalises case and default ports', () {
      expect(
        safeReturnTo('https://STAWICV.COM:443/a', origins),
        'https://STAWICV.COM:443/a',
      );
    });

    test('refuses foreign, relative and non-http targets', () {
      for (final raw in [
        'https://evil.com/x',
        '/dashboard/',
        'javascript:alert(1)',
        '//evil.com',
        '',
        'ftp://stawicv.com/x',
      ]) {
        expect(safeReturnTo(raw, origins), '', reason: raw);
      }
    });
  });

  group('AdminEntryContext.fromUri', () {
    test('reads mode, return, source, partition, section and theme', () {
      final ctx = AdminEntryContext.fromUri(
        entry(
          '?mode=popup&return_to=https%3A%2F%2Fstawicv.com%2Fdashboard%2F'
          '&source=Stawi%20CV&partition=p1&section=payments&theme=dark',
        ),
        allowedReturnOrigins: origins,
      );
      expect(ctx.mode, AdminEntryMode.popup);
      expect(ctx.returnTo, 'https://stawicv.com/dashboard/');
      expect(ctx.sourceLabel, 'Stawi CV');
      expect(ctx.partitionId, 'p1');
      expect(ctx.section, 'payments');
      expect(ctx.themeHint, Brightness.dark);
    });

    test('defaults to redirect and drops a refused return URL', () {
      final ctx = AdminEntryContext.fromUri(
        entry('?return_to=https%3A%2F%2Fevil.com%2F'),
        allowedReturnOrigins: origins,
        sourceLabel: 'Product',
      );
      expect(ctx.mode, AdminEntryMode.redirect);
      expect(ctx.returnTo, '');
      expect(ctx.sourceLabel, 'Product');
      expect(
        ctx.returnTarget('https://fallback.example/'),
        'https://fallback.example/',
      );
    });
  });

  group('AdminReturnButton', () {
    testWidgets('renders and hides without a target', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdminEntryScope(
              entry: AdminEntryContext(
                returnTo: 'https://stawicv.com/',
                sourceLabel: 'Stawi CV',
              ),
              child: AdminReturnButton(),
            ),
          ),
        ),
      );
      expect(find.text('Back to Stawi CV'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdminEntryScope(
              entry: AdminEntryContext(),
              child: AdminReturnButton(),
            ),
          ),
        ),
      );
      expect(find.byType(TextButton), findsNothing);
    });
  });
}
