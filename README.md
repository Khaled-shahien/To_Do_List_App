# To-Do List App

To-Do List App is a compact Flutter task manager for creating, completing,
editing and deleting daily tasks. Tasks are saved on the device. It demonstrates
a small repository boundary, immutable task entities, responsive UI, and
widget-level interaction testing.

## Screenshots

Captured from the running app on Android.

| Empty list | New task | Task list |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01-empty-list.png" width="200" alt="Empty to-do list"> | <img src="docs/screenshots/02-new-task.png" width="200" alt="Dialog for a new task"> | <img src="docs/screenshots/03-task-list.png" width="200" alt="Three tasks, one of them completed, with the progress bar"> |

| Delete with undo | Dark theme |
|:---:|:---:|
| <img src="docs/screenshots/04-undo.png" width="200" alt="Message with an Undo button after deleting a task"> | <img src="docs/screenshots/05-dark-theme.png" width="200" alt="Task list in the dark theme"> |

## Features

- Add, complete, edit and delete tasks; blank titles are not accepted
- Delete with the button or a swipe, and undo it from the message that follows
- Tasks are saved on the device and restored on the next start
- Progress line ("1 of 3 completed")
- Empty, loading and error states. If the saved list cannot be read, the app says
  so and does not overwrite it
- Light and dark themes that follow the device, labels for screen readers, and
  layouts that hold up in landscape and with large text

## Tech stack

- Flutter 3.50 with the `material_ui` package
- `shared_preferences` to keep the task list on the device
- `flutter_test` for unit and widget tests
- GitHub Actions for formatting, analysis, and tests

## Architecture

```text
lib/
├── core/
├── features/todo/
│   ├── data/repositories/
│   ├── domain/entities/
│   ├── domain/repositories/
│   └── presentation/
│       ├── screens/
│       └── widgets/
└── main.dart
```

The screen holds the list with `setState` and talks to `TodoRepository`, a
contract with two methods, `load` and `save`. The data layer stores the list as
one JSON value under the `todo_list` key. The repository is passed to `ToDoApp`,
so tests replace it with a fake.

```mermaid
flowchart LR
    A[ToDoListScreen] -->|load / save| B[TodoRepository]
    B --> C[TodoRepositoryImpl]
    C --> D[(shared_preferences)]
```

There is no state management package on purpose: one screen owns all the state.

## Getting started

```bash
git clone https://github.com/Khaled-shahien/To_Do_List_App.git
cd To_Do_List_App
flutter pub get
flutter run
```

## Testing

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
```

Eleven tests cover adding, completing, editing, deleting and undoing tasks, storage
errors, restoring the list, and small or landscape screens. GitHub Actions repeats formatting,
analysis, and tests on pull requests to `main`.

## Project status

The project intentionally has no account system, cloud sync, notifications, or
store release. Tasks live only on the device: uninstalling the app removes them.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
