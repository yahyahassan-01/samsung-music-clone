import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../main.dart';

final equalizer = EqualizerController(handler.player.androidAudioSessionIdStream);

class EqualizerController extends ChangeNotifier {
  EqualizerController(Stream<int?> sessions) {
    sessions.distinct().listen(_attach);
  }

  static const _channel = MethodChannel('music/equalizer');
  bool available = false;
  bool enabled = false;
  List<int> frequencies = [];
  List<int> levels = [];
  List<String> presets = [];
  int min = -1500, max = 1500;
  int? preset;

  Future<T?> _call<T>(String method, [Map<String, Object>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _attach(int? session) async {
    if (session == null || session == 0) return;
    available = await _call<bool>('setSession', {'id': session}) ?? false;
    if (available) {
      final count = await _call<int>('getBandCount') ?? 0;
      frequencies = List<int>.from(await _call<List>('getBandFrequencies') ?? []);
      presets = List<String>.from(await _call<List>('getPresets') ?? []);
      final range = List<int>.from(await _call<List>('getLevelRange') ?? [-1500, 1500]);
      min = range[0];
      max = range[1];
      if (levels.length == count) {
        for (var i = 0; i < count; i++) {
          await _call<void>('setBandLevel', {'band': i, 'level': levels[i]});
        }
      } else {
        await _readLevels();
      }
      await _call<void>('setEnabled', {'enabled': enabled});
    }
    notifyListeners();
  }

  Future<void> _readLevels() async => levels = List<int>.from(await _call<List>('getLevels') ?? []);

  Future<void> setEnabled(bool value) async {
    enabled = value;
    notifyListeners();
    await _call<void>('setEnabled', {'enabled': value});
  }

  Future<void> setLevel(int band, int level) async {
    levels[band] = level;
    preset = null;
    notifyListeners();
    await _call<void>('setBandLevel', {'band': band, 'level': level});
  }

  Future<void> usePreset(int index) async {
    preset = index;
    await _call<void>('usePreset', {'index': index});
    await _readLevels();
    notifyListeners();
  }

  Future<void> flat() async {
    for (var i = 0; i < levels.length; i++) {
      await setLevel(i, 0);
    }
  }

  Future<void> release() async {
    await _call<void>('release');
    available = false;
    notifyListeners();
  }
}
