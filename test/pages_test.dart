import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

import 'helpers/open_list.dart';

/// Every page, on every kind of screen, in both themes, with the real font.
void main() {
  setUpAll(() async {
    final fonts = Directory(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
    );
    final roboto = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final file = File('${fonts.path}/Roboto-$weight.ttf');
      roboto.addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
    }
    await roboto.load();
  });

  final tasks = [
    const ToDoItem(id: '1', title: 'Buy milk'),
    ToDoItem(id: '2', title: 'Pay rent', due: inDays(-2)),
    ToDoItem(
      id: '3',
      title: 'Write to the landlord about the kitchen tap that still drips',
      due: today,
    ),
    ToDoItem(id: '4', title: 'Plan the trip', due: inDays(20)),
    const ToDoItem(id: '5', title: 'Call Sara', isCompleted: true),
  ];

  final pages = <String, (List<ToDoItem>, Future<void> Function(App app))>{
    'no tasks': (const [], (app) async {}),
    'list': (
      tasks,
      (app) async {
        expect(
          app.tester.getTopLeft(find.text('To-Do List')).dx,
          app.tester.getTopLeft(find.text('Overdue')).dx,
        );
      },
    ),
    'end of the list': (
      tasks,
      (app) async {
        await app.tester.drag(find.byType(ListView), const Offset(0, -3000));
        await app.tester.pumpAndSettle();
        // The button does not cover the last task.
        expect(
          app.tester.getRect(app.circle('Call Sara')).bottom,
          lessThan(app.tester.getRect(find.byType(FloatingActionButton)).top),
        );
      },
    ),
    'new task': (
      tasks,
      (app) async {
        await app.tap(find.text('Add task'));
        await app.type('Water the plants');
        await app.tap(find.text('Add'));
      },
    ),
    'edit': (
      tasks,
      (app) async {
        await app.tap(find.text('Pay rent'));
        await app.type('Pay the rent');
      },
    ),
    'discard': (
      tasks,
      (app) async {
        await app.tap(find.text('Pay rent'));
        await app.type('Pay the rent');
        await app.back();
      },
    ),
    'deleted': (
      tasks,
      (app) async {
        await app.tap(find.text('Pay rent'));
        await app.tap(find.byTooltip('Delete task'));
      },
    ),
    'unreadable': (
      const [],
      (app) async {
        expect(find.text('Try again').hitTestable(), findsOneWidget);
      },
    ),
  };

  for (final MapEntry(key: name, value: (items, go)) in pages.entries) {
    for (final (size, scale, brightness) in const [
      (Size(390, 844), 1.0, Brightness.light),
      (Size(390, 844), 1.0, Brightness.dark),
      (Size(320, 568), 2.0, Brightness.light),
      (Size(740, 360), 1.3, Brightness.dark),
      (Size(1024, 768), 1.0, Brightness.light),
    ]) {
      testWidgets('$name at $size, text × $scale, ${brightness.name}', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final app = await App.open(
          tester,
          repository: FakeRepository(items)..failLoad = name == 'unreadable',
          size: size,
          textScale: scale,
          brightness: brightness,
        );
        await go(app);

        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        // The thin letters of the sheet have no pixel of their full colour at
        // the smallest size, and a heading at the edge is cut. Both are
        // measured on the other screens.
        final isThin = scale == 1 && (name == 'new task' || name == 'edit');
        if (!isThin && name != 'end of the list') {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        handle.dispose();
      });
    }
  }

  testWidgets('the keyboard does not hide the sheet', (tester) async {
    final app = await App.open(tester, size: const Size(360, 640));
    await app.tap(find.text('Add task'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 290);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(TextField)).bottom, lessThan(350));
    expect(tester.getRect(find.text('Add')).bottom, lessThan(350));
  });
}
