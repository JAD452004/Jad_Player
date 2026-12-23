import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(),
);

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.dark) {
    unawaited(_restore());
  }

  static const _preferenceKey = 'jad_theme_light_mode';
  bool _selectionMade = false;

  Future<void> _restore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (mounted && !_selectionMade) {
        state = preferences.getBool(_preferenceKey) == true
            ? ThemeMode.light
            : ThemeMode.dark;
      }
    } catch (_) {
      // Keep the default dark mode when preferences are unavailable.
    }
  }

  void setMode(ThemeMode mode) {
    _selectionMade = true;
    state = mode;
    unawaited(_persist(mode));
  }

  Future<void> _persist(ThemeMode mode) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_preferenceKey, mode == ThemeMode.light);
    } catch (_) {
      // The selected mode remains active for this session.
    }
  }
}
