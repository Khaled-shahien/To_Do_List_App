# To-Do List App

To-Do List App is a compact Flutter task manager for creating, completing, and
deleting daily tasks. It demonstrates a small repository boundary, immutable
task entities, responsive UI, and widget-level interaction testing.

## Screenshots

Captured from the running app on Android.

| Empty list | New task | Completed task |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01-empty-list.png" width="200" alt="Empty to-do list"> | <img src="docs/screenshots/02-new-task.png" width="200" alt="Creating a task"> | <img src="docs/screenshots/03-completed-task.png" width="200" alt="Completed task"> |

## Features

- Create, complete, and delete task interactions
- Empty and populated list states
- A domain entity and repository contract
- In-memory repository implementation

## Tech stack

- Flutter 3.50 with the `material_ui` package
- `flutter_test` for widget tests
- GitHub Actions for formatting, analysis, and tests

## Architecture

```text
lib/
├── core/
├── features/todo/
│   ├── data/repositories/
│   ├── domain/entities/
│   ├── domain/repositories/
│   └── presentation/screens/
└── main.dart
```

The screen talks to a repository contract in the domain layer; the data layer
provides the in-memory implementation.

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

A widget test covers the main task flow. GitHub Actions repeats formatting,
analysis, and tests on pull requests to `main`.

## Project status

Tasks are stored in memory and are not restored after the app restarts. The
project intentionally has no account system, cloud sync, notifications, or
store release.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
