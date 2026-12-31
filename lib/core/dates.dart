import 'package:intl/intl.dart';

final _dateOnly = DateFormat('yyyy-MM-dd');
final _displayDate = DateFormat.yMMMd();
final _displayDateTime = DateFormat.yMMMd().add_jm();
final _displayTime = DateFormat.jm();
final _exportDateTime = DateFormat('yyyy-MM-dd hh:mm:ss a');

String dateOnlyIso(DateTime value) => _dateOnly.format(value);

String dateTimeIso(DateTime value) => value.toUtc().toIso8601String();

DateTime? parseStoredDate(String? raw) {
  if (raw == null) return null;
  final text = raw.trim();
  if (text.isEmpty) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  if (text.length == 10) {
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
  return parsed.toLocal();
}

String formatStoredDate(String? raw, {bool withTime = false}) {
  final value = parseStoredDate(raw);
  if (value == null) return raw?.trim() ?? '';
  if (!withTime || (raw != null && raw.trim().length == 10)) {
    return _displayDate.format(value);
  }
  return _displayDateTime.format(value);
}

String formatExportDateTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final value = parseStoredDate(raw);
  if (value == null) return raw.trim();
  if (raw.trim().length == 10) {
    return '${_dateOnly.format(value)} 12:00:00 AM';
  }
  return _exportDateTime.format(value);
}

String formatExportNow([DateTime? value]) => _exportDateTime.format(value ?? DateTime.now());

String calendarDayKey(String? raw) {
  final value = parseStoredDate(raw);
  if (value == null) return raw?.trim().isNotEmpty == true ? raw!.trim() : 'undated';
  return _dateOnly.format(value);
}

String formatStoredTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final parts = raw.split(':');
  final hour = int.tryParse(parts.first);
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  if (hour == null) return raw;
  return _displayTime.format(DateTime(2020, 1, 1, hour, minute));
}

String timeOfDayIso(int hour, int minute) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(hour)}:${two(minute)}';
}

bool sameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
