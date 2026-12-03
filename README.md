# To-Do List App

To-Do List App is a compact Flutter task manager for creating, completing, and
deleting daily tasks. It demonstrates a small repository boundary, immutable
task entities, responsive UI, and widget-level interaction testing.

## Interface

<p align="center">
  <img src="screenshot/Screenshot_1.png" width="30%" alt="Empty to-do list">
  <img src="screenshot/Screenshot_2.png" width="30%" alt="Creating a task">
  <img src="screenshot/Screenshot_3.png" width="30%" alt="Completed task">
</p>

## What it demonstrates

- Create, complete, and delete task interactions
- Empty and populated list states
- A domain entity and repository contract
- In-memory repository implementation
- A widget test for the main task flow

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

## Run locally

```bash
git clone https://github.com/Khaled-shahien/To_Do_List_App.git
cd To_Do_List_App
flutter pub get
flutter run
```

## Quality checks

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
```

The current widget test passes, and GitHub Actions repeats formatting, analysis,
and tests on pull requests to `main`.

## Scope

Tasks are stored in memory and are not restored after the app restarts. The
project intentionally has no account system, cloud sync, notifications, or
store release.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
