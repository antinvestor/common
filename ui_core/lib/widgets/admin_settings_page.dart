import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:antinvestor_ui_core/actions/admin_action.dart';
import 'package:antinvestor_ui_core/widgets/form_field_card.dart';
import 'package:antinvestor_ui_core/widgets/page_header.dart';

/// One field of a service setting.
///
/// These are plain Dart values (no runtime manifest): a screen lists the
/// fields it owns and the editor renders them.
sealed class AdminSettingField {
  const AdminSettingField({
    required this.key,
    required this.label,
    this.help,
    this.required = false,
  });

  final String key;
  final String label;
  final String? help;
  final bool required;
}

/// Free text (or a number/multiline value).
class AdminTextSetting extends AdminSettingField {
  const AdminTextSetting({
    required super.key,
    required super.label,
    this.initialValue = '',
    this.hint,
    this.maxLines = 1,
    super.help,
    super.required,
  });

  final String initialValue;
  final String? hint;
  final int maxLines;
}

/// JSON text, validated before it is saved.
class AdminJsonSetting extends AdminSettingField {
  const AdminJsonSetting({
    required super.key,
    required super.label,
    this.initialValue = '',
    super.help,
    super.required = false,
  });

  final String initialValue;
}

/// A write-only secret. The current value is never loaded into the UI; the
/// optional fingerprint (returned by the settings service) is shown instead.
/// Leaving it blank keeps the stored value.
class AdminSecretSetting extends AdminSettingField {
  const AdminSecretSetting({
    required super.key,
    required super.label,
    this.fingerprint,
    this.hint,
    super.help,
  });

  final String? fingerprint;
  final String? hint;
}

/// An on/off switch.
class AdminToggleSetting extends AdminSettingField {
  const AdminToggleSetting({
    required super.key,
    required super.label,
    this.initialValue = false,
    super.help,
  });

  final bool initialValue;
}

/// One choice of [AdminChoiceSetting].
class AdminChoice {
  const AdminChoice({required this.value, required this.label});

  final String value;
  final String label;
}

/// One option out of a fixed list.
class AdminChoiceSetting extends AdminSettingField {
  const AdminChoiceSetting({
    required super.key,
    required super.label,
    required this.choices,
    this.initialValue = '',
    super.help,
  });

  final List<AdminChoice> choices;
  final String initialValue;
}

/// A titled group of settings.
class AdminSettingsSection {
  const AdminSettingsSection({
    required this.title,
    required this.fields,
    this.description,
  });

  final String title;
  final String? description;
  final List<AdminSettingField> fields;
}

