import 'package:material_ui/material_ui.dart';

import 'admin_entry_impl_stub.dart'
    if (dart.library.js_interop) 'admin_entry_impl_web.dart'
    as impl;

/// How the admin was opened.
enum AdminEntryMode {
  /// Full page in the same tab.
  redirect,

  /// A window opened by the product (`window.open`).
  popup,

  /// A compact panel inside an iframe of the product.
  embed,
}

/// The message posted back to the product when the admin returns.
const adminReturnMessage = 'stawi:admin:return';

/// Where the admin was opened from and how to get back.
///
/// The return URL is never trusted blindly: [fromUri] accepts it only when its
/// origin is in the allowlist (the product's own origin), so the admin can
/// never be used as an open redirect.
class AdminEntryContext {
  const AdminEntryContext({
    this.mode = AdminEntryMode.redirect,
    this.returnTo = '',
    this.sourceLabel = '',
    this.partitionId = '',
    this.section = '',
    this.themeHint,
  });

  final AdminEntryMode mode;

  /// A validated absolute URL, or '' when absent/refused.
  final String returnTo;

  /// The product's name for the "Back to …" control.
  final String sourceLabel;
  final String partitionId;

  /// The admin section to open (`payments`, `users`, ...).
  final String section;
  final Brightness? themeHint;

  /// Parses the entry parameters:
  /// `?mode=popup|embed&return_to=<allowlisted>&source=<label>&partition=<id>&section=<name>&theme=dark`.
  static AdminEntryContext fromUri(
    Uri uri, {
    required Iterable<String> allowedReturnOrigins,
    String sourceLabel = '',
  }) {
    final params = uri.queryParameters;
    final mode = switch ((params['mode'] ?? '').toLowerCase()) {
      'popup' => AdminEntryMode.popup,
      'embed' => AdminEntryMode.embed,
      _ => AdminEntryMode.redirect,
    };
    final theme = switch ((params['theme'] ?? '').toLowerCase()) {
      'dark' => Brightness.dark,
      'light' => Brightness.light,
      _ => null,
    };
    return AdminEntryContext(
      mode: mode,
      returnTo: safeReturnTo(params['return_to'] ?? '', allowedReturnOrigins),
      sourceLabel: (params['source'] ?? sourceLabel).trim(),
      partitionId: (params['partition'] ?? '').trim(),
      section: (params['section'] ?? '').trim(),
      themeHint: theme,
    );
  }

  /// The validated return URL, else [fallback].
  String returnTarget(String fallback) =>
      returnTo.isNotEmpty ? returnTo : fallback;

  /// Leaves the admin: closes a popup, tells an embed's parent, or navigates.
  Future<void> leave({String? fallback}) async {
    impl.leaveAdminImpl(
      mode: mode.name,
      returnTo: returnTarget(fallback ?? ''),
      messageType: adminReturnMessage,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AdminEntryContext &&
      other.mode == mode &&
      other.returnTo == returnTo &&
      other.sourceLabel == sourceLabel &&
      other.partitionId == partitionId &&
      other.section == section &&
      other.themeHint == themeHint;

  @override
  int get hashCode =>
      Object.hash(mode, returnTo, sourceLabel, partitionId, section, themeHint);
}

/// [raw] when it is an absolute http(s) URL whose origin is in
/// [allowedOrigins]; '' otherwise.
String safeReturnTo(String raw, Iterable<String> allowedOrigins) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return '';
  if (uri.scheme != 'http' && uri.scheme != 'https') return '';
  final allowed = allowedOrigins
      .map(normalizeOrigin)
      .where((o) => o.isNotEmpty)
      .toSet();
  return allowed.contains(originOf(uri)) ? value : '';
}

/// `scheme://host[:port]`, lower-cased, or '' when not an http(s) origin.
String normalizeOrigin(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return '';
  return originOf(uri);
}

/// `scheme://host[:port]` of [uri], lower-cased, or '' when not http(s).
String originOf(Uri uri) {
  if (uri.host.isEmpty) return '';
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return '';
  final defaultPort = scheme == 'https' ? 443 : 80;
  final port = uri.hasPort && uri.port != defaultPort ? ':${uri.port}' : '';
  return '$scheme://${uri.host.toLowerCase()}$port';
}

/// Shares the entry context with the admin shell.
class AdminEntryScope extends InheritedWidget {
  const AdminEntryScope({super.key, required this.entry, required super.child});

  final AdminEntryContext entry;

  static AdminEntryContext? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminEntryScope>()?.entry;

  @override
  bool updateShouldNotify(AdminEntryScope oldWidget) =>
      oldWidget.entry != entry;
}

/// `Back to <product>`: the one control every entry mode needs.
class AdminReturnButton extends StatelessWidget {
  const AdminReturnButton({super.key, this.fallback, this.label});

  /// Where to go when the entry carried no valid return URL.
  final String? fallback;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final entry = AdminEntryScope.maybeOf(context);
    if (entry == null) return const SizedBox.shrink();
    final target = entry.returnTarget(fallback ?? '');
    if (target.isEmpty) return const SizedBox.shrink();
    final text =
        label ??
        (entry.sourceLabel.isNotEmpty
            ? 'Back to ${entry.sourceLabel}'
            : 'Back');
    return TextButton.icon(
      onPressed: () => entry.leave(fallback: fallback),
      icon: const Icon(Icons.arrow_back, size: 18),
      label: Text(text),
    );
  }
}
