import 'package:flutter/material.dart';

import 'arene_colors.dart';
import 'arene_text.dart';
import 'tokens.dart';

ThemeData areneTheme() {
  final scheme = const ColorScheme.dark(
    primary: AreneColors.action,
    onPrimary: AreneColors.ivory,
    secondary: AreneColors.campB,
    onSecondary: AreneColors.ivory,
    surface: AreneColors.surface,
    onSurface: AreneColors.ivory,
    error: AreneColors.error,
    onError: AreneColors.abyss,
    outline: AreneColors.line,
  );

  return ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    fontFamily: AreneText.family,
    colorScheme: scheme,
    scaffoldBackgroundColor: AreneColors.night,
    textTheme: AreneText.theme,
    dividerColor: AreneColors.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AreneColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AreneTokens.space16,
        vertical: AreneTokens.space16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        borderSide: const BorderSide(color: AreneColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        borderSide: const BorderSide(color: AreneColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        borderSide: const BorderSide(color: AreneColors.action),
      ),
    ),
  );
}
