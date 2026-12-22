import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'audio/audio_handler.dart';
import 'audio/player_controller.dart';
import 'data/library_repository.dart';
import 'ui/home.dart';
import 'ui/player/now_playing.dart';
import 'widget/music_widget_bridge.dart';

export 'ui/player/mini_player.dart';

late final MusicHandler handler;
late final PlayerController player;
final library = LibraryRepository();
final navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  handler = await AudioService.init(
    builder: MusicHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.yahyahassan.samsung_music_clone.playback',
      androidNotificationChannelName: 'Playback',
      androidNotificationOngoing: true,
    ),
  );
  player = PlayerController(handler, library);
  MusicWidgetBridge.attach(handler, () {
    navigator.currentState?.popUntil((r) => r.isFirst);
    navigator.currentState?.push(playerRoute());
  });
  runApp(MaterialApp(
    navigatorKey: navigator,
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: const Home(),
  ));
}

ThemeData theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C5CE7), brightness: b),
      scaffoldBackgroundColor: b == Brightness.dark ? Colors.black : const Color(0xFFF6F6F8),
    );
