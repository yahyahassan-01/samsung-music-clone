import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

enum SleepAt { track, album }

class MusicHandler extends BaseAudioHandler with SeekHandler {
  MusicHandler() {
    player.playbackEventStream.listen((_) => _emit(), onError: (Object e, StackTrace s) {});
    player.playingStream.listen((_) => _emit());
    player.sequenceStateStream.listen((s) {
      if (s == null) return;
      queue.add([for (final a in s.sequence) a.tag as MediaItem]);
      mediaItem.add(s.currentSource?.tag as MediaItem?);
      _emit();
    });
    player
        .createPositionStream(
            minPeriod: const Duration(milliseconds: 100), maxPeriod: const Duration(milliseconds: 200))
        .listen(_checkEnd);
  }

  final player = AudioPlayer();
  final sleepAt = ValueNotifier<SleepAt?>(null);
  var _source = ConcatenatingAudioSource(children: []);
  Timer? _sleep;

  AudioSource _audio(MediaItem m) => AudioSource.uri(Uri.parse(m.id), tag: m);

  Future<void> playAll(List<MediaItem> items, int index) async {
    _source = ConcatenatingAudioSource(children: items.map(_audio).toList());
    await player.setAudioSource(_source, initialIndex: index);
    await play();
  }

  @override
  Future<void> play() => player.play();
  @override
  Future<void> pause() => player.pause();
  @override
  Future<void> seek(Duration position) => player.seek(position);
  @override
  Future<void> skipToNext() => player.seekToNext();
  @override
  Future<void> skipToPrevious() =>
      player.position.inSeconds > 3 || !player.hasPrevious ? player.seek(Duration.zero) : player.seekToPrevious();
  @override
  Future<void> skipToQueueItem(int index) => player.seek(Duration.zero, index: index);
  @override
  Future<void> removeQueueItemAt(int index) => _source.removeAt(index);
  Future<void> move(int from, int to) => _source.move(from, to);

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final on = shuffleMode != AudioServiceShuffleMode.none;
    if (on) await player.shuffle();
    await player.setShuffleModeEnabled(on);
    _emit();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await player.setLoopMode(switch (repeatMode) {
      AudioServiceRepeatMode.none => LoopMode.off,
      AudioServiceRepeatMode.one => LoopMode.one,
      _ => LoopMode.all,
    });
    _emit();
  }

  void sleepAfter(Duration? delay) {
    _sleep?.cancel();
    sleepAt.value = null;
    player.setVolume(1);
    if (delay == null) return;
    final end = DateTime.now().add(delay);
    _sleep = Timer.periodic(const Duration(milliseconds: 500), (t) async {
      final left = end.difference(DateTime.now()).inMilliseconds;
      if (left > 10000) return;
      if (left > 0) {
        await player.setVolume(left / 10000);
      } else {
        t.cancel();
        await player.pause();
        await player.setVolume(1);
      }
    });
  }

  void sleepAtEnd(SleepAt mode) {
    sleepAfter(null);
    sleepAt.value = mode;
  }

  Future<void> _checkEnd(Duration position) async {
    final mode = sleepAt.value;
    final state = player.sequenceState;
    final duration = player.duration;
    if (mode == null || !player.playing || state == null || duration == null) return;
    if (mode == SleepAt.album) {
      final order = state.effectiveSequence;
      final current = state.currentSource;
      if (current == null) return;
      final next = order.indexOf(current) + 1;
      if (next < order.length && (order[next].tag as MediaItem).album == (current.tag as MediaItem).album) {
        await player.setVolume(1);
        return;
      }
    }
    final left = (duration - position).inMilliseconds;
    if (left > 500) {
      await player.setVolume((left / 10000).clamp(0.0, 1.0));
    } else {
      sleepAt.value = null;
      await player.pause();
      await player.setVolume(1);
    }
  }

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  void _emit() {
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        player.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
      ],
      androidCompactActionIndices: const [0, 1, 2],
      systemActions: const {MediaAction.seek},
      processingState: switch (player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: player.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: player.currentIndex,
      shuffleMode: player.shuffleModeEnabled ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
      repeatMode: switch (player.loopMode) {
        LoopMode.off => AudioServiceRepeatMode.none,
        LoopMode.one => AudioServiceRepeatMode.one,
        LoopMode.all => AudioServiceRepeatMode.all,
      },
    ));
  }
}
