import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/vitals.dart';

class ChartPoint {
  const ChartPoint({
    required this.value,
    required this.flag,
    this.secondary,
    this.secondaryFlag = RangeFlag.unknown,
  });

  final double value;
  final double? secondary;
  final RangeFlag flag;
  final RangeFlag secondaryFlag;
}

class HistoryChart extends StatelessWidget {
  const HistoryChart({
    super.key,
    required this.points,
    this.low,
    this.high,
    this.secondaryLow,
    this.secondaryHigh,
    this.height = 220,
  });

  final List<ChartPoint> points;
  final double? low;
  final double? high;
  final double? secondaryLow;
  final double? secondaryHigh;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(height: height, child: const Center(child: Text('')));
    }
    final values = <double>[
      for (final point in points) point.value,
      for (final point in points)
        if (point.secondary != null) point.secondary!,
      ?low,
      ?high,
      ?secondaryLow,
      ?secondaryHigh,
    ];
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final pad = ((maxY - minY).abs() * 0.15).clamp(4, 20).toDouble();
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: minY - pad,
          maxY: maxY + pad,
          titlesData: const FlTitlesData(show: false),
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              if (low != null) HorizontalLine(y: low!, color: const Color(0xFF64748B), strokeWidth: 1, dashArray: [6, 4]),
              if (high != null) HorizontalLine(y: high!, color: const Color(0xFF64748B), strokeWidth: 1, dashArray: [6, 4]),
              if (secondaryHigh != null)
                HorizontalLine(y: secondaryHigh!, color: const Color(0xFFB45309), strokeWidth: 1, dashArray: [4, 4]),
            ],
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value)],
              isCurved: points.length > 2,
              color: AppTheme.teal,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) {
                  return FlDotCirclePainter(radius: 4, color: _color(points[index].flag), strokeWidth: 0);
                },
              ),
            ),
            if (points.any((point) => point.secondary != null))
              LineChartBarData(
                spots: [
                  for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].secondary ?? points[i].value),
                ],
                isCurved: points.length > 2,
                color: AppTheme.warn,
                barWidth: 3,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, bar, index) {
                    return FlDotCirclePainter(radius: 4, color: _color(points[index].secondaryFlag), strokeWidth: 0);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _color(RangeFlag flag) {
    switch (flag) {
      case RangeFlag.low:
        return const Color(0xFF1D4ED8);
      case RangeFlag.high:
      case RangeFlag.crisis:
        return const Color(0xFFB91C1C);
      case RangeFlag.elevated:
        return AppTheme.warn;
      case RangeFlag.typical:
      case RangeFlag.unknown:
        return AppTheme.teal;
    }
  }
}

class RangeBadge extends StatelessWidget {
  const RangeBadge({super.key, required this.assessment, required this.label});

  final RangeAssessment assessment;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (assessment.flag) {
      RangeFlag.low => const Color(0xFF1D4ED8),
      RangeFlag.high || RangeFlag.crisis => const Color(0xFFB91C1C),
      RangeFlag.elevated => AppTheme.warn,
      RangeFlag.typical => AppTheme.teal,
      RangeFlag.unknown => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class AlertBanner extends StatelessWidget {
  const AlertBanner({super.key, required this.messages});

  final List<String> messages;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) return const SizedBox.shrink();
    return Card(
      color: const Color(0xFFFFF1F2),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final message in messages)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFB91C1C)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(message, style: const TextStyle(height: 1.35, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
