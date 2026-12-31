import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/vitals.dart';
import '../../data/models.dart';
import '../../shared/history_chart.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import '../family/member_dashboard_screen.dart';
import '../family/member_form_screen.dart';
import '../forms/record_form_screen.dart';
import '../records/audio_visit_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final membersAsync = ref.watch(membersProvider);
    final selected = ref.watch(selectedMemberProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('appName')),
        actions: [
          IconButton(
            tooltip: s.t('settings'),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: membersAsync.when(
        data: (members) {
          if (members.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const DisclaimerBanner(),
                const SizedBox(height: 16),
                EmptyState(
                  message: s.t('noMembers'),
                  action: FilledButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemberFormScreen())),
                    child: Text(s.t('addMember')),
                  ),
                ),
              ],
            );
          }
          final memberId = memberIdOf(members, selected)!;
          final dashboard = ref.watch(dashboardProvider(memberId));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.t('greeting'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const DisclaimerBanner(),
              const SizedBox(height: 12),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: members.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final active = member.id == memberId;
                    return ChoiceChip(
                      selected: active,
                      label: Text(member.fullName),
                      avatar: CircleAvatar(child: Text(member.fullName.isEmpty ? '?' : member.fullName[0])),
                      onSelected: (_) => ref.read(selectedMemberProvider.notifier).select(member.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: s.t('quickActions'),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _action(context, s.t('addMeasurement'), RecordKind.metric, memberId, Icons.monitor_heart_outlined),
                    _action(context, s.t('addMedication'), RecordKind.medication, memberId, Icons.medication_outlined),
                    _action(context, s.t('addAppointment'), RecordKind.appointment, memberId, Icons.event_outlined),
                    _action(context, s.t('addLab'), RecordKind.lab, memberId, Icons.science_outlined),
                    _action(context, s.t('addNote'), RecordKind.note, memberId, Icons.notes_outlined),
                    _action(context, s.t('addReminder'), RecordKind.reminder, memberId, Icons.notifications_outlined),
                    ActionChip(
                      avatar: const Icon(Icons.mic_none, size: 18),
                      label: Text(s.t('recordDoctorVisit')),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AudioVisitScreen(memberId: memberId)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              dashboard.when(
                data: (data) {
                  if (data == null) return const SizedBox.shrink();
                  return Column(
                    children: [
                      _memberHeader(context, s, data.member),
                      const SizedBox(height: 12),
                      FutureBuilder(
                        future: Future.wait([
                          ref.read(repositoryProvider).metrics(memberId),
                          ref.read(repositoryProvider).listForMember('symptoms', memberId, orderBy: 'started_at DESC'),
                        ]),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const SizedBox.shrink();
                          final metrics = (snapshot.data![0] as List).cast<HealthMetric>();
                          final symptoms = (snapshot.data![1] as List).cast<Map<String, Object?>>();
                          final alerts = <String>[];
                          HealthMetric? latestBp;
                          HealthMetric? latestGlucose;
                          for (final metric in metrics.reversed) {
                            final name = metric.metricName.toLowerCase();
                            if (latestBp == null && name.contains('blood pressure')) latestBp = metric;
                            if (latestGlucose == null && name.contains('glucose')) latestGlucose = metric;
                          }
                          if (latestBp != null) {
                            final assessment = assessBloodPressure(latestBp.chartValue, latestBp.chartSecondary);
                            if (assessment.alarming) {
                              alerts.add('${latestBp.metricName} ${latestBp.displayValue}: ${s.t(assessment.labelKey)}');
                            }
                          }
                          if (latestGlucose != null) {
                            final assessment = assessGlucose(latestGlucose.chartValue);
                            if (assessment.alarming) {
                              alerts.add('${latestGlucose.metricName} ${latestGlucose.displayValue}: ${s.t(assessment.labelKey)}');
                            }
                          }
                          for (final symptom in symptoms.take(3)) {
                            final severity = (symptom['severity'] as num?)?.toInt() ?? 1;
                            final assessment = assessSeverity(severity);
                            if (assessment.alarming) {
                              alerts.add('${symptom['name']} · ${s.t('severity')} $severity: ${s.t(assessment.labelKey)}');
                            }
                          }
                          if (alerts.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AlertBanner(messages: [s.t('alertDisclaimer'), ...alerts]),
                          );
                        },
                      ),
                      SectionCard(
                        title: s.t('todayMeds'),
                        child: data.todayDoses.isEmpty
                            ? Text(s.t('empty'))
                            : Column(
                                children: [
                                  for (final item in data.todayDoses)
                                    RecordTile(
                                      title: item.title,
                                      subtitle: '${formatStoredTime(item.when)} · ${item.subtitle}',
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 12),
                      SectionCard(
                        title: s.t('upcoming'),
                        child: data.upcomingAppointments.isEmpty
                            ? Text(s.t('empty'))
                            : Column(
                                children: [
                                  for (final item in data.upcomingAppointments)
                                    RecordTile(title: item.title, subtitle: formatWhen(item.when)),
                                ],
                              ),
                      ),
                      const SizedBox(height: 12),
                      SectionCard(
                        title: s.t('recentMeasurements'),
                        child: data.recentMetrics.isEmpty
                            ? Text(s.t('empty'))
                            : Column(
                                children: [
                                  for (final item in data.recentMetrics)
                                    RecordTile(title: item.metricName, subtitle: '${item.displayValue} · ${formatWhen(item.recordedAt)}'),
                                ],
                              ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => MemberDashboardScreen(memberId: memberId)),
                        ),
                        child: Text(s.t('openHistory')),
                      ),
                    ],
                  );
                },
                loading: () => const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
                error: (error, _) => Text('$error'),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(message: '$error'),
      ),
    );
  }

  Widget _memberHeader(BuildContext context, dynamic s, FamilyMember member) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(radius: 24, child: Text(member.fullName.isEmpty ? '?' : member.fullName[0])),
        title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text([
          member.relationship,
          if (member.ageYears != null) '${member.ageYears} ${s.t('years')}',
          if (member.bloodType.isNotEmpty) member.bloodType,
        ].where((part) => part.toString().isNotEmpty).join(' · ')),
      ),
    );
  }

  Widget _action(BuildContext context, String label, RecordKind kind, int memberId, IconData icon) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RecordFormScreen(kind: kind, memberId: memberId)),
      ),
    );
  }
}
