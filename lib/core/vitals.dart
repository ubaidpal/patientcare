class BloodPressureReading {
  const BloodPressureReading({required this.systolic, required this.diastolic});

  final double systolic;
  final double diastolic;
}

enum RangeFlag { unknown, low, typical, elevated, high, crisis }

class RangeAssessment {
  const RangeAssessment({
    required this.flag,
    required this.labelKey,
    this.systolicFlag = RangeFlag.unknown,
    this.diastolicFlag = RangeFlag.unknown,
  });

  final RangeFlag flag;
  final String labelKey;
  final RangeFlag systolicFlag;
  final RangeFlag diastolicFlag;

  bool get alarming => flag == RangeFlag.low || flag == RangeFlag.high || flag == RangeFlag.crisis;
}

BloodPressureReading? parseBloodPressure(String raw) {
  final text = raw.trim().replaceAll(' ', '');
  if (text.isEmpty) return null;
  final match = RegExp(r'^(\d+(?:\.\d+)?)[\/\\-](\d+(?:\.\d+)?)$').firstMatch(text);
  if (match == null) return null;
  final systolic = double.tryParse(match.group(1)!);
  final diastolic = double.tryParse(match.group(2)!);
  if (systolic == null || diastolic == null) return null;
  return BloodPressureReading(systolic: systolic, diastolic: diastolic);
}

double? parseMetricNumber(String raw) {
  final text = raw.trim().replaceAll(',', '.');
  if (text.isEmpty) return null;
  return double.tryParse(text);
}

RangeFlag flagForRange(double? value, {double? low, double? high}) {
  if (value == null) return RangeFlag.unknown;
  if (low != null && value < low) return RangeFlag.low;
  if (high != null && value > high) return RangeFlag.high;
  if (low != null || high != null) return RangeFlag.typical;
  return RangeFlag.unknown;
}

RangeAssessment assessBloodPressure(double? systolic, double? diastolic) {
  if (systolic == null || diastolic == null) {
    return const RangeAssessment(flag: RangeFlag.unknown, labelKey: 'rangeUnknown');
  }
  // WHO: hypertension is 140/90 or higher. 120/80 is a normal adult reading.
  // Crisis follows the widely used 180/120 threshold. Low is below 90/60.
  final systolicFlag = systolic < 90
      ? RangeFlag.low
      : systolic >= 180
          ? RangeFlag.crisis
          : systolic >= 140
              ? RangeFlag.high
              : systolic >= 130
                  ? RangeFlag.elevated
                  : RangeFlag.typical;
  final diastolicFlag = diastolic < 60
      ? RangeFlag.low
      : diastolic >= 120
          ? RangeFlag.crisis
          : diastolic >= 90
              ? RangeFlag.high
              : diastolic >= 85
                  ? RangeFlag.elevated
                  : RangeFlag.typical;
  final flag = _worse(systolicFlag, diastolicFlag);
  return RangeAssessment(
    flag: flag,
    labelKey: _labelFor(
      flag,
      lowKey: 'bpLow',
      highKey: 'bpHigh',
      elevatedKey: 'bpElevated',
      typicalKey: 'bpTypical',
      crisisKey: 'bpCrisis',
    ),
    systolicFlag: systolicFlag,
    diastolicFlag: diastolicFlag,
  );
}

RangeAssessment assessGlucose(double? value) {
  if (value == null) {
    return const RangeAssessment(flag: RangeFlag.unknown, labelKey: 'rangeUnknown');
  }
  if (value < 54) {
    return const RangeAssessment(flag: RangeFlag.crisis, labelKey: 'glucoseSevereLow');
  }
  if (value < 70) {
    return const RangeAssessment(flag: RangeFlag.low, labelKey: 'glucoseLow');
  }
  if (value >= 200) {
    return const RangeAssessment(flag: RangeFlag.high, labelKey: 'glucoseHigh');
  }
  if (value > 180) {
    return const RangeAssessment(flag: RangeFlag.elevated, labelKey: 'glucoseElevated');
  }
  return const RangeAssessment(flag: RangeFlag.typical, labelKey: 'glucoseTypical');
}

RangeAssessment assessMetric({
  required String name,
  required String valueKind,
  double? value,
  double? secondary,
  double? low,
  double? high,
  double? secondaryLow,
  double? secondaryHigh,
}) {
  final lower = name.toLowerCase();
  if (valueKind == 'pair' || lower.contains('blood pressure')) {
    return assessBloodPressure(value, secondary);
  }
  if (lower.contains('glucose')) {
    return assessGlucose(value);
  }
  final flag = flagForRange(value, low: low, high: high);
  return RangeAssessment(
    flag: flag,
    labelKey: _labelFor(flag, lowKey: 'rangeLow', highKey: 'rangeHigh', elevatedKey: 'rangeHigh', typicalKey: 'rangeTypical', crisisKey: 'rangeHigh'),
  );
}

RangeAssessment assessLab(double? value, {double? low, double? high}) {
  final flag = flagForRange(value, low: low, high: high);
  return RangeAssessment(
    flag: flag,
    labelKey: _labelFor(flag, lowKey: 'rangeLow', highKey: 'rangeHigh', elevatedKey: 'rangeHigh', typicalKey: 'rangeTypical', crisisKey: 'rangeHigh'),
  );
}

RangeAssessment assessSeverity(int severity) {
  if (severity >= 4) {
    return const RangeAssessment(flag: RangeFlag.high, labelKey: 'severityHigh');
  }
  if (severity == 3) {
    return const RangeAssessment(flag: RangeFlag.elevated, labelKey: 'severityModerate');
  }
  return const RangeAssessment(flag: RangeFlag.typical, labelKey: 'severityMild');
}

RangeFlag _worse(RangeFlag a, RangeFlag b) {
  const order = [RangeFlag.unknown, RangeFlag.typical, RangeFlag.elevated, RangeFlag.low, RangeFlag.high, RangeFlag.crisis];
  return order.indexOf(a) >= order.indexOf(b) ? a : b;
}

String _labelFor(
  RangeFlag flag, {
  required String lowKey,
  required String highKey,
  required String elevatedKey,
  required String typicalKey,
  required String crisisKey,
}) {
  switch (flag) {
    case RangeFlag.low:
      return lowKey;
    case RangeFlag.high:
      return highKey;
    case RangeFlag.crisis:
      return crisisKey;
    case RangeFlag.elevated:
      return elevatedKey;
    case RangeFlag.typical:
      return typicalKey;
    case RangeFlag.unknown:
      return 'rangeUnknown';
  }
}

String formatMetricNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
