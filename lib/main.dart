import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'app.dart';

typedef MyApp = JadPlayerApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.jad.player.channel.audio',
    androidNotificationChannelName: 'JAD Player',
    androidNotificationOngoing: true,
    androidStopForegroundOnPause: true,
  );
  runApp(const ProviderScope(child: JadPlayerApp()));
}
