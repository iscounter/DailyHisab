import 'package:flutter/material.dart';

/// Brand blue — matches the launcher icon.
const _brandSeed = Color(0xFF1E88E5);

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: _brandSeed, brightness: Brightness.light);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamilyFallback: const ['Noto Sans Bengali'],
  );
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: _brandSeed, brightness: Brightness.dark);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamilyFallback: const ['Noto Sans Bengali'],
  );
}
