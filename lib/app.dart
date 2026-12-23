import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'providers/background_image_provider.dart';
import 'providers/theme_mode_provider.dart';
import 'screens/splash/splash_screen.dart';

const _themeTransitionDuration = Duration(milliseconds: 1500);
const _themeTransitionCurve = Curves.easeInOutCubic;

class JadPlayerApp extends ConsumerWidget {
  const JadPlayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final backgroundPath = ref.watch(backgroundImageProvider);
    final hasBackgroundImage =
        backgroundPath != null && File(backgroundPath).existsSync();
    final lightTheme = _themeWithWallpaper(AppTheme.light, hasBackgroundImage);
    final darkTheme = _themeWithWallpaper(AppTheme.dark, hasBackgroundImage);

    return MaterialApp(
      title: 'JAD Player',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: _themeTransitionDuration,
      themeAnimationCurve: _themeTransitionCurve,
      home: const SplashScreen(),
      builder: (context, child) {
        if (!hasBackgroundImage) return child ?? const SizedBox.shrink();

        final scrimColor = themeMode == ThemeMode.light
            ? Colors.white.withValues(alpha: 0.38)
            : Colors.black.withValues(alpha: 0.40);
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(backgroundPath),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            AnimatedContainer(
              duration: _themeTransitionDuration,
              curve: _themeTransitionCurve,
              color: scrimColor,
            ),
            child ?? const SizedBox.shrink(),
          ],
        );
      },
    );
  }
}

ThemeData _themeWithWallpaper(ThemeData theme, bool hasBackgroundImage) {
  if (!hasBackgroundImage) return theme;
  return theme.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: theme.appBarTheme.copyWith(
      backgroundColor: Colors.transparent,
      systemOverlayStyle: theme.appBarTheme.systemOverlayStyle?.copyWith(
        systemNavigationBarColor: Colors.transparent,
      ),
    ),
  );
}
