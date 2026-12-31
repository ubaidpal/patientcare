import 'package:material_ui/material_ui.dart';

import '../core/dates.dart';

class DateGroupedList extends StatelessWidget {
  const DateGroupedList({
    super.key,
    required this.rows,
    required this.dateOf,
    required this.itemBuilder,
    this.empty,
  });

  final List<Map<String, Object?>> rows;
  final String Function(Map<String, Object?> row) dateOf;
  final Widget Function(Map<String, Object?> row) itemBuilder;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return empty ?? const SizedBox.shrink();
    final groups = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      final key = calendarDayKey(dateOf(row));
      groups.putIfAbsent(key, () => []).add(row);
    }
    final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final key in keys) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              key == 'undated' ? key : formatStoredDate(key),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (final row in groups[key]!) itemBuilder(row),
        ],
      ],
    );
  }
}
