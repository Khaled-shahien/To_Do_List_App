import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';
import 'package:to_do_list_app/main.dart';

class _FakeRepository implements TodoRepository {
  _FakeRepository([this.items = const []]);

  List<ToDoItem> items;
  bool failLoad = false;
  bool failSave = false;

  @override
  Future<List<ToDoItem>> load() async {
    if (failLoad) throw StateError('unreadable');
    return items;
  }

  @override
  Future<void> save(List<ToDoItem> items) async {
    if (failSave) throw StateError('disk full');
    this.items = items;
  }
}

const _milk = ToDoItem(id: '1', title: 'Buy milk');
const _call = ToDoItem(id: '2', title: 'Call Sara', isCompleted: true);

void main() {
  Future<void> open(WidgetTester tester, TodoRepository repository) async {
    await tester.pumpWidget(ToDoApp(repository: repository));
    await tester.pumpAndSettle();
  }

  testWidgets('To Do List App smoke test', (WidgetTester tester) async {
    await open(tester, _FakeRepository());

    expect(find.text('To-Do List'), findsOneWidget);
    expect(find.text('No tasks yet!'), findsOneWidget);
  });

  testWidgets('adds a task and saves it', (tester) async {
    final repository = _FakeRepository();
    await open(tester, repository);

    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Buy milk ');
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Buy milk'), findsOneWidget);
    expect(find.text('0 of 1 completed'), findsOneWidget);
    expect(repository.items.single.title, 'Buy milk');
  });

  testWidgets('does not add a blank task', (tester) async {
    final repository = _FakeRepository();
    await open(tester, repository);

    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(repository.items, isEmpty);
  });

  testWidgets('completes and edits a task', (tester) async {
    final repository = _FakeRepository([_milk, _call]);
    await open(tester, repository);
    expect(find.text('1 of 2 completed'), findsOneWidget);

    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2 completed'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit task').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Buy bread');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Buy bread'), findsOneWidget);
    expect(repository.items.first.title, 'Buy bread');
    expect(repository.items.first.isCompleted, isTrue);
  });

  testWidgets('a deleted task can be brought back in its place', (
    tester,
  ) async {
    final repository = _FakeRepository([_milk, _call]);
    await open(tester, repository);

    await tester.tap(find.byTooltip('Delete task').first);
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsNothing);
    expect(repository.items, [_call]);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(repository.items, [_milk, _call]);
  });

  testWidgets('a swipe deletes and the message closes by itself', (
    tester,
  ) async {
    final repository = _FakeRepository([_milk]);
    await open(tester, repository);

    await tester.drag(find.text('Buy milk'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(repository.items, isEmpty);
    expect(find.text('Task deleted'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Task deleted'), findsNothing);
  });

  testWidgets('unreadable storage is reported and never overwritten', (
    tester,
  ) async {
    final repository = _FakeRepository([_milk])..failLoad = true;
    await open(tester, repository);

    expect(find.text('Your tasks could not be opened'), findsOneWidget);
    expect(find.text('Add Task'), findsNothing);

    repository.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsOneWidget);
  });

  testWidgets('a failed save is reported', (tester) async {
    await open(tester, _FakeRepository([_milk])..failSave = true);

    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    expect(find.text('Your last change could not be saved.'), findsOneWidget);
  });

  testWidgets('fits a small landscape screen with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 320);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await open(tester, _FakeRepository());
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await open(tester, _FakeRepository([_milk, _call]));
    expect(tester.takeException(), isNull);
  });

  test('tasks survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    const repository = TodoRepositoryImpl();

    expect(await repository.load(), isEmpty);
    await repository.save([_milk, _call]);
    expect(await const TodoRepositoryImpl().load(), [_milk, _call]);
  });

  test('one broken entry does not hide the others', () async {
    SharedPreferences.setMockInitialValues({
      AppConstants.todoListKey:
          '[{"id":"1","title":"Buy milk","done":false},{"id":7}]',
    });
    expect(await const TodoRepositoryImpl().load(), [_milk]);
  });
}
