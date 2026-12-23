import 'dart:io' show Platform;

import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  PermissionHelper._();

  /// Demande la permission audio adaptée à la version d'Android.
  static Future<bool> requestAudioPermission() async {
    if (!Platform.isAndroid) return true;

    // Android 13+ (API 33+) : READ_MEDIA_AUDIO
    // Android ≤12 : READ_EXTERNAL_STORAGE
    final statuses = await [Permission.audio, Permission.storage].request();

    final audioGranted = statuses[Permission.audio]?.isGranted ?? false;
    final storageGranted = statuses[Permission.storage]?.isGranted ?? false;

    return audioGranted || storageGranted;
  }

  /// Vérifie si la permission est déjà accordée (sans demander).
  static Future<bool> hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final audio = await Permission.audio.status;
    final storage = await Permission.storage.status;
    return audio.isGranted || storage.isGranted;
  }
}
