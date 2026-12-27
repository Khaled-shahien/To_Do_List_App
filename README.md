# To-Do List App

[![Flutter Quality Checks](https://github.com/Khaled-shahien/To_Do_List_App/actions/workflows/flutter-quality.yml/badge.svg)](https://github.com/Khaled-shahien/To_Do_List_App/actions/workflows/flutter-quality.yml)

A small to-do list for one device, built with Flutter. Write a task down in seconds,
give it a day if it has one, and see first what is late and what is for today. No
account, no internet and no permissions.

## Screenshots

Captured from the release build on an Android emulator (1080 × 1920).

| Start | New task | List | Undo | Dark theme |
|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-start.png" width="180" alt="Empty list with a hint to write something down"> | <img src="docs/screenshots/02-new-task.png" width="180" alt="Sheet for a new task with the days to choose from"> | <img src="docs/screenshots/03-list.png" width="180" alt="Tasks in the groups Overdue, Today, Tomorrow and No date"> | <img src="docs/screenshots/04-undo.png" width="180" alt="Two deleted tasks can be brought back with Undo"> | <img src="docs/screenshots/05-dark-theme.png" width="180" alt="The list in the dark theme"> |

## Features

- **Days.** A task can have a day: today, tomorrow or any other. The list has the groups
  Overdue, Today, Tomorrow, Later and No date, and moves on at midnight by itself.
- **Several tasks in a row.** The sheet stays open after each one and keeps the day. It
  asks before it throws away something that was typed.
- **A list that stays calm.** A ticked task is saved at once, but moves to Completed only
  after a moment, so the next one does not slip away under the finger.
- **Undo.** Tasks are deleted with a swipe, from the task, or all completed ones together.
  One tap brings back everything that was deleted in a row.
- Light and dark themes, a layout for tablets and landscape, text up to twice the size,
  screen reader labels and actions, 48 dp targets and the Enter key on a keyboard

There are no reminders on purpose: they need a permission, and a list that is opened
every day does not need them.

## Your tasks

Tasks are saved on the device after every change and the app has no internet access.
Android may include them in the backup of the phone to your own Google account. If the
saved list cannot be read, the app says so and does not overwrite it.

## Tech stack

- Flutter with the `material_ui` package
- `shared_preferences` to keep the list
- `flutter_test`, and GitHub Actions for formatting, analysis, tests and an Android build

## Architecture

```text
lib/
├── core/                    theme and constants
├── features/todo/
│   ├── data/                the list as JSON in shared_preferences
│   ├── domain/              ToDoItem, the groups of days, the TodoRepository contract
│   └── presentation/        the list screen, the task sheet and the task row
└── main.dart
```

One screen owns the state with `setState` and talks to `TodoRepository`, a contract with
`load` and `save`. There is no state management package on purpose. Tests replace the
repository and the clock.

The list is one JSON value under the `todo_list` key. Version 1.1 added an optional `due`
day such as `2026-12-27`, so versions 1.0 and 1.1 can read each other's list. An entry that
cannot be read is kept as it is, and a task whose day cannot be read has no date.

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

88 tests cover adding, days, completing, editing, deleting and undo, storage errors and the
list of version 1.0, and every page on five screens from a small phone with double text to
a tablet, light and dark, with labels, target sizes and, where letters are large enough to
measure, contrast.

## Project status

Developed and tried on Android. The other platform folders come from the Flutter template
and are not tested. There is no published APK, no account and no sync between devices.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
