import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:antinvestor_ui_core/auth/fresh_login.dart';
import 'package:antinvestor_ui_core/permissions/permission_provider.dart';
import 'package:antinvestor_ui_core/widgets/admin_confirm_dialog.dart';

/// One admin action: what it does, who may run it, and the gates it needs.
///
/// Every admin screen describes its actions with this type so permission,
/// confirmation, step-up and audit cannot be forgotten on one button.
class AdminAction {
  const AdminAction({
    required this.id,
    required this.label,
    required this.onRun,
    this.icon,
    this.permission,
    this.requiresFreshLogin = false,
    this.destructive = false,
    this.confirmMessage,
    this.confirmPhrase,
    this.auditEvent,
    this.enabled = true,
    this.tooltip,
  });

  /// Stable id, also used while the action runs.
  final String id;
  final String label;
  final IconData? icon;

  /// Proto-defined permission key; null = any signed-in admin.
  final String? permission;
  final bool requiresFreshLogin;
  final bool destructive;

  /// Explanation shown in the confirmation dialog.
  final String? confirmMessage;

  /// When set, the admin must type this phrase to confirm.
  final String? confirmPhrase;

  /// Event name the service records (the backend audit is authoritative).
  final String? auditEvent;
  final bool enabled;
  final String? tooltip;

  /// The work itself, after the permission, confirmation and step-up gates.
  final Future<void> Function(BuildContext context) onRun;
}

/// Renders the [actions] the signed-in admin may run.
///
/// Only one action runs at a time, destructive ones ask first, and actions
/// marked [AdminAction.requiresFreshLogin] go through the host's step-up
/// request. Errors are surfaced as a snack bar; the caller's own screens
/// remain usable.
class AdminActionBar extends ConsumerStatefulWidget {
  const AdminActionBar({
    super.key,
    required this.actions,
    this.alignment = WrapAlignment.end,
    this.spacing = 8,
    this.compact = false,
  });

  final List<AdminAction> actions;
  final WrapAlignment alignment;
  final double spacing;

  /// Text buttons instead of filled ones (toolbars, dense headers).
  final bool compact;

  @override
  ConsumerState<AdminActionBar> createState() => _AdminActionBarState();
}

class _AdminActionBarState extends ConsumerState<AdminActionBar> {
  String? _busy;

  Future<void> _run(AdminAction action) async {
    if (_busy != null) return;
    if (action.destructive) {
      final ok = await showAdminConfirmDialog(
        context: context,
        title: action.label,
        message: action.confirmMessage,
        confirmLabel: action.label,
        typedPhrase: action.confirmPhrase,
      );
      if (!ok || !mounted) return;
    }
    if (action.requiresFreshLogin) {
      final fresh = await ref.read(freshLoginRequestProvider)(context);
      if (!fresh || !mounted) return;
    }
    setState(() => _busy = action.id);
    try {
      await action.onRun(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text('${action.label} failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.actions.where((a) {
      final permission = a.permission;
      return permission == null || ref.watch(hasPermissionProvider(permission));
    }).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Wrap(
      alignment: widget.alignment,
      spacing: widget.spacing,
      runSpacing: widget.spacing,
      children: [
        for (final action in visible)
          _ActionButton(
            action: action,
            busy: _busy == action.id,
            disabled: !action.enabled || (_busy != null && _busy != action.id),
            compact: widget.compact,
            destructiveColor: theme.colorScheme.error,
            onPressed: () => _run(action),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.action,
    required this.busy,
    required this.disabled,
    required this.compact,
    required this.destructiveColor,
    required this.onPressed,
  });

  final AdminAction action;
  final bool busy;
  final bool disabled;
  final bool compact;
  final Color destructiveColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = action.icon;
    final label = busy
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text(action.label),
            ],
          )
        : Text(action.label);

    Widget button;
    if (compact) {
      button = icon == null
          ? TextButton(onPressed: disabled ? null : onPressed, child: label)
          : TextButton.icon(
              onPressed: disabled ? null : onPressed,
              icon: Icon(icon),
              label: label,
            );
    } else if (action.destructive) {
      button = OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: destructiveColor),
        onPressed: disabled ? null : onPressed,
        icon: Icon(icon ?? Icons.warning_amber_outlined),
        label: label,
      );
    } else {
      button = icon == null
          ? FilledButton(onPressed: disabled ? null : onPressed, child: label)
          : FilledButton.icon(
              onPressed: disabled ? null : onPressed,
              icon: Icon(icon),
              label: label,
            );
    }
    final keyed = KeyedSubtree(
      key: ValueKey('admin-action-${action.id}'),
      child: button,
    );
    final tooltip = action.tooltip;
    return tooltip == null ? keyed : Tooltip(message: tooltip, child: keyed);
  }
}
