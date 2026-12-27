import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_sheet.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_tile.dart';

import 'helpers/open_list.dart';

const _milk = ToDoItem(id: '1', title: 'Buy milk');
const _call = ToDoItem(id: '2', title: 'Call Sara', isCompleted: true);
const _read = ToDoItem(id: '3', title: 'Read a book');
final _rent = ToDoItem(id: '4', title: 'Pay rent', due: inDays(-2));
final _shop = ToDoItem(id: '5', title: 'Go shopping', due: today);
final _gym = ToDoItem(id: '6', title: 'Gym', due: inDays(1));
final _trip = ToDoItem(id: '7', title: 'Plan the trip', due: inDays(20));

void main() {
  FilledButton button(WidgetTester tester, String text) =>
      tester.widget(find.widgetWithText(FilledButton, text));

  group('adding', () {
    testWidgets('the first task', (tester) async {
      final app = await App.open(tester);
      expect(find.text('Nothing to do yet'), findsOneWidget);

      await app.tap(find.text('Add task'));
      await app.type('  Buy milk ');
      await app.tap(find.text('Add'));
      await app.back();

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('0 of 1 completed'), findsOneWidget);
      expect(app.repository.items.single.title, 'Buy milk');
      expect(app.repository.items.single.due, isNull);
      // Without any dates there is nothing to tell apart.
      expect(find.text('No date'), findsNothing);
    });

    testWidgets('several tasks in a row, for the same day', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.tap(find.text('Tomorrow'));
      for (final title in ['Water the plants', 'Call Sara']) {
        app.now = app.now.add(const Duration(seconds: 3));
        await app.type(title);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.text('Added “$title”'), findsOneWidget);
        expect(find.byType(TaskSheet), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        expect(tester.testTextInput.isVisible, isTrue);
      }
      expect(app.saved, ['Water the plants', 'Call Sara']);
      expect(
        [for (final item in app.repository.items) item.due],
        [inDays(1), inDays(1)],
      );
      expect({for (final item in app.repository.items) item.id}, hasLength(2));
    });

    testWidgets('not without a title', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.type('   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byType(TaskSheet), findsOneWidget);
      expect(button(tester, 'Add').onPressed, isNull);
      expect(app.repository.items, isEmpty);
    });

    testWidgets('with a keyboard', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.type('Buy milk');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(app.saved, ['Buy milk']);
    });

    testWidgets('text with line breaks becomes one line', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.type('Milk\nEggs \n Bread');
      await app.tap(find.text('Add'));
      expect(app.saved, ['Milk Eggs Bread']);
    });

    testWidgets('says when a title is getting too long', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.type('a' * 100);
      expect(find.textContaining('characters'), findsNothing);
      await app.type('a' * 250);
      expect(find.text('200 of 200 characters'), findsOneWidget);
    });

    testWidgets('a double tap on Save does not open a new task', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_milk]);
      await app.tap(find.text('Buy milk'));
      final save = tester.getCenter(find.text('Save'));
      // In the test the button of the page is a little higher.
      final add = tester.getCenter(find.text('Add task'));
      await tester.tapAt(save);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(add);
      await tester.pumpAndSettle();
      expect(find.byType(TaskSheet), findsNothing);
      // Once the sheet is gone, the button works again.
      await tester.tapAt(add);
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
    });

    testWidgets('asks before it throws away what was typed', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.type('Buy milk');

      await app.back();
      expect(find.text('Discard this task?'), findsOneWidget);
      await app.tap(find.text('Keep editing'));
      expect(find.text('Buy milk'), findsOneWidget);

      // The same for a tap next to the sheet.
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();
      await app.tap(find.text('Discard'));
      expect(find.byType(TaskSheet), findsNothing);
      expect(app.repository.items, isEmpty);
    });

    testWidgets('closes without asking when nothing was typed', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      await app.back();
      expect(find.byType(TaskSheet), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('days', () {
    testWidgets('tasks are grouped by when they are due', (tester) async {
      final app = await App.open(
        tester,
        items: [_milk, _trip, _gym, _call, _rent, _shop],
      );
      app.expectInOrder([
        'Sunday, December 27, 2026',
        'Overdue',
        'Pay rent',
        'Fri, Dec 25',
        'Today',
        'Go shopping',
        'Tomorrow',
        'Gym',
        'Later',
        'Plan the trip',
        'Jan 16, 2027',
        'No date',
        'Buy milk',
        'Completed (1)',
        'Call Sara',
      ]);
    });

    testWidgets('a day is picked in the calendar', (tester) async {
      final app = await App.open(tester, items: [_milk]);
      await app.tap(find.text('Buy milk'));
      await app.tap(find.text('Pick a day'));
      await app.tap(find.text('30'));
      await app.tap(find.text('OK'));
      expect(find.widgetWithText(ChoiceChip, 'Wed, Dec 30'), findsOneWidget);
      await app.tap(find.text('Save'));

      expect(app.repository.items.single.due, inDays(3));
      app.expectInOrder(['Later', 'Buy milk', 'Wed, Dec 30']);
    });

    testWidgets('an overdue day opens in the calendar', (tester) async {
      final app = await App.open(tester, items: [_rent]);
      await app.tap(find.text('Pay rent'));
      await app.tap(find.widgetWithText(ChoiceChip, 'Fri, Dec 25'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await app.tap(find.text('Cancel'));
      await app.tap(find.widgetWithText(ChoiceChip, 'No date'));
      await app.tap(find.text('Save'));
      expect(app.repository.items.single.due, isNull);
    });

    testWidgets('the list moves on at midnight', (tester) async {
      final app = await App.open(tester, items: [_shop, _gym]);
      app.expectInOrder(['Today', 'Go shopping', 'Tomorrow', 'Gym']);

      app.now = timeIn(1).add(const Duration(seconds: 1));
      await tester.pump(const Duration(hours: 15));
      app.expectInOrder([
        'Overdue',
        'Go shopping',
        'Yesterday',
        'Today',
        'Gym',
      ]);
      expect(find.text('Monday, December 28, 2026'), findsOneWidget);
      // And the night after that.
      app.now = timeIn(2);
      await tester.pump(const Duration(hours: 24));
      expect(find.text('Tuesday, December 29, 2026'), findsOneWidget);
    });

    testWidgets('and when the app is opened again on another day', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_shop]);
      app.now = timeIn(1, hour: 8);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Overdue'), findsOneWidget);
    });

    testWidgets('today is today in a sheet that stayed open', (tester) async {
      final app = await App.open(tester);
      await app.tap(find.text('Add task'));
      app.now = timeIn(1).add(const Duration(seconds: 1));
      await tester.pump(const Duration(hours: 15));
      await tester.pumpAndSettle();
      await app.tap(find.text('Today'));
      await app.type('Buy milk');
      await app.tap(find.text('Add'));
      expect(app.repository.items.single.due, inDays(1));
    });
  });

  group('completing', () {
    testWidgets('moves the task to the end, after a moment', (tester) async {
      final app = await App.open(tester, items: [_milk, _read]);
      await tester.tap(app.circle('Buy milk'));
      await tester.pump();
      // Saved at once, but the next task does not move under the finger.
      expect(app.repository.items.first.isCompleted, isTrue);
      app.expectInOrder(['Buy milk', 'Read a book']);
      expect(find.text('Completed (1)'), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      app.expectInOrder(['Read a book', 'Completed (1)', 'Buy milk']);
      expect(find.text('1 of 2 completed'), findsOneWidget);
    });

    testWidgets('a second tap takes it back', (tester) async {
      final app = await App.open(tester, items: [_milk, _read]);
      await tester.tap(app.circle('Buy milk'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(app.circle('Buy milk'));
      await tester.pump();
      expect(find.textContaining('Completed ('), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      app.expectInOrder(['Buy milk', 'Read a book']);
      expect(app.repository.items, [_milk, _read]);
    });

    testWidgets('all of them', (tester) async {
      final app = await App.open(tester, items: [_milk]);
      expect(find.text('All done'), findsNothing);
      await app.tick('Buy milk');
      expect(find.text('All done'), findsOneWidget);
    });

    testWidgets('completed tasks can be folded away', (tester) async {
      final app = await App.open(tester, items: [_milk, _call]);
      await app.tap(find.text('Completed (1)'));
      expect(find.text('Call Sara'), findsNothing);
      await app.tap(find.text('Completed (1)'));
      expect(find.text('Call Sara'), findsOneWidget);
    });

    testWidgets('and cleared, with undo', (tester) async {
      const old = ToDoItem(id: '9', title: 'Old', isCompleted: true);
      final app = await App.open(tester, items: [_call, _milk, old]);
      await app.tap(find.text('Clear'));
      expect(app.repository.items, [_milk]);
      expect(find.text('2 tasks deleted'), findsOneWidget);

      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_call, _milk, old]);
    });

    testWidgets('clear leaves a task that was just opened again', (
      tester,
    ) async {
      const done = ToDoItem(id: '9', title: 'Call Omar', isCompleted: true);
      final app = await App.open(tester, items: [_call, done]);
      await tester.tap(app.circle('Call Sara'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(app.saved, ['Call Sara']);
    });
  });

  group('changing', () {
    testWidgets('the title and the day', (tester) async {
      final app = await App.open(tester, items: [_milk, _call]);
      await app.tap(find.text('Call Sara'));
      expect(button(tester, 'Save').onPressed, isNotNull);
      await app.type('Call Mona');
      await app.tap(find.widgetWithText(ChoiceChip, 'Today'));
      await app.tap(find.text('Save'));

      expect(find.byType(TaskSheet), findsNothing);
      expect(app.repository.items, [
        _milk,
        ToDoItem(id: '2', title: 'Call Mona', isCompleted: true, due: today),
      ]);
    });

    testWidgets('asks before it throws a change away', (tester) async {
      final app = await App.open(tester, items: [_milk]);
      await app.tap(find.text('Buy milk'));
      await app.tap(find.text('Today'));
      await app.back();
      expect(find.text('Discard your changes?'), findsOneWidget);
      await app.tap(find.text('Discard'));
      expect(find.byType(TaskSheet), findsNothing);
      expect(app.repository.items, [_milk]);
    });
  });

  group('deleting', () {
    testWidgets('from the task, with undo', (tester) async {
      final app = await App.open(tester, items: [_milk, _read]);
      await app.tap(find.text('Buy milk'));
      await app.tap(find.byTooltip('Delete task'));
      expect(app.repository.items, [_read]);
      expect(find.text('Task deleted'), findsOneWidget);

      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_milk, _read]);
    });

    testWidgets('with a swipe, and the message closes by itself', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_milk]);
      await tester.drag(find.text('Buy milk'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(app.repository.items, isEmpty);
      expect(find.text('Task deleted'), findsOneWidget);

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.text('Task deleted'), findsNothing);
    });

    testWidgets('leaves a screen reader user all the time for undo', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_milk], screenReader: true);
      await app.tap(find.text('Buy milk'));
      await app.tap(find.byTooltip('Delete task'));
      await tester.pump(const Duration(minutes: 5));
      await tester.pumpAndSettle();
      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_milk]);
    });

    testWidgets('undo brings back all that were deleted in a row', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_milk, _read, _shop]);
      for (final title in ['Buy milk', 'Go shopping']) {
        await tester.drag(find.text(title), const Offset(600, 0));
        await tester.pumpAndSettle();
      }
      expect(app.repository.items, [_read]);
      expect(find.text('2 tasks deleted'), findsOneWidget);
      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_milk, _read, _shop]);
    });

    testWidgets('three in a hurry leave one message', (tester) async {
      final app = await App.open(tester, items: [_milk, _read, _shop]);
      for (final item in [_milk, _read, _shop]) {
        tester
            .widgetList<TaskTile>(find.byType(TaskTile))
            .firstWhere((tile) => tile.item == item)
            .onDelete();
        // Long enough for the message to be on its way in or out.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(find.text('3 tasks deleted'), findsOneWidget);
      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_milk, _read, _shop]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('undo leaves alone what was deleted before', (tester) async {
      final app = await App.open(tester, items: [_milk, _read]);
      await tester.drag(find.text('Buy milk'), const Offset(600, 0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Read a book'), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Task deleted'), findsOneWidget);
      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_read]);
    });
  });

  group('storage', () {
    testWidgets('unreadable tasks are reported and never overwritten', (
      tester,
    ) async {
      final repository = FakeRepository([_milk])..failLoad = true;
      final app = await App.open(tester, repository: repository);
      expect(find.text('Your tasks could not be opened'), findsOneWidget);
      expect(find.text('Add task'), findsNothing);

      repository.failLoad = false;
      await app.tap(find.text('Try again'));
      expect(find.text('Buy milk'), findsOneWidget);
    });

    testWidgets('a failed save is reported and can be repeated', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_milk]);
      app.repository.failSave = true;
      await app.tick('Buy milk');
      expect(find.text('Your last change could not be saved.'), findsOneWidget);
      expect(app.repository.items, [_milk]);

      app.repository.failSave = false;
      await app.tap(find.text('Try again'));
      expect(app.repository.items.single.isCompleted, isTrue);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('the error is gone once a later change is saved', (
      tester,
    ) async {
      final app = await App.open(tester, items: [_milk, _read]);
      app.repository.failSave = true;
      await app.tick('Buy milk');
      app.repository.failSave = false;
      await app.tick('Read a book');
      expect(find.byType(SnackBar), findsNothing);
      expect(app.repository.items.every((item) => item.isCompleted), isTrue);
    });

    testWidgets('the error waits behind an open sheet', (tester) async {
      final app = await App.open(tester);
      app.repository.failSave = true;
      await app.tap(find.text('Add task'));
      await app.type('Buy milk');
      await app.tap(find.text('Add'));
      await tester.pump(const Duration(minutes: 1));
      await app.back();
      expect(
        find.text('Your last change could not be saved.').hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('undo is still there after an error', (tester) async {
      final app = await App.open(tester, items: [_milk, _read]);
      app.repository.failSave = true;
      await app.tap(find.text('Buy milk'));
      await app.tap(find.byTooltip('Delete task'));
      expect(find.text('Undo'), findsNothing);

      app.repository.failSave = false;
      await app.tap(find.text('Try again'));
      expect(app.repository.items, [_read]);
      await app.tap(find.text('Undo'));
      expect(app.repository.items, [_milk, _read]);
    });

    testWidgets('a slow save never lands after a newer one', (tester) async {
      final app = await App.open(tester, items: [_milk, _read]);
      app.repository.delays = [const Duration(seconds: 3), Duration.zero];
      await tester.tap(app.circle('Buy milk'));
      await tester.pump();
      await tester.tap(app.circle('Read a book'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(
        [for (final item in app.repository.items) item.isCompleted],
        [true, true],
      );
    });
  });

  testWidgets('a screen reader hears what each task is and can delete it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = await App.open(tester, items: [_rent, _gym]);
    expect(
      tester.getSemantics(app.circle('Pay rent')),
      isSemantics(
        label: 'Pay rent',
        hasCheckedState: true,
        isChecked: false,
        hasTapAction: true,
      ),
    );
    expect(
      find.bySemanticsLabel('Edit Pay rent, due Fri, Dec 25, late'),
      findsOneWidget,
    );
    final gym = find.bySemanticsLabel('Edit Gym, due Tomorrow');
    expect(gym, findsOneWidget);
    expect(find.byType(TaskTile), findsNWidgets(2));

    tester.semantics.performAction(
      find.semantics.byLabel('Edit Gym, due Tomorrow'),
      SemanticsAction.customAction,
      args: CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: 'Delete'),
      ),
      checkForAction: false,
    );
    await tester.pumpAndSettle();
    expect(app.repository.items, [_rent]);
    handle.dispose();
  });
}
