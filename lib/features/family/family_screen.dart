import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets.dart';
import '../../state/providers.dart';
import 'member_dashboard_screen.dart';
import 'member_form_screen.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final members = ref.watch(membersProvider);
    final selected = ref.watch(selectedMemberProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('family'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemberFormScreen())),
        icon: const Icon(Icons.person_add_alt),
        label: Text(s.t('addMember')),
      ),
      body: members.when(
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              message: s.t('noMembers'),
              action: FilledButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemberFormScreen())),
                child: Text(s.t('addMember')),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final member = items[index];
              final viewing = (selected ?? items.first.id) == member.id;
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    radius: 24,
                    child: Text(member.fullName.isEmpty ? '?' : member.fullName[0]),
                  ),
                  title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text([
                    member.relationship.isEmpty ? (member.isPrimary ? s.t('primaryMember') : s.t('family')) : member.relationship,
                    if (member.ageYears != null) '${member.ageYears} ${s.t('years')}',
                    if (member.bloodType.isNotEmpty) member.bloodType,
                  ].where((part) => part.isNotEmpty).join(' · ')),
                  trailing: viewing
                      ? Chip(label: Text(s.t('viewing')), visualDensity: VisualDensity.compact)
                      : const Icon(Icons.chevron_right),
                  onTap: () {
                    ref.read(selectedMemberProvider.notifier).select(member.id);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => MemberDashboardScreen(memberId: member.id!)),
                    );
                  },
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(message: '$error'),
      ),
    );
  }
}
