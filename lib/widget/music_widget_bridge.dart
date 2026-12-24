import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class MusicWidgetBridge {
  static const _channel = MethodChannel('music/widget');
  static AudioHandler? _handler;
  static AppLifecycleListener? _lifecycle;

  static void attach(AudioHandler handler, VoidCallback openPlayer) {
    _handler = handler;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'command') return;
      final state = handler.playbackState.value;
      if (call.arguments == 'shuffle') {
        await handler.setShuffleMode(state.shuffleMode == AudioServiceShuffleMode.none
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none);
      } else {
        await handler.setRepeatMode(switch (state.repeatMode) {
          AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
          AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
          _ => AudioServiceRepeatMode.none,
        });
      }
    });
    handler.mediaItem.listen((_) => push());
    handler.playbackState
        .map((s) => (s.playing, s.shuffleMode, s.repeatMode))
        .distinct()
        .listen((_) => push());
    Future<void> checkOpen() async {
      if (await _channel.invokeMethod<bool>('consumeOpen') == true) openPlayer();
    }

    _lifecycle ??= AppLifecycleListener(onResume: () {
      checkOpen();
      refresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => checkOpen());
  }

  static Future<void> push() async {
    final handler = _handler;
    final item = handler?.mediaItem.value;
    if (handler == null || item == null) return;
    final state = handler.playbackState.value;
    await _invoke('update', {
      'title': item.title,
      'artist': item.artist,
      'album': item.album,
      'is_playing': state.playing,
      'shuffle': state.shuffleMode != AudioServiceShuffleMode.none,
      'repeat': switch (state.repeatMode) {
        AudioServiceRepeatMode.none => 0,
        AudioServiceRepeatMode.one => 2,
        _ => 1,
      },
      'uri': item.id,
      'art_uri': item.artUri?.toString(),
    });
  }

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
