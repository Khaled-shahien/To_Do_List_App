import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_list_app/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

void main() {
  const repository = TodoRepositoryImpl();
  void stored(String list) =>
      SharedPreferences.setMockInitialValues({'todo_list': list});

  /// The app is closed: only what is on the device is left.
  void restart() => SharedPreferences.resetStatic();
  Future<Object?> written() async {
    restart();
    final preferences = await SharedPreferences.getInstance();
    return jsonDecode(preferences.getString('todo_list')!);
  }

  const milk = ToDoItem(id: '1', title: 'Buy milk');
  const call = ToDoItem(id: '2', title: 'Call Sara', isCompleted: true);
  final rent = ToDoItem(
    id: '3',
    title: 'Pay rent',
    due: DateTime.utc(2027, 1, 3),
  );

  test('tasks survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await repository.load(), isEmpty);

    await repository.save([milk, call, rent]);
    restart();
    expect(await const TodoRepositoryImpl().load(), [milk, call, rent]);
  });

  test('opens the list that version 1.0 wrote', () async {
    stored(
      '[{"id":"1","title":"Buy milk","done":false},'
      '{"id":"2","title":"Call Sara","done":true}]',
    );
    expect(await repository.load(), [milk, call]);
  });

  test('writes what version 1.0 reads, and a day without a time', () async {
    SharedPreferences.setMockInitialValues({});
    await repository.save([milk, rent]);
    expect(await written(), [
      {'id': '1', 'title': 'Buy milk', 'done': false},
      {'id': '3', 'title': 'Pay rent', 'done': false, 'due': '2027-01-03'},
    ]);
  });

  test('an entry that cannot be read is neither shown nor lost', () async {
    stored('[{"id":"1","title":"Buy milk","done":false},{"id":7},"note"]');
    expect(await repository.load(), [milk]);

    await repository.save([milk, call]);
    expect(await written(), [
      {'id': '1', 'title': 'Buy milk', 'done': false},
      {'id': '2', 'title': 'Call Sara', 'done': true},
      {'id': 7},
      'note',
    ]);
  });

  test('a day that cannot be read leaves the task', () async {
    stored('[{"id":"1","title":"Buy milk","due":"soon"}]');
    expect(await repository.load(), [milk]);
  });

  test('something else in the place of the list is not overwritten', () async {
    stored('{"not":"a list"}');
    await expectLater(repository.load(), throwsFormatException);
    await expectLater(repository.save([milk]), throwsFormatException);
    expect(await written(), {'not': 'a list'});
  });
}
