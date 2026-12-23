import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final backgroundImageProvider =
    StateNotifierProvider<BackgroundImageNotifier, String?>(
  (ref) => BackgroundImageNotifier(),
);

class BackgroundImageNotifier extends StateNotifier<String?> {
  BackgroundImageNotifier() : super(null) {
    unawaited(_restore());
  }

  static const _preferenceKey = 'jad_background_image_path';

  Future<void> _restore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final path = preferences.getString(_preferenceKey);
      if (mounted && path != null && await File(path).exists()) {
        state = path;
      }
    } catch (_) {
      // The app can continue with its default theme background.
    }
  }

  Future<void> setPath(String path) async {
    state = path;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_preferenceKey, path);
  }

  Future<void> clear() async {
    state = null;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_preferenceKey);
  }
}
