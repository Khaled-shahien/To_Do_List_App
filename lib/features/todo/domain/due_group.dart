import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

/// The parts of the list, in the order they are shown.
enum DueGroup {
  overdue('Overdue'),
  today('Today'),
  tomorrow('Tomorrow'),
  later('Later'),
  anytime('No date');

  const DueGroup(this.title);

  final String title;

  static DueGroup of(DateTime? due, {required DateTime today}) {
    if (due == null) return anytime;
    if (due.isBefore(today)) return overdue;
    if (due == today) return DueGroup.today;
    return due == nextDay(today) ? tomorrow : later;
  }
}

/// The day that [time] is in on this device.
///
/// A day is always midnight UTC, so that it stays the same day when the device
/// moves to another time zone.
DateTime dayOf(DateTime time) => DateTime.utc(time.year, time.month, time.day);

DateTime nextDay(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day + 1);

/// The tasks of each group that has any. The earliest day comes first, and
/// tasks of the same day keep the order they were added in.
Map<DueGroup, List<ToDoItem>> groupByDue(
  Iterable<ToDoItem> items, {
  required DateTime today,
}) {
  final groups = {for (final group in DueGroup.values) group: <ToDoItem>[]};
  for (final item in items) {
    final group = groups[DueGroup.of(item.due, today: today)]!;
    var place = group.length;
    while (place > 0 && _isBefore(item.due, group[place - 1].due)) {
      place--;
    }
    group.insert(place, item);
  }
  return groups..removeWhere((_, items) => items.isEmpty);
}

bool _isBefore(DateTime? a, DateTime? b) =>
    a != null && b != null && a.isBefore(b);
