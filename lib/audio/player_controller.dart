import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import '../data/library_repository.dart';
import '../data/models.dart';
import 'audio_handler.dart';

class PlayerController extends ChangeNotifier {
  PlayerController(this.handler, this.library) {
    _subscriptions = [
      handler.mediaItem.listen((item) {
        current = item;
        notifyListeners();
      }),
      handler.queue.listen((items) {
        queue = items;
        notifyListeners();
      }),
      handler.playbackState
          .map((s) => (s.playing, s.queueIndex, s.shuffleMode, s.repeatMode))
          .distinct()
          .listen((s) {
        playing = s.$1;
        index = s.$2;
        shuffle = s.$3 != AudioServiceShuffleMode.none;
        repeatMode = s.$4;
        notifyListeners();
      }),
      AudioService.position.listen((p) => position.value = p),
    ];
  }

  final MusicHandler handler;
  final LibraryRepository library;
  late final List<StreamSubscription<Object?>> _subscriptions;
  final position = ValueNotifier<Duration>(Duration.zero);
  MediaItem? current;
  List<MediaItem> queue = [];
  int? index;
  bool playing = false;
  bool shuffle = false;
  AudioServiceRepeatMode repeatMode = AudioServiceRepeatMode.none;
  DateTime? sleepEnd;
  Timer? _sleepClear;

  Duration get duration => current?.duration ?? Duration.zero;

  Track? get currentTrack {
    final item = current;
    return item == null ? null : library.byId(int.parse(Uri.parse(item.id).pathSegments.last));
  }

  Duration? get sleepRemaining => sleepEnd?.difference(DateTime.now());

  Future<void> playList(List<Track> tracks, [int start = 0]) async {
    if (tracks.isEmpty) return;
    await handler.playAll([for (final t in tracks) t.toMediaItem()], start);
  }

  Future<void> playPause() => playing ? handler.pause() : handler.play();
  Future<void> next() => handler.skipToNext();
  Future<void> previous() => handler.skipToPrevious();
  Future<void> seek(Duration to) => handler.seek(to);
  Future<void> jump(int i) async {
    await handler.skipToQueueItem(i);
    unawaited(handler.play());
  }

  Future<void> move(int from, int to) => handler.move(from, to);
  Future<void> remove(int i) => handler.removeQueueItemAt(i);

  Future<void> toggleShuffle() =>
      handler.setShuffleMode(shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all);

  Future<void> cycleRepeat() => handler.setRepeatMode(switch (repeatMode) {
        AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
        AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
        _ => AudioServiceRepeatMode.none,
      });

  void startSleepTimer(Duration delay) {
    _sleepClear?.cancel();
    handler.sleepAfter(delay);
    sleepEnd = DateTime.now().add(delay);
    _sleepClear = Timer(delay, () {
      sleepEnd = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepClear?.cancel();
    handler.sleepAfter(null);
    sleepEnd = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepClear?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    position.dispose();
    super.dispose();
  }
}
