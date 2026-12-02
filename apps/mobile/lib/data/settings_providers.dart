import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory theme mode, persisted to SharedPreferences on change.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

Future<void> saveThemeMode(ThemeMode mode) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('theme_mode', mode.name);
}

/// Whether the Bangla usage guide was completed at least once.
Future<bool> isGuideSeen() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('guide_seen_v1') ?? false;
}

Future<void> markGuideSeen() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('guide_seen_v1', true);
}