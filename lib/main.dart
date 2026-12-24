import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'audio/audio_handler.dart';
import 'audio/player_controller.dart';
import 'data/app_settings.dart';
import 'data/library_repository.dart';
import 'ui/home.dart';
import 'ui/player/now_playing.dart';
import 'ui/player/palette.dart';
import 'widget/music_widget_bridge.dart';

export 'ui/player/mini_player.dart';

late final MusicHandler handler;
late final PlayerController player;
final library = LibraryRepository();
final settings = AppSettings();
final navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await settings.load();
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
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  Color? artwork;
  String? album;

  @override
  void initState() {
    super.initState();
    settings.addListener(refresh);
    player.addListener(follow);
  }

  void refresh() {
    setState(() {});
    follow();
  }

  Future<void> follow() async {
    final item = player.current;
    final id = item?.artUri?.pathSegments.last;
    if (!settings.followArtwork || item == null || id == null || id == album) return;
    album = id;
    final found = await paletteFor(int.parse(id), int.parse(Uri.parse(item.id).pathSegments.last));
    if (mounted && id == album) setState(() => artwork = found?.light.primary);
  }

  @override
  void dispose() {
    settings.removeListener(refresh);
    player.removeListener(follow);
    super.dispose();
  }

  ThemeData theme(Brightness b) => ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: (settings.followArtwork ? artwork : null) ?? AppSettings.accents[settings.accent],
            brightness: b),
        scaffoldBackgroundColor: b == Brightness.dark ? Colors.black : const Color(0xFFF6F6F8),
      );

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: navigator,
        debugShowCheckedModeBanner: false,
        themeMode: settings.themeMode,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        home: const Home(),
      );
}
