import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';
import 'package:to_do_list_app/main.dart';

/// A Sunday.
final today = DateTime.utc(2026, 12, 27);
DateTime inDays(int days) => DateTime.utc(2026, 12, 27 + days);

/// The time on the phone at [hour] o'clock, [days] days from today.
DateTime timeIn(int days, {int hour = 0}) =>
    DateTime(2026, 12, 27 + days, hour);

class FakeRepository implements TodoRepository {
  FakeRepository([this.items = const []]);

  List<ToDoItem> items;
  bool failLoad = false;
  bool failSave = false;

  /// How long each save takes, the first one first.
  List<Duration> delays = [];

  @override
  Future<List<ToDoItem>> load() async =>
      failLoad ? throw StateError('unreadable') : items;

  @override
  Future<void> save(List<ToDoItem> items) async {
    if (delays.isNotEmpty) await Future<void>.delayed(delays.removeAt(0));
    if (failSave) throw StateError('disk full');
    this.items = items;
  }
}

/// Opens the app, and does what a person does in it.
class App {
  App._(this.tester, this.repository);

  final WidgetTester tester;
  final FakeRepository repository;

  /// The time on the phone. It moves only when a test moves it.
  DateTime now = timeIn(0, hour: 9);

  List<String> get saved => [for (final item in repository.items) item.title];

  static Future<App> open(
    WidgetTester tester, {
    List<ToDoItem> items = const [],
    FakeRepository? repository,
    Size size = const Size(390, 844),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool screenReader = false,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..platformBrightnessTestValue = brightness
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        accessibleNavigation: screenReader,
      );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final app = App._(tester, repository ?? FakeRepository(items));
    await tester.pumpWidget(
      ToDoApp(repository: app.repository, now: () => app.now),
    );
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> tap(Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> type(String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Ticks or unticks a task and waits until it has moved.
  Future<void> tick(String title) async {
    await tester.tap(circle(title));
    await tester.pump(AppConstants.settleTime);
    await tester.pumpAndSettle();
  }

  Finder circle(String title) => find.byWidgetPredicate(
    (widget) => widget is Checkbox && widget.semanticLabel == title,
  );

  /// What is above what on the page, from headings and titles.
  void expectInOrder(List<String> texts) {
    final tops = [
      for (final text in texts) tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort(), reason: '$texts');
  }
}
