import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  static const _indigo = Color(0xFF4F46E5);

  static final ThemeData light = _theme(
    ColorScheme.fromSeed(seedColor: _indigo).copyWith(
      primary: _indigo,
      surface: const Color(0xFFF5F5FC),
      surfaceContainerLowest: Colors.white,
    ),
  );

  static final ThemeData dark = _theme(
    ColorScheme.fromSeed(
      seedColor: _indigo,
      brightness: Brightness.dark,
    ).copyWith(
      surface: const Color(0xFF12121B),
      surfaceContainerLowest: const Color(0xFF1E1E2A),
    ),
  );

  static ThemeData _theme(ColorScheme colors) => ThemeData(
    colorScheme: colors,
    appBarTheme: const AppBarThemeData(centerTitle: false),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
    ),
    checkboxTheme: const CheckboxThemeData(shape: CircleBorder()),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
