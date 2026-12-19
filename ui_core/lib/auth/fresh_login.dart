import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks the user to prove a fresh sign-in before a sensitive action.
/// Returns true when the action may continue.
typedef FreshLoginRequest = Future<bool> Function(BuildContext context);

/// Hosts override this with their auth runtime's step-up flow (a re-auth
/// dialog, a new OIDC round trip, ...).
///
/// The default fails closed: it explains that a fresh sign-in is required
/// and returns false, so a host that has not wired step-up can never run a
/// sensitive action by accident. Services still enforce their own
/// authorization.
final freshLoginRequestProvider = Provider<FreshLoginRequest>((ref) {
  return (context) async {
    if (!context.mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign in again'),
        content: const Text(
          'This action changes something sensitive. Sign in again and retry.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return false;
  };
});
