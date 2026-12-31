import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets.dart';
import '../../state/providers.dart';
import '../forms/record_form_screen.dart';
import '../records/document_viewer.dart';
import 'member_form_screen.dart';

class MemberDashboardScreen extends ConsumerWidget {
  const MemberDashboardScreen({super.key, required this.memberId});

  final int memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    ref.watch(epochProvider);
    final async = ref.watch(dashboardProvider(memberId));
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('memberDashboard')),
        actions: [
          IconButton(
            tooltip: s.t('edit'),
            onPressed: () async {
              final member = await ref.read(repositoryProvider).member(memberId);
              if (member != null && context.mounted) {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => MemberFormScreen(member: member)));
              }
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: s.t('delete'),
            onPressed: () async {
              if (!await confirmDelete(context, s.t('confirmDelete'))) return;
              await ref.read(repositoryProvider).deleteMember(memberId);
              refreshData(ref);
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: async.when(
        data: (data) {
          if (data == null) return EmptyState(message: s.t('empty'));
          return FutureBuilder(
            future: Future.wait([
              ref.read(repositoryProvider).listForMember('symptoms', memberId),
              ref.read(repositoryProvider).listForMember('medical_procedures', memberId),
              ref.read(repositoryProvider).listForMember('medical_notes', memberId, orderBy: 'note_date DESC'),
              ref.read(repositoryProvider).listForMember('medical_documents', memberId, orderBy: 'document_date DESC'),
              ref.read(repositoryProvider).listForMember('medical_conditions', memberId),
              ref.read(repositoryProvider).metrics(memberId),
            ]),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final symptoms = snapshot.data![0] as List<Map<String, Object?>>;
              final procedures = snapshot.data![1] as List<Map<String, Object?>>;
              final notes = snapshot.data![2] as List<Map<String, Object?>>;
              final documents = snapshot.data![3] as List<Map<String, Object?>>;
              final conditions = snapshot.data![4] as List<Map<String, Object?>>;
              final metrics = snapshot.data![5] as List;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const DisclaimerBanner(),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(radius: 24, child: Text(data.member.fullName.isEmpty ? '?' : data.member.fullName[0])),
                      title: Text(data.member.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
                      subtitle: Text([
                        data.member.relationship,
                        if (data.member.ageYears != null) '${s.t('age')}: ${data.member.ageYears}',
                        if (data.member.bloodType.isNotEmpty) data.member.bloodType,
                        if (data.member.emergencyPhone.isNotEmpty) data.member.emergencyPhone,
                      ].where((e) => e.isNotEmpty).join(' · ')),
                    ),
                  ),
                  _mapBlock(context, ref, s.t('conditions'), conditions, 'name', 'status', 'diagnosed_on', RecordKind.condition, 'medical_conditions'),
                  _namedBlock(context, ref, s.t('allergies'), data.allergies, RecordKind.allergy),
                  _namedBlock(context, ref, s.t('medications'), data.activeMedications, RecordKind.medication),
                  _namedBlock(context, ref, s.t('labs'), data.recentLabs, RecordKind.lab, memberId),
                  _namedBlock(context, ref, s.t('upcoming'), data.upcomingAppointments, RecordKind.appointment),
                  _mapBlock(context, ref, s.t('symptoms'), symptoms, 'name', 'severity', 'started_at', RecordKind.symptom, 'symptoms'),
                  _mapBlock(context, ref, s.t('procedures'), procedures, 'name', 'hospital', 'procedure_date', RecordKind.procedure, 'medical_procedures'),
                  _mapBlock(context, ref, s.t('notes'), notes, 'title', 'body', 'note_date', RecordKind.note, 'medical_notes'),
                  _mapBlock(context, ref, s.t('documents'), documents, 'title', 'category', 'document_date', RecordKind.document, 'medical_documents'),
                  SectionCard(
                    title: s.t('measurements'),
                    addLabel: s.t('add'),
                    onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.metric, memberId: memberId))),
                    child: metrics.isEmpty
                        ? Text(s.t('empty'))
                        : Column(
                            children: [
                              for (final metric in metrics.reversed.take(8))
                                RecordTile(
                                  title: '${metric.metricName}: ${metric.displayValue}',
                                  subtitle: formatWhen(metric.recordedAt),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RecordFormScreen(
                                        kind: RecordKind.metric,
                                        memberId: memberId,
                                        existing: metric.toFormMap(),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ],
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(message: '$error'),
      ),
    );
  }

  Widget _namedBlock(BuildContext context, WidgetRef ref, String title, List items, RecordKind kind, [int? editMemberId]) {
    final s = ref.watch(stringsProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        title: title,
        addLabel: s.t('add'),
        onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: kind, memberId: memberId))),
        child: items.isEmpty
            ? Text(s.t('empty'))
            : Column(
                children: [
                  for (final item in items)
                    RecordTile(
                      title: item.title,
                      subtitle: [item.subtitle, formatWhen(item.when)].where((e) => e.toString().isNotEmpty).join(' · '),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RecordFormScreen(
                            kind: kind,
                            memberId: editMemberId ?? memberId,
                            existing: item.extra.isEmpty
                                ? {
                                    'id': item.id,
                                    'member_id': item.memberId,
                                  }
                                : item.extra,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _mapBlock(
    BuildContext context,
    WidgetRef ref,
    String title,
    List<Map<String, Object?>> rows,
    String titleKey,
    String subtitleKey,
    String whenKey,
    RecordKind kind,
    String table,
  ) {
    final s = ref.watch(stringsProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        title: title,
        addLabel: s.t('add'),
        onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: kind, memberId: memberId))),
        child: rows.isEmpty
            ? Text(s.t('empty'))
            : Column(
                children: [
                  for (final row in rows)
                    RecordTile(
                      title: '${row[titleKey] ?? ''}',
                      subtitle: ['${row[subtitleKey] ?? ''}', formatWhen('${row[whenKey] ?? ''}')].where((e) => e.isNotEmpty).join(' · '),
                      onTap: kind == RecordKind.document
                          ? () => openStoredDocument(
                                context,
                                ref,
                                documentId: row['id'] as int,
                                filePath: '${row['file_path'] ?? ''}',
                                fileName: '${row['file_name'] ?? row['title']}',
                                mimeType: '${row['mime_type'] ?? 'application/octet-stream'}',
                              )
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RecordFormScreen(kind: kind, memberId: memberId, existing: row),
                                ),
                              ),
                      onDelete: () async {
                        if (!await confirmDelete(context, s.t('confirmDelete'))) return;
                        if (table == 'medical_documents') {
                          await ref.read(documentStoreProvider).delete(row['id'] as int, '${row['file_path'] ?? ''}');
                        }
                        await ref.read(repositoryProvider).delete(table, row['id'] as int);
                        refreshData(ref);
                      },
                    ),
                ],
              ),
      ),
    );
  }
}
