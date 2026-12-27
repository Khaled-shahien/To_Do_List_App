class AppConstants {
  const AppConstants._();

  static const String appName = 'To-Do List';

  /// Storage key of the saved task list.
  static const String todoListKey = 'todo_list';

  static const int maxTaskLength = 200;
  static const double borderRadius = 16;

  /// Content stays readable on tablets and in landscape.
  static const double maxContentWidth = 640;

  /// How long a task stays where it is after a tap, so that the next task does
  /// not move away under the finger.
  static const Duration settleTime = Duration(milliseconds: 900);
}