/// A reusable settings editor: typed fields, validation, dirty tracking,
/// secret handling and one permission-guarded, optionally step-up-protected
/// save.
///
/// [onSave] receives the collected values. Secrets are included only when the
/// admin typed a new one, so the caller can patch them without wiping the
/// stored value.
class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({
    super.key,
    required this.title,
    required this.sections,
    required this.onSave,
    this.breadcrumbs = const [],
    this.saveLabel = 'Save changes',
    this.savePermission,
    this.requiresFreshLogin = false,
    this.headerActions,
  });

  final String title;
  final List<String> breadcrumbs;
  final List<AdminSettingsSection> sections;
  final Future<void> Function(Map<String, Object?> values) onSave;
  final String saveLabel;

  /// Permission key the save requires (null = any signed-in admin).
  final String? savePermission;

  /// Ask for a fresh sign-in before saving (sensitive settings).
  final bool requiresFreshLogin;
  final List<Widget>? headerActions;

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final _text = <String, TextEditingController>{};
  final _toggle = <String, bool>{};
  final _choice = <String, String>{};
  bool _dirty = false;
  String? _error;

  Iterable<AdminSettingField> get _fields =>
      widget.sections.expand((s) => s.fields);

  @override
  void initState() {
    super.initState();
    for (final field in _fields) {
      switch (field) {
        case AdminTextSetting(:final key, :final initialValue):
          _text[key] = TextEditingController(text: initialValue)
            ..addListener(_markDirty);
        case AdminJsonSetting(:final key, :final initialValue):
          _text[key] = TextEditingController(text: initialValue)
            ..addListener(_markDirty);
        case AdminSecretSetting(:final key):
          _text[key] = TextEditingController()..addListener(_markDirty);
        case AdminToggleSetting(:final key, :final initialValue):
          _toggle[key] = initialValue;
        case AdminChoiceSetting(:final key, :final initialValue):
          _choice[key] = initialValue;
      }
    }
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (_dirty) return;
    setState(() => _dirty = true);
  }

  Map<String, Object?> _collect() {
    final values = <String, Object?>{};
    for (final field in _fields) {
      switch (field) {
        case AdminTextSetting(:final key):
        case AdminJsonSetting(:final key):
          values[key] = _text[key]!.text.trim();
        case AdminSecretSetting(:final key):
          final secret = _text[key]!.text;
          if (secret.isNotEmpty) values[key] = secret;
        case AdminToggleSetting(:final key):
          values[key] = _toggle[key];
        case AdminChoiceSetting(:final key):
          values[key] = _choice[key];
      }
    }
    return values;
  }

  String? _validate() {
    for (final field in _fields) {
      switch (field) {
        case AdminTextSetting(:final key, :final required, :final label):
          if (required && _text[key]!.text.trim().isEmpty) {
            return '$label is required';
          }
        case AdminJsonSetting(:final key, :final required, :final label):
          final raw = _text[key]!.text.trim();
          if (raw.isEmpty && !required) continue;
          try {
            jsonDecode(raw);
          } catch (_) {
            return '$label must be valid JSON';
          }
        case AdminSecretSetting():
        case AdminToggleSetting():
        case AdminChoiceSetting():
      }
    }
    return null;
  }

  Future<void> _save() async {
    final invalid = _validate();
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() => _error = null);
    try {
      await widget.onSave(_collect());
      if (mounted) setState(() => _dirty = false);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: widget.title,
            breadcrumbs: widget.breadcrumbs,
            actions: widget.headerActions,
          ),
          const SizedBox(height: 20),
          if (_error != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
            const SizedBox(height: 16),
          ],
          for (final section in widget.sections) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 20),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: FormSection(
                  title: section.title,
                  description: section.description,
                  children: [
                    for (final field in section.fields) _buildField(field),
                  ],
                ),
              ),
            ),
          ],
          Row(
            children: [
              AdminActionBar(
                alignment: WrapAlignment.start,
                actions: [
                  AdminAction(
                    id: 'save',
                    label: widget.saveLabel,
                    icon: Icons.save_outlined,
                    permission: widget.savePermission,
                    requiresFreshLogin: widget.requiresFreshLogin,
                    enabled: _dirty,
                    onRun: (_) => _save(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildField(AdminSettingField field) {
    switch (field) {
      case AdminTextSetting(
        :final key,
        :final label,
        :final help,
        :final hint,
        :final maxLines,
        :final required,
      ):
        return FormFieldCard(
          label: label,
          description: help,
          isRequired: required,
          child: TextField(
            key: ValueKey('admin-setting-$key'),
            controller: _text[key],
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              border: const OutlineInputBorder(),
            ),
          ),
        );
      case AdminJsonSetting(
        :final key,
        :final label,
        :final help,
        :final required,
      ):
        return FormFieldCard(
          label: label,
          description: help,
          isRequired: required,
          child: TextField(
            key: ValueKey('admin-setting-$key'),
            controller: _text[key],
            maxLines: 6,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(
              hintText: '{}',
              border: OutlineInputBorder(),
            ),
          ),
        );
      case AdminSecretSetting(
        :final key,
        :final label,
        :final help,
        :final fingerprint,
        :final hint,
      ):
        return FormFieldCard(
          label: label,
          description: help,
          child: TextField(
            key: ValueKey('admin-setting-$key'),
            controller: _text[key],
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              hintText: hint ?? 'Leave blank to keep the current value',
              border: const OutlineInputBorder(),
              suffixIcon: fingerprint == null
                  ? null
                  : Tooltip(
                      message: 'Stored value fingerprint',
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(
                          fingerprint,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        );
      case AdminToggleSetting(:final key, :final label, :final help):
        return FormFieldCard(
          label: label,
          description: help,
          child: SwitchListTile(
            key: ValueKey('admin-setting-$key'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Enabled'),
            value: _toggle[key]!,
            onChanged: (v) => setState(() {
              _toggle[key] = v;
              _dirty = true;
            }),
          ),
        );
      case AdminChoiceSetting(
        :final key,
        :final label,
        :final help,
        :final choices,
      ):
        return FormFieldCard(
          label: label,
          description: help,
          child: DropdownButtonFormField<String>(
            key: ValueKey('admin-setting-$key'),
            initialValue: _choice[key],
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              for (final c in choices)
                DropdownMenuItem(value: c.value, child: Text(c.label)),
            ],
            onChanged: (v) => setState(() {
              if (v != null) _choice[key] = v;
              _dirty = true;
            }),
          ),
        );
    }
  }
}
