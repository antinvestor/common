import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

/// Wraps an admin widget with the providers it reads.
Widget adminHost(
  Widget child, {
  Set<String> permissions = const {},
  FreshLoginRequest? freshLogin,
}) {
  return ProviderScope(
    overrides: [
      userPermissionsProvider.overrideWith((ref) async => permissions),
      if (freshLogin != null)
        freshLoginRequestProvider.overrideWithValue(freshLogin),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}
