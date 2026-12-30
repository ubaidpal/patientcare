import 'package:flutter_test/flutter_test.dart';
import 'package:patientcare/core/vitals.dart';
import 'package:patientcare/data/models.dart';

void main() {
  test('parses combined blood pressure values', () {
    final reading = parseBloodPressure('120/80');
    expect(reading, isNotNull);
    expect(reading!.systolic, 120);
    expect(reading.diastolic, 80);
    expect(parseBloodPressure('120 / 80')!.systolic, 120);
  });

  test('classifies blood pressure and glucose tracking ranges', () {
    expect(assessBloodPressure(118, 76).flag, RangeFlag.typical);
    expect(assessBloodPressure(120, 80).flag, RangeFlag.typical);
    expect(assessBloodPressure(120, 80).alarming, isFalse);
    expect(assessBloodPressure(120, 80).labelKey, 'bpTypical');
    expect(assessBloodPressure(135, 86).flag, RangeFlag.elevated);
    expect(assessBloodPressure(135, 86).alarming, isFalse);
    expect(assessBloodPressure(150, 95).flag, RangeFlag.high);
    expect(assessBloodPressure(150, 95).alarming, isTrue);
    expect(assessBloodPressure(182, 121).flag, RangeFlag.crisis);
    expect(assessBloodPressure(85, 55).flag, RangeFlag.low);
    expect(assessGlucose(92).flag, RangeFlag.typical);
    expect(assessGlucose(168).flag, RangeFlag.typical);
    expect(assessGlucose(190).flag, RangeFlag.elevated);
    expect(assessGlucose(220).flag, RangeFlag.high);
    expect(assessGlucose(62).flag, RangeFlag.low);
    expect(assessGlucose(50).flag, RangeFlag.crisis);
    expect(assessSeverity(5).flag, RangeFlag.high);
  });

  test('metric display keeps blood pressure as 120/80', () {
    final metric = HealthMetric(
      memberId: 1,
      metricTypeId: 1,
      metricName: 'Blood pressure',
      unit: 'mmHg',
      value: 120,
      valueSecondary: 80,
      recordedAt: '2026-12-30T10:00:00.000Z',
    );
    expect(metric.displayValue, '120/80 mmHg');
  });
}
