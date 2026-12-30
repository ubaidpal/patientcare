import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../state/providers.dart';

class DisclaimerBanner extends ConsumerWidget {
  const DisclaimerBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    return Card(
      color: const Color(0xFFECFDF5),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(s.t('disclaimer'), style: const TextStyle(height: 1.35)),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.onAdd,
    this.addLabel,
  });

  final String title;
  final Widget child;
  final VoidCallback? onAdd;
  final String? addLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                if (onAdd != null)
                  TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add),
                    label: Text(addLabel ?? 'Add'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class MemberPicker extends ConsumerWidget {
  const MemberPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final members = ref.watch(membersProvider);
    final selected = ref.watch(selectedMemberProvider);
    return members.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        final current = selected ?? items.first.id;
        if (selected == null && items.first.id != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(selectedMemberProvider.notifier).select(items.first.id);
          });
        }
        return DropdownButtonFormField<int>(
          initialValue: current,
          decoration: InputDecoration(labelText: s.t('selectMember')),
          items: [
            for (final member in items)
              DropdownMenuItem(value: member.id, child: Text(member.fullName)),
          ],
          onChanged: (value) => ref.read(selectedMemberProvider.notifier).select(value),
        );
      },
      loading: () => const LinearProgressIndicator(),
      error: (error, _) => Text('$error'),
    );
  }
}

class RecordTile extends StatelessWidget {
  const RecordTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onDelete,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: subtitle == null || subtitle!.isEmpty ? null : Text(subtitle!),
      trailing: trailing ??
          (onDelete == null
              ? null
              : IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline))),
      onTap: onTap,
    );
  }
}

Future<bool> confirmDelete(BuildContext context, String message, {String cancelLabel = 'Cancel', String deleteLabel = 'Delete'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(cancelLabel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(deleteLabel)),
      ],
    ),
  );
  return result ?? false;
}

String formatWhen(String? iso) {
  return formatStoredDate(iso, withTime: iso != null && iso.length > 10);
}

int? memberIdOf(List<FamilyMember> members, int? selected) {
  if (members.isEmpty) return null;
  return selected ?? members.first.id;
}
