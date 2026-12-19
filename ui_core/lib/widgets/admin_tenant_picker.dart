import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:antinvestor_ui_core/auth/tenancy_context.dart';

/// One selectable partition, organisation or branch.
class AdminTenantOption {
  const AdminTenantOption({required this.id, required this.name});

  final String id;
  final String name;
}

/// Partition → organisation → branch selector bound to [TenancyContext].
///
/// Pure presentation: the host supplies the options the signed-in admin may
/// see (already permission-filtered) and the shared context keeps the
/// selection. Empty lists hide that level.
class AdminTenantPicker extends ConsumerWidget {
  const AdminTenantPicker({
    super.key,
    this.partitions = const [],
    this.organizations = const [],
    this.branches = const [],
    this.compact = false,
  });

  final List<AdminTenantOption> partitions;
  final List<AdminTenantOption> organizations;
  final List<AdminTenantOption> branches;

  /// Dense controls for a toolbar or app bar.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenancy = ref.watch(tenancyContextProvider);
    return ListenableBuilder(
      listenable: tenancy,
      builder: (context, _) {
        final controls = <Widget>[
          if (partitions.isNotEmpty)
            _Picker(
              label: 'Partition',
              value: tenancy.partitionId,
              options: partitions,
              dense: compact,
              onChanged: (o) => tenancy.selectPartition(o.id, o.name),
            ),
          if (organizations.isNotEmpty)
            _Picker(
              label: 'Organisation',
              value: tenancy.organizationId,
              options: organizations,
              dense: compact,
              onChanged: (o) => tenancy.selectOrganization(o.id, o.name),
            ),
          if (branches.isNotEmpty)
            _Picker(
              label: 'Branch',
              value: tenancy.branchId,
              options: branches,
              dense: compact,
              onChanged: (o) => tenancy.selectBranch(o.id, o.name),
            ),
        ];
        if (controls.isEmpty) return const SizedBox.shrink();
        return Wrap(spacing: 12, runSpacing: 8, children: controls);
      },
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.dense,
  });

  final String label;
  final String value;
  final List<AdminTenantOption> options;
  final ValueChanged<AdminTenantOption> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final selected = options.any((o) => o.id == value) ? value : null;
    return SizedBox(
      width: dense ? 180 : 240,
      child: DropdownButtonFormField<String>(
        initialValue: selected,
        isDense: dense,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: dense,
          contentPadding: dense
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
              : null,
        ),
        items: [
          for (final o in options)
            DropdownMenuItem(
              value: o.id,
              child: Text(o.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (id) {
          if (id == null) return;
          onChanged(options.firstWhere((o) => o.id == id));
        },
      ),
    );
  }
}
