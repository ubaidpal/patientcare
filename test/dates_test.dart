import 'package:flutter_test/flutter_test.dart';
import 'package:patientcare/core/dates.dart';

void main() {
  test('date-only values stay on the chosen calendar day', () {
    final parsed = parseStoredDate('2024-03-09');
    expect(parsed, DateTime(2024, 3, 9));
    expect(dateOnlyIso(parsed!), '2024-03-09');
  });

  test('stored date-times format for display', () {
    expect(formatStoredDate('2024-03-09', withTime: false), isNotEmpty);
    expect(formatStoredTime('08:30'), isNotEmpty);
  });
}
