import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/file_out.dart';
import '../../shared/date_groups.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import '../forms/record_form_screen.dart';
import 'audio_visit_screen.dart';
import 'document_viewer.dart';

class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  final _search = TextEditingController();
  String _category = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    ref.watch(epochProvider);
    final members = ref.watch(membersProvider).value ?? [];
    final memberId = memberIdOf(members, ref.watch(selectedMemberProvider));
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('records'))),
      body: memberId == null
          ? EmptyState(message: s.t('noMembers'))
          : FutureBuilder(
              future: Future.wait([
                ref.read(repositoryProvider).listForMember('medical_documents', memberId, orderBy: 'document_date DESC'),
                ref.read(repositoryProvider).listForMember('medical_notes', memberId, orderBy: 'note_date DESC'),
                ref.read(repositoryProvider).listForMember('medical_procedures', memberId),
                ref.read(repositoryProvider).doctors(),
                ref.read(repositoryProvider).listForMember('medical_conditions', memberId),
                ref.read(repositoryProvider).listForMember('symptoms', memberId),
                ref.read(repositoryProvider).listForMember('allergies', memberId),
                ref.read(repositoryProvider).summary(memberId, from: DateTime(now.year, now.month, 1), to: now),
                ref.read(repositoryProvider).summary(memberId, from: DateTime(now.year, 1, 1), to: now),
                ref.read(repositoryProvider).listForMember('doctor_audio', memberId, orderBy: 'recorded_at DESC'),
              ]),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data![0] as List<Map<String, Object?>>;
                final notes = snapshot.data![1] as List<Map<String, Object?>>;
                final procedures = snapshot.data![2] as List<Map<String, Object?>>;
                final doctors = snapshot.data![3] as List;
                final conditions = snapshot.data![4] as List<Map<String, Object?>>;
                final symptoms = snapshot.data![5] as List<Map<String, Object?>>;
                final allergies = snapshot.data![6] as List<Map<String, Object?>>;
                final monthly = snapshot.data![7];
                final yearly = snapshot.data![8];
                final audio = snapshot.data![9] as List<Map<String, Object?>>;
                final query = _search.text.trim().toLowerCase();
                bool match(String value) => query.isEmpty || value.toLowerCase().contains(query);
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const MemberPicker(),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      decoration: InputDecoration(labelText: s.t('searchRecords'), prefixIcon: const Icon(Icons.search)),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in {
                          'all': s.t('all'),
                          'documents': s.t('documents'),
                          'audio': s.t('doctorAudio'),
                          'notes': s.t('notes'),
                          'procedures': s.t('procedures'),
                          'conditions': s.t('conditions'),
                          'symptoms': s.t('symptoms'),
                          'allergies': s.t('allergies'),
                          'doctors': s.t('doctors'),
                        }.entries)
                          FilterChip(
                            label: Text(entry.value),
                            selected: _category == entry.key,
                            onSelected: (_) => setState(() => _category = entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _summaryCard(s.t('monthlySummary'), monthly, s),
                    const SizedBox(height: 12),
                    _summaryCard(s.t('yearlySummary'), yearly, s),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton(
                          onPressed: () async {
                            final bytes = await ref.read(exporterProvider).memberPdf(memberId);
                            await shareBytes(fileName: 'patientcare-report.pdf', bytes: bytes, mimeType: 'application/pdf');
                          },
                          child: Text(s.t('exportPdf')),
                        ),
                        FilledButton.tonal(
                          onPressed: () async {
                            final csv = await ref.read(exporterProvider).memberCsv(memberId);
                            await shareTextFile(fileName: 'patientcare-report.csv', contents: csv, mimeType: 'text/csv');
                          },
                          child: Text(s.t('exportCsv')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_category == 'all' || _category == 'documents')
                      _documentSection(
                        context,
                        s,
                        docs.where((row) => match('${row['title']}') || match('${row['category']}') || match('${row['file_name']}')).toList(),
                        memberId,
                      ),
                    if (_category == 'all' || _category == 'audio')
                      _audioSection(
                        context,
                        s,
                        audio.where((row) => match('${row['title']}') || match('${row['notes']}')).toList(),
                        memberId,
                      ),
                    if (_category == 'all' || _category == 'notes')
                      _section(context, s, s.t('notes'), notes.where((row) => match('${row['title']}') || match('${row['body']}')).toList(), 'title', RecordKind.note, memberId, 'medical_notes'),
                    if (_category == 'all' || _category == 'procedures')
                      _section(context, s, s.t('procedures'), procedures.where((row) => match('${row['name']}')).toList(), 'name', RecordKind.procedure, memberId, 'medical_procedures'),
                    if (_category == 'all' || _category == 'conditions')
                      _section(context, s, s.t('conditions'), conditions.where((row) => match('${row['name']}')).toList(), 'name', RecordKind.condition, memberId, 'medical_conditions'),
                    if (_category == 'all' || _category == 'symptoms')
                      _section(context, s, s.t('symptoms'), symptoms.where((row) => match('${row['name']}')).toList(), 'name', RecordKind.symptom, memberId, 'symptoms'),
                    if (_category == 'all' || _category == 'allergies')
                      _section(context, s, s.t('allergies'), allergies.where((row) => match('${row['allergen']}')).toList(), 'allergen', RecordKind.allergy, memberId, 'allergies'),
                    if (_category == 'all' || _category == 'doctors')
                      SectionCard(
                        title: s.t('doctors'),
                        addLabel: s.t('add'),
                        onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecordFormScreen(kind: RecordKind.doctor))),
                        child: doctors.isEmpty
                            ? Text(s.t('empty'))
                            : Column(
                                children: [
                                  for (final doctor in doctors.where((item) => match(item.name) || match(item.specialty)))
                                    RecordTile(
                                      title: doctor.name,
                                      subtitle: '${doctor.specialty} · ${doctor.hospital}',
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => RecordFormScreen(
                                            kind: RecordKind.doctor,
                                            existing: {
                                              'id': doctor.id,
                                              'name': doctor.name,
                                              'specialty': doctor.specialty,
                                              'hospital': doctor.hospital,
                                              'phone': doctor.phone,
                                              'email': doctor.email,
                                              'address': doctor.address,
                                              'notes': doctor.notes,
                                            },
                                          ),
                                        ),
                                      ),
                                      onDelete: () async {
                                        if (!await confirmDelete(context, s.t('confirmDelete'))) return;
                                        await ref.read(repositoryProvider).deleteDoctor(doctor.id!);
                                        refreshData(ref);
                                      },
                                    ),
                                ],
                              ),
                      ),
                  ],
                );
              },
            ),
    );
  }

  Widget _summaryCard(String title, dynamic summary, dynamic s) {
    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${s.t('measurements')}: ${summary.measurements}'),
          Text('${s.t('labs')}: ${summary.labs}'),
          Text('${s.t('appointments')}: ${summary.appointments}'),
          Text('${s.t('adherenceRate')}: ${summary.adherenceLabel}'),
          const SizedBox(height: 8),
          Text(s.t('summaryNote')),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context,
    dynamic s,
    String title,
    List<Map<String, Object?>> rows,
    String titleKey,
    RecordKind kind,
    int memberId,
    String table, {
    Future<void> Function(Map<String, Object?> row)? onOpen,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
                      subtitle: '${row['document_date'] ?? row['note_date'] ?? row['procedure_date'] ?? row['diagnosed_on'] ?? row['notes'] ?? row['body'] ?? row['status'] ?? ''}',
                      onTap: onOpen != null
                          ? () => onOpen(row)
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => RecordFormScreen(kind: kind, memberId: memberId, existing: row)),
                              ),
                      trailing: onOpen == null
                          ? null
                          : Wrap(
                              children: [
                                IconButton(
                                  tooltip: s.t('openDocument'),
                                  onPressed: () => onOpen(row),
                                  icon: const Icon(Icons.open_in_new),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    if (!await confirmDelete(context, s.t('confirmDelete'))) return;
                                    await ref.read(documentStoreProvider).delete(row['id'] as int, '${row['file_path'] ?? ''}');
                                    await ref.read(repositoryProvider).delete(table, row['id'] as int);
                                    refreshData(ref);
                                  },
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                      onDelete: onOpen != null
                          ? null
                          : () async {
                              if (!await confirmDelete(context, s.t('confirmDelete'))) return;
                              await ref.read(repositoryProvider).delete(table, row['id'] as int);
                              refreshData(ref);
                            },
                    ),
                ],
              ),
      ),
    );
  }

  Widget _documentSection(
    BuildContext context,
    dynamic s,
    List<Map<String, Object?>> docs,
    int memberId,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        title: s.t('documents'),
        addLabel: s.t('add'),
        onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.document, memberId: memberId))),
        child: DateGroupedList(
          rows: docs,
          dateOf: (row) => '${row['document_date'] ?? row['created_at'] ?? ''}',
          empty: Text(s.t('empty')),
          itemBuilder: (row) => RecordTile(
            title: '${row['title'] ?? ''}',
            subtitle: '${row['category'] ?? ''} · ${row['file_name'] ?? ''} · ${formatWhen('${row['document_date'] ?? ''}')}',
            onTap: () => openStoredDocument(
              context,
              ref,
              documentId: row['id'] as int,
              filePath: '${row['file_path'] ?? ''}',
              fileName: '${row['file_name'] ?? row['title']}',
              mimeType: '${row['mime_type'] ?? 'application/octet-stream'}',
            ),
            trailing: Wrap(
              children: [
                IconButton(
                  tooltip: s.t('edit'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.document, memberId: memberId, existing: row)),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: s.t('openDocument'),
                  onPressed: () => openStoredDocument(
                    context,
                    ref,
                    documentId: row['id'] as int,
                    filePath: '${row['file_path'] ?? ''}',
                    fileName: '${row['file_name'] ?? row['title']}',
                    mimeType: '${row['mime_type'] ?? 'application/octet-stream'}',
                  ),
                  icon: const Icon(Icons.open_in_new),
                ),
                IconButton(
                  onPressed: () async {
                    if (!await confirmDelete(context, s.t('confirmDelete'))) return;
                    await ref.read(documentStoreProvider).delete(row['id'] as int, '${row['file_path'] ?? ''}');
                    await ref.read(repositoryProvider).delete('medical_documents', row['id'] as int);
                    refreshData(ref);
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _audioSection(
    BuildContext context,
    dynamic s,
    List<Map<String, Object?>> rows,
    int memberId,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        title: s.t('doctorAudio'),
        addLabel: s.t('add'),
        onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AudioVisitScreen(memberId: memberId))),
        child: DateGroupedList(
          rows: rows,
          dateOf: (row) => '${row['recorded_at'] ?? ''}',
          empty: Text(s.t('empty')),
          itemBuilder: (row) => RecordTile(
            title: '${row['title'] ?? ''}',
            subtitle: '${row['file_name'] ?? ''} · ${formatWhen('${row['recorded_at'] ?? ''}')}',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AudioVisitScreen(memberId: memberId, existing: row)),
            ),
            onDelete: () async {
              if (!await confirmDelete(context, s.t('confirmDelete'))) return;
              await ref.read(audioStoreProvider).delete(row['id'] as int, '${row['file_path'] ?? ''}');
              await ref.read(repositoryProvider).delete('doctor_audio', row['id'] as int);
              refreshData(ref);
            },
          ),
        ),
      ),
    );
  }
}
