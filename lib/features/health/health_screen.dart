import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/vitals.dart';
import '../../data/models.dart';
import '../../shared/history_chart.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import '../forms/record_form_screen.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  int? _typeId;
  int? _labTestId;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final members = ref.watch(membersProvider).value ?? [];
    final memberId = memberIdOf(members, ref.watch(selectedMemberProvider));
    ref.watch(epochProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('health'))),
      body: memberId == null
          ? EmptyState(message: s.t('noMembers'))
          : FutureBuilder(
              future: Future.wait([
                ref.read(repositoryProvider).metricTypes(),
                ref.read(repositoryProvider).metrics(memberId),
                ref.read(repositoryProvider).labTests(),
                ref.read(repositoryProvider).labHistory(memberId),
                ref.read(repositoryProvider).listForMember('symptoms', memberId, orderBy: 'started_at ASC'),
              ]),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final types = (snapshot.data![0] as List).cast<MetricType>();
                final allMetrics = (snapshot.data![1] as List).cast<HealthMetric>();
                final tests = (snapshot.data![2] as List).cast<LabTest>();
                final allLabs = (snapshot.data![3] as List).cast<Map<String, Object?>>();
                final symptoms = (snapshot.data![4] as List).cast<Map<String, Object?>>();
                _typeId ??= types.isEmpty ? null : types.first.id;
                _labTestId ??= tests.isEmpty ? null : tests.first.id;
                MetricType? selectedType;
                for (final type in types) {
                  if (type.id == _typeId) selectedType = type;
                }
                LabTest? selectedLab;
                for (final test in tests) {
                  if (test.id == _labTestId) selectedLab = test;
                }
                final metrics = _typeId == null ? allMetrics : allMetrics.where((m) => m.metricTypeId == _typeId).toList();
                final labs = _labTestId == null ? allLabs : allLabs.where((row) => row['lab_test_id'] == _labTestId).toList();
                final chartMetrics = metrics.where((m) => m.chartValue != null).toList();
                final labNumeric = labs.where((row) => double.tryParse('${row['value']}') != null).toList();
                final alerts = _alerts(s.t, allMetrics, types, symptoms);
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const MemberPicker(),
                    const SizedBox(height: 12),
                    const DisclaimerBanner(),
                    if (alerts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      AlertBanner(messages: [s.t('alertDisclaimer'), ...alerts]),
                    ],
                    const SizedBox(height: 12),
                    SectionCard(
                      title: s.t('measurements'),
                      addLabel: s.t('add'),
                      onAdd: () async {
                        final savedType = await Navigator.push<int>(
                          context,
                          MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.metric, memberId: memberId)),
                        );
                        if (savedType != null && mounted) setState(() => _typeId = savedType);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<int>(
                            initialValue: _typeId,
                            items: [
                              for (final type in types)
                                DropdownMenuItem(value: type.id, child: Text('${type.name} (${type.unit})')),
                            ],
                            onChanged: (value) => setState(() => _typeId = value),
                          ),
                          const SizedBox(height: 12),
                          Text(s.t('chartHint'), style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 8),
                          if (chartMetrics.isEmpty)
                            SizedBox(height: 120, child: Center(child: Text(s.t('empty'))))
                          else ...[
                            HistoryChart(
                              points: [
                                for (final metric in chartMetrics)
                                  ChartPoint(
                                    value: metric.chartValue!,
                                    secondary: metric.chartSecondary,
                                    flag: _metricAssessment(metric, selectedType).systolicFlag == RangeFlag.unknown
                                        ? _metricAssessment(metric, selectedType).flag
                                        : _metricAssessment(metric, selectedType).systolicFlag,
                                    secondaryFlag: _metricAssessment(metric, selectedType).diastolicFlag,
                                  ),
                              ],
                              low: selectedType?.referenceLow,
                              high: selectedType?.referenceHigh,
                              secondaryLow: selectedType?.secondaryLow,
                              secondaryHigh: selectedType?.secondaryHigh,
                            ),
                            if (chartMetrics.length == 1)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(s.t('onePointChart')),
                              ),
                          ],
                          const SizedBox(height: 8),
                          for (final metric in metrics.reversed)
                            RecordTile(
                              title: '${metric.metricName}: ${metric.displayValue}',
                              subtitle: formatWhen(metric.recordedAt),
                              onTap: () async {
                                final savedType = await Navigator.push<int>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RecordFormScreen(
                                      kind: RecordKind.metric,
                                      memberId: memberId,
                                      existing: metric.toFormMap(),
                                    ),
                                  ),
                                );
                                if (savedType != null && mounted) setState(() => _typeId = savedType);
                              },
                              trailing: RangeBadge(
                                assessment: _metricAssessment(metric, selectedType),
                                label: s.t(_metricAssessment(metric, selectedType).labelKey),
                              ),
                            ),
                          TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecordFormScreen(kind: RecordKind.customMetric))),
                            child: Text(s.t('customMetric')),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      title: s.t('labs'),
                      addLabel: s.t('add'),
                      onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.lab, memberId: memberId))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<int>(
                            initialValue: _labTestId,
                            decoration: InputDecoration(labelText: s.t('labTest')),
                            items: [
                              for (final test in tests) DropdownMenuItem(value: test.id, child: Text(test.name)),
                            ],
                            onChanged: (value) => setState(() => _labTestId = value),
                          ),
                          const SizedBox(height: 12),
                          Text(s.t('labTrend'), style: Theme.of(context).textTheme.titleSmall),
                          if (labNumeric.isEmpty)
                            SizedBox(height: 120, child: Center(child: Text(s.t('empty'))))
                          else
                            HistoryChart(
                              height: 200,
                              low: selectedLab?.referenceLow,
                              high: selectedLab?.referenceHigh,
                              points: [
                                for (final lab in labNumeric)
                                  ChartPoint(
                                    value: double.parse('${lab['value']}'),
                                    flag: assessLab(
                                      double.parse('${lab['value']}'),
                                      low: (lab['reference_low'] as num?)?.toDouble() ?? selectedLab?.referenceLow,
                                      high: (lab['reference_high'] as num?)?.toDouble() ?? selectedLab?.referenceHigh,
                                    ).flag,
                                  ),
                              ],
                            ),
                          const SizedBox(height: 8),
                          if (labs.isEmpty) Text(s.t('empty')),
                          for (final lab in labs.reversed)
                            RecordTile(
                              title: '${lab['test_name']}: ${lab['value']} ${lab['unit'] ?? lab['default_unit'] ?? ''}',
                              subtitle:
                                  '${formatWhen('${lab['tested_at'] ?? ''}')} · ${s.t('referenceRange')}: ${lab['reference_low'] ?? lab['catalog_low'] ?? '-'} – ${lab['reference_high'] ?? lab['catalog_high'] ?? '-'}',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RecordFormScreen(kind: RecordKind.lab, memberId: memberId, existing: lab),
                                ),
                              ),
                              trailing: RangeBadge(
                                assessment: assessLab(
                                  double.tryParse('${lab['value']}'),
                                  low: (lab['reference_low'] as num?)?.toDouble() ?? (lab['catalog_low'] as num?)?.toDouble(),
                                  high: (lab['reference_high'] as num?)?.toDouble() ?? (lab['catalog_high'] as num?)?.toDouble(),
                                ),
                                label: s.t(
                                  assessLab(
                                    double.tryParse('${lab['value']}'),
                                    low: (lab['reference_low'] as num?)?.toDouble() ?? (lab['catalog_low'] as num?)?.toDouble(),
                                    high: (lab['reference_high'] as num?)?.toDouble() ?? (lab['catalog_high'] as num?)?.toDouble(),
                                  ).labelKey,
                                ),
                              ),
                            ),
                          TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecordFormScreen(kind: RecordKind.customLab))),
                            child: Text(s.t('customLab')),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      title: s.t('severityChart'),
                      child: symptoms.isEmpty
                          ? Text(s.t('empty'))
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                HistoryChart(
                                  height: 180,
                                  low: 1,
                                  high: 3,
                                  points: [
                                    for (final symptom in symptoms)
                                      ChartPoint(
                                        value: (symptom['severity'] as num?)?.toDouble() ?? 1,
                                        flag: assessSeverity((symptom['severity'] as num?)?.toInt() ?? 1).flag,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                for (final symptom in symptoms.reversed.take(6))
                                  RecordTile(
                                    title: '${symptom['name']}',
                                    subtitle: '${s.t('severity')}: ${symptom['severity']} · ${formatWhen('${symptom['started_at'] ?? ''}')}',
                                    trailing: RangeBadge(
                                      assessment: assessSeverity((symptom['severity'] as num?)?.toInt() ?? 1),
                                      label: s.t(assessSeverity((symptom['severity'] as num?)?.toInt() ?? 1).labelKey),
                                    ),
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

  RangeAssessment _metricAssessment(HealthMetric metric, MetricType? type) {
    return assessMetric(
      name: metric.metricName,
      valueKind: type?.valueKind ?? (metric.chartSecondary != null ? 'pair' : 'number'),
      value: metric.chartValue,
      secondary: metric.chartSecondary,
      low: type?.referenceLow,
      high: type?.referenceHigh,
      secondaryLow: type?.secondaryLow,
      secondaryHigh: type?.secondaryHigh,
    );
  }

  List<String> _alerts(
    String Function(String) t,
    List<HealthMetric> metrics,
    List<MetricType> types,
    List<Map<String, Object?>> symptoms,
  ) {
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
        alerts.add('${latestBp.metricName} ${latestBp.displayValue}: ${t(assessment.labelKey)}');
      }
    }
    if (latestGlucose != null) {
      final assessment = assessGlucose(latestGlucose.chartValue);
      if (assessment.alarming) {
        alerts.add('${latestGlucose.metricName} ${latestGlucose.displayValue}: ${t(assessment.labelKey)}');
      }
    }
    for (final symptom in symptoms.reversed.take(3)) {
      final severity = (symptom['severity'] as num?)?.toInt() ?? 1;
      final assessment = assessSeverity(severity);
      if (assessment.alarming) {
        alerts.add('${symptom['name']} · ${t('severity')} $severity: ${t(assessment.labelKey)}');
      }
    }
    return alerts;
  }
}
