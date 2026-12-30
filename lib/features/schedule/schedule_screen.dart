import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../shared/save_feedback.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import '../forms/record_form_screen.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    ref.watch(epochProvider);
    final members = ref.watch(membersProvider).value ?? [];
    final memberId = memberIdOf(members, ref.watch(selectedMemberProvider));
    return Scaffold(
      appBar: AppBar(title: Text(s.t('schedule'))),
      body: FutureBuilder(
        future: Future.wait([
          if (memberId != null) ref.read(repositoryProvider).todayScheduleForMember(memberId) else Future.value(<Map<String, Object?>>[]),
          if (memberId != null) ref.read(repositoryProvider).todayDoseStatus(memberId) else Future.value(<int, String>{}),
          ref.read(repositoryProvider).upcomingAppointments(),
          if (memberId != null) ref.read(repositoryProvider).reminders(memberId: memberId) else Future.value(<Map<String, Object?>>[]),
          if (memberId != null) ref.read(repositoryProvider).adherenceLogs(memberId) else Future.value(<Map<String, Object?>>[]),
        ]),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final doses = snapshot.data![0] as List<Map<String, Object?>>;
          final statuses = snapshot.data![1] as Map<int, String>;
          final appointments = snapshot.data![2] as List<Map<String, Object?>>;
          final reminders = snapshot.data![3] as List<Map<String, Object?>>;
          final logs = snapshot.data![4] as List<Map<String, Object?>>;
          final dayAppointments = appointments.where((item) {
            final when = parseStoredDate('${item['scheduled_at'] ?? ''}');
            return when != null && sameCalendarDay(when, _selected);
          }).toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.t('notificationsLimited')),
              const SizedBox(height: 12),
              const MemberPicker(),
              const SizedBox(height: 12),
              SectionCard(
                title: s.t('calendar'),
                child: _calendar(appointments),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: s.t('medsDue'),
                addLabel: s.t('add'),
                onAdd: memberId == null
                    ? null
                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.schedule, memberId: memberId))),
                child: doses.isEmpty
                    ? Text(s.t('empty'))
                    : Column(
                        children: [
                          for (final dose in doses)
                            RecordTile(
                              title: '${dose['med_name']}',
                              subtitle:
                                  '${formatStoredTime('${dose['time_of_day'] ?? ''}')} · ${dose['dose_amount'] ?? dose['dosage'] ?? ''}${statuses[dose['id']] == null ? '' : ' · ${statuses[dose['id']]}'}',
                              trailing: Wrap(
                                children: [
                                  TextButton(
                                    onPressed: () => _log(dose, 'taken'),
                                    child: Text(s.t('taken')),
                                  ),
                                  TextButton(
                                    onPressed: () => _log(dose, 'missed'),
                                    child: Text(s.t('missed')),
                                  ),
                                  TextButton(
                                    onPressed: () => _log(dose, 'skipped'),
                                    child: Text(s.t('skipped')),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '${s.t('appointments')} · ${s.t('selectedDay')}',
                addLabel: s.t('add'),
                onAdd: memberId == null
                    ? null
                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.appointment, memberId: memberId))),
                child: dayAppointments.isEmpty
                    ? Text(s.t('empty'))
                    : Column(
                        children: [
                          for (final item in dayAppointments)
                            RecordTile(
                              title: '${item['full_name']}: ${item['title']}',
                              subtitle: '${formatWhen(item['scheduled_at'] as String?)} · ${item['location'] ?? ''}',
                              onTap: memberId == null
                                  ? null
                                  : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => RecordFormScreen(
                                            kind: RecordKind.appointment,
                                            memberId: item['member_id'] as int? ?? memberId,
                                            existing: item,
                                          ),
                                        ),
                                      ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: s.t('reminders'),
                addLabel: s.t('add'),
                onAdd: memberId == null
                    ? null
                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.reminder, memberId: memberId))),
                child: reminders.isEmpty
                    ? Text(s.t('empty'))
                    : Column(
                        children: [
                          for (final item in reminders)
                            RecordTile(
                              title: '${item['title']}',
                              subtitle: '${formatWhen('${item['remind_at'] ?? ''}')} · ${item['repeat_rule'] ?? ''}',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RecordFormScreen(kind: RecordKind.reminder, memberId: memberId, existing: item),
                                ),
                              ),
                              onDelete: () async {
                                if (!await confirmDelete(context, s.t('confirmDelete'))) return;
                                await ref.read(notificationProvider).cancel(30000 + (item['id'] as int));
                                await ref.read(repositoryProvider).delete('reminders', item['id'] as int);
                                refreshData(ref);
                              },
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: s.t('adherence'),
                child: logs.isEmpty
                    ? Text(s.t('empty'))
                    : Column(
                        children: [
                          for (final log in logs.take(12))
                            RecordTile(
                              title: '${log['med_name']}',
                              subtitle: '${log['status']} · ${formatWhen('${log['scheduled_at'] ?? ''}')}',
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

  Future<void> _log(Map<String, Object?> dose, String status) async {
    await SaveFeedback.run(context, () {
      return ref.read(repositoryProvider).logDose(
            memberId: dose['member_id'] as int,
            medicationId: dose['medication_id'] as int,
            scheduleId: dose['id'] as int,
            status: status,
          );
    });
    refreshData(ref);
  }

  Widget _calendar(List<Map<String, Object?>> appointments) {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday % 7;
    final marked = <int>{};
    for (final item in appointments) {
      final when = parseStoredDate('${item['scheduled_at'] ?? ''}');
      if (when != null && when.year == _month.year && when.month == _month.month) {
        marked.add(when.day);
      }
    }
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(child: Text('${_month.year}-${_month.month.toString().padLeft(2, '0')}', textAlign: TextAlign.center)),
            IconButton(
              onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: leading + daysInMonth,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
          itemBuilder: (context, index) {
            if (index < leading) return const SizedBox.shrink();
            final day = index - leading + 1;
            final date = DateTime(_month.year, _month.month, day);
            final selected = sameCalendarDay(date, _selected);
            return InkWell(
              onTap: () => setState(() => _selected = date),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF0F766E) : (marked.contains(day) ? const Color(0xFFCCFBF1) : Colors.transparent),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(color: selected ? Colors.white : null, fontWeight: marked.contains(day) ? FontWeight.w700 : FontWeight.w500),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
