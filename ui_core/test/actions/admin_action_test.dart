import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

import '../support/admin_host.dart';

void main() {
  testWidgets('renders and runs a permitted action', (tester) async {
    var ran = 0;
    await tester.pumpWidget(
      adminHost(
        AdminActionBar(
          actions: [
            AdminAction(
              id: 'run',
              label: 'Run',
              permission: 'thing_manage',
              onRun: (_) async {
                ran++;
              },
            ),
          ],
        ),
        permissions: {'thing_manage'},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('admin-action-run')));
    await tester.pumpAndSettle();

    expect(ran, 1);
  });

  testWidgets('hides an action the admin may not run', (tester) async {
    await tester.pumpWidget(
      adminHost(
        AdminActionBar(
          actions: [
            AdminAction(
              id: 'run',
              label: 'Run',
              permission: 'thing_manage',
              onRun: (_) async {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Run'), findsNothing);
  });

  testWidgets('a destructive action asks before running', (tester) async {
    var ran = 0;
    await tester.pumpWidget(
      adminHost(
        AdminActionBar(
          actions: [
            AdminAction(
              id: 'delete',
              label: 'Delete',
              destructive: true,
              confirmMessage: 'Really delete?',
              onRun: (_) async {
                ran++;
              },
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('admin-action-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Really delete?'), findsOneWidget);
    expect(ran, 0);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete'),
      ),
    );
    await tester.pumpAndSettle();

    expect(ran, 1);
  });

  testWidgets('a sensitive action stops when step-up is refused', (
    tester,
  ) async {
    var ran = 0;
    await tester.pumpWidget(
      adminHost(
        AdminActionBar(
          actions: [
            AdminAction(
              id: 'rotate',
              label: 'Rotate key',
              requiresFreshLogin: true,
              onRun: (_) async {
                ran++;
              },
            ),
          ],
        ),
        freshLogin: (_) async => false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('admin-action-rotate')));
    await tester.pumpAndSettle();

    expect(ran, 0);
  });
}
