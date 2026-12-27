import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_list_app/features/todo/domain/due_group.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

import 'helpers/open_list.dart';

void main() {
  ToDoItem task(String title, [DateTime? due]) =>
      ToDoItem(id: title, title: title, due: due);

  test('a day belongs to one group', () {
    DueGroup of(DateTime? due) => DueGroup.of(due, today: today);
    expect(of(null), DueGroup.anytime);
    expect(of(inDays(-400)), DueGroup.overdue);
    expect(of(inDays(-1)), DueGroup.overdue);
    expect(of(today), DueGroup.today);
    expect(of(inDays(1)), DueGroup.tomorrow);
    expect(of(inDays(2)), DueGroup.later);
  });

  test('tomorrow is right at the end of a month and a year', () {
    expect(nextDay(DateTime.utc(2026, 12, 31)), DateTime.utc(2027));
    expect(nextDay(DateTime.utc(2028, 2, 28)), DateTime.utc(2028, 2, 29));
  });

  test('a day does not depend on the time zone of the device', () {
    expect(dayOf(DateTime(2026, 12, 27, 23, 59)), today);
    expect(dayOf(DateTime(2026, 12, 27)), today);
    expect(today.isUtc, isTrue);
  });

  test('the earliest day first, then the order of adding', () {
    final groups = groupByDue([
      task('later b', inDays(9)),
      task('plain a'),
      task('later a', inDays(4)),
      task('late b', inDays(-1)),
      task('later c', inDays(9)),
      task('plain b'),
      task('late a', inDays(-3)),
    ], today: today);

    expect(groups.keys, [DueGroup.overdue, DueGroup.later, DueGroup.anytime]);
    expect(
      [
        for (final items in groups.values)
          for (final item in items) item.title,
      ],
      [
        'late a',
        'late b',
        'later a',
        'later b',
        'later c',
        'plain a',
        'plain b',
      ],
    );
  });
}
