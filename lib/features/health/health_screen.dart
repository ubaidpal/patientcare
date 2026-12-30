import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
              ]),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final types = snapshot.data![0] as List;
                final allMetrics = snapshot.data![1] as List;
                final tests = snapshot.data![2] as List;
                final allLabs = snapshot.data![3] as List<Map<String, Object?>>;
                _typeId ??= types.isEmpty ? null : types.first.id as int?;
                _labTestId ??= tests.isEmpty ? null : tests.first.id as int?;
                final metrics = _typeId == null ? allMetrics : allMetrics.where((m) => m.metricTypeId == _typeId).toList();
                final labs = _labTestId == null ? allLabs : allLabs.where((row) => row['lab_test_id'] == _labTestId).toList();
                final numeric = metrics.where((m) => m.value != null).toList();
                final labNumeric = labs.where((row) => double.tryParse('${row['value']}') != null).toList();
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const MemberPicker(),
                    const SizedBox(height: 12),
                    const DisclaimerBanner(),
                    const SizedBox(height: 12),
                    SectionCard(
                      title: s.t('measurements'),
                      addLabel: s.t('add'),
                      onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordFormScreen(kind: RecordKind.metric, memberId: memberId))),
                      child: Column(
                        children: [
                          DropdownButtonFormField<int>(
                            initialValue: _typeId,
                            items: [
                              for (final type in types)
                                DropdownMenuItem(value: type.id as int, child: Text('${type.name} (${type.unit})')),
                            ],
                            onChanged: (value) => setState(() => _typeId = value),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 220,
                            child: numeric.length < 2
                                ? Center(child: Text(s.t('noChartData')))
                                : LineChart(
                                    LineChartData(
                                      titlesData: const FlTitlesData(show: false),
                                      gridData: const FlGridData(show: true),
                                      borderData: FlBorderData(show: false),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: [
                                            for (var i = 0; i < numeric.length; i++)
                                              FlSpot(i.toDouble(), numeric[i].value as double),
                                          ],
                                          isCurved: true,
                                          color: const Color(0xFF0F766E),
                                          barWidth: 3,
                                        ),
                                        if (numeric.any((m) => m.valueSecondary != null))
                                          LineChartBarData(
                                            spots: [
                                              for (var i = 0; i < numeric.length; i++)
                                                FlSpot(i.toDouble(), (numeric[i].valueSecondary as double?) ?? 0),
                                            ],
                                            isCurved: true,
                                            color: const Color(0xFFB45309),
                                            barWidth: 3,
                                          ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 8),
                          for (final metric in metrics.reversed)
                            RecordTile(
                              title: '${metric.metricName}: ${metric.displayValue}',
                              subtitle: formatWhen(metric.recordedAt),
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
                              for (final test in tests) DropdownMenuItem(value: test.id as int, child: Text('${test.name}')),
                            ],
                            onChanged: (value) => setState(() => _labTestId = value),
                          ),
                          const SizedBox(height: 12),
                          Text(s.t('labTrend'), style: Theme.of(context).textTheme.titleSmall),
                          SizedBox(
                            height: 200,
                            child: labNumeric.length < 2
                                ? Center(child: Text(s.t('noChartData')))
                                : LineChart(
                                    LineChartData(
                                      titlesData: const FlTitlesData(show: false),
                                      gridData: const FlGridData(show: true),
                                      borderData: FlBorderData(show: false),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: [
                                            for (var i = 0; i < labNumeric.length; i++)
                                              FlSpot(i.toDouble(), double.parse('${labNumeric[i]['value']}')),
                                          ],
                                          isCurved: true,
                                          color: const Color(0xFF1D4ED8),
                                          barWidth: 3,
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 8),
                          if (labs.isEmpty) Text(s.t('empty')),
                          for (final lab in labs.reversed)
                            RecordTile(
                              title: '${lab['test_name']}: ${lab['value']} ${lab['unit'] ?? lab['default_unit'] ?? ''}',
                              subtitle:
                                  '${formatWhen('${lab['tested_at'] ?? ''}')} · ${s.t('referenceRange')}: ${lab['reference_low'] ?? lab['catalog_low'] ?? '-'} – ${lab['reference_high'] ?? lab['catalog_high'] ?? '-'}',
                            ),
                          TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecordFormScreen(kind: RecordKind.customLab))),
                            child: Text(s.t('customLab')),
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
}
