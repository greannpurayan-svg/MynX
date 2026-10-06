import 'package:flutter/material.dart';
import 'constants.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final colorScheme = const ColorScheme.dark(
      brightness: Brightness.dark,
      primary: kMidnightAccent,
      onPrimary: kColorTextPrimary,
      secondary: kMidnightIcy,
      onSecondary: kColorBackground,
      surface: kColorSurface,
      onSurface: kColorTextPrimary,
      surfaceContainerHighest: kColorSurfaceElevated,
      error: kCatMischief,
      onError: kColorTextPrimary,
      outline: kColorBorder,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: kColorBackground,
      colorScheme: colorScheme,
    );
  }
}
