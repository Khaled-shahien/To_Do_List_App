import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_list_app/core/theme/app_theme.dart';

void main() {
  test('the launch screen has the colour of the first page', () {
    for (final (folder, theme) in [
      ('values', AppTheme.light),
      ('values-night', AppTheme.dark),
    ]) {
      final surface = theme.colorScheme.surface.toARGB32();
      final colour = '#${surface.toRadixString(16).substring(2).toUpperCase()}';
      expect(
        File('android/app/src/main/res/$folder/colors.xml').readAsStringSync(),
        contains('<color name="launch_background">$colour</color>'),
      );
      expect(
        File('android/app/src/main/res/$folder/styles.xml').readAsStringSync(),
        contains('windowBackground">@color/launch_background<'),
      );
    }
  });
}
