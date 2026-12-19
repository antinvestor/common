import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

void main() {
  testWidgets('selects a partition into the shared context', (tester) async {
    final tenancy = TenancyContext();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tenancyContextProvider.overrideWithValue(tenancy)],
        child: const MaterialApp(
          home: Scaffold(
            body: AdminTenantPicker(
              partitions: [
                AdminTenantOption(id: 'p1', name: 'Stawi CV'),
                AdminTenantOption(id: 'p2', name: 'Stawi Jobs'),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stawi CV').last);
    await tester.pumpAndSettle();

    expect(tenancy.partitionId, 'p1');
    expect(tenancy.partitionName, 'Stawi CV');
  });
}
