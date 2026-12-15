import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Leaves the admin on the web:
/// - embed: tell the parent window (origin-checked) and stay for it to close us;
/// - popup: tell the opener, then close this window;
/// - redirect (or when a popup cannot close): navigate to [returnTo].
void leaveAdminImpl({
  required String mode,
  required String returnTo,
  required String messageType,
}) {
  final payload = <String, String>{
    'type': messageType,
    'returnTo': returnTo,
  }.jsify();
  final targetOrigin = _originOf(returnTo).toJS;

  if (mode == 'embed') {
    web.window.parent?.postMessage(payload, targetOrigin);
  } else if (mode == 'popup') {
    final opener = web.window.opener;
    if (opener != null) {
      (opener as web.Window).postMessage(payload, targetOrigin);
    }
    web.window.close();
  }

  if (returnTo.isNotEmpty) {
    web.window.location.href = returnTo;
  }
}

/// The origin to address a postMessage to, `*` only when unknown.
String _originOf(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return '*';
  final port = uri.hasPort ? ':${uri.port}' : '';
  return '${uri.scheme}://${uri.host}$port';
}
