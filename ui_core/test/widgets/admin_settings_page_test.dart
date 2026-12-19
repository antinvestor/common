import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

import '../support/admin_host.dart';

void main() {
  Map<String, Object?>? saved;

  Widget page() => AdminSettingsPage(
    title: 'Payment methods',
    sections: [
      AdminSettingsSection(
        title: 'Methods',
        fields: [
          const AdminTextSetting(
            key: 'methods',
            label: 'Methods',
            initialValue: 'card',
            required: true,
          ),
          const AdminSecretSetting(
            key: 'api_key',
            label: 'API key',
            fingerprint: 'sha256:ab12',
          ),
          const AdminToggleSetting(key: 'live', label: 'Live mode'),
          const AdminJsonSetting(
            key: 'limits',
            label: 'Limits',
            initialValue: '{"max": 100}',
          ),
        ],
      ),
    ],
    onSave: (values) async => saved = values,
  );

  setUp(() => saved = null);

  testWidgets('collects edits and leaves a blank secret unchanged', (
    tester,
  ) async {
    await tester.pumpWidget(adminHost(page()));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Save changes');
    expect(
      tester.widget<FilledButton>(save).onPressed,
      isNull,
      reason: 'nothing changed yet',
    );

    await tester.enterText(
      find.byKey(const ValueKey('admin-setting-methods')),
      'card,mobile_money',
    );
    await tester.tap(find.byKey(const ValueKey('admin-setting-live')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('admin-action-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('admin-action-save')));
    await tester.pumpAndSettle();

    expect(saved, {
      'methods': 'card,mobile_money',
      'live': true,
      'limits': '{"max": 100}',
    });
  });

  testWidgets('includes a secret only when the admin types one', (
    tester,
  ) async {
    await tester.pumpWidget(adminHost(page()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('admin-setting-api_key')),
      's3cret',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('admin-action-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('admin-action-save')));
    await tester.pumpAndSettle();

    expect(saved?['api_key'], 's3cret');
  });

  testWidgets('refuses invalid JSON and does not save', (tester) async {
    await tester.pumpWidget(adminHost(page()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('admin-setting-limits')),
      '{bad',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('admin-action-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('admin-action-save')));
    await tester.pumpAndSettle();

    expect(saved, isNull);
    expect(find.textContaining('must be valid JSON'), findsOneWidget);
  });
}
