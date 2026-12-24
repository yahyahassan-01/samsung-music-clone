import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../main.dart';

class MusicWidgetBridge {
  static const _channel = MethodChannel('music/widget');
  static AudioHandler? _handler;
  static AppLifecycleListener? _lifecycle;

  static void attach(AudioHandler handler, VoidCallback openPlayer) {
    _handler = handler;
    handler.mediaItem.listen((_) => push());
    handler.playbackState.map((s) => (s.playing, s.updatePosition)).distinct().listen((_) => push());
    Timer.periodic(const Duration(seconds: 5), (_) {
      if (handler.playbackState.value.playing) push();
    });
    Future<void> checkOpen() async {
      if (await _channel.invokeMethod<bool>('consumeOpen') == true) openPlayer();
    }

    _lifecycle ??= AppLifecycleListener(onResume: () {
      checkOpen();
      refresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await setAppearance(settings.widgetAppearance.index);
      await push();
      await checkOpen();
    });
  }

  static Future<void> push() async {
    final handler = _handler;
    final item = handler?.mediaItem.value;
    if (handler == null || item == null) return;
    final state = handler.playbackState.value;
    await _invoke('update', {
      'title': item.title,
      'artist': item.artist,
      'is_playing': state.playing,
      'position_ms': state.position.inMilliseconds,
      'duration_ms': item.duration?.inMilliseconds ?? 0,
      'uri': item.id,
      'art_uri': item.artUri?.toString(),
    });
  }

  static Future<void> setAppearance(int mode) => _invoke('appearance', {'mode': mode});

  static Future<void> clear() => _invoke('clear');

  static Future<void> refresh() => _invoke('requestRefresh');

  static Future<void> _invoke(String method, [Map<String, Object?>? args]) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      return;
    }
  }
}
