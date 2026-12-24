import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../library/tracks_tab.dart';
import 'equalizer_sheet.dart';
import 'palette.dart';
import 'queue_sheet.dart';
import 'sleep_timer_sheet.dart';

Route<void> playerRoute() => PageRouteBuilder(
      pageBuilder: (_, __, ___) => const NowPlaying(),
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );

class NowPlaying extends StatefulWidget {
  const NowPlaying({super.key});
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState extends State<NowPlaying> {
  final scroll = ScrollController();
  bool closing = false;
  double? drag;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  bool onScroll(ScrollUpdateNotification n) {
    if (!closing && n.dragDetails != null && n.metrics.pixels < -80) {
      closing = true;
      Navigator.pop(context);
    }
    return false;
  }

  Future<void> favourite() async {
    final track = player.currentTrack;
    if (track == null) return;
    final found = library.playlists.where((p) => p.name == 'Favourites').firstOrNull;
    if (found != null && found.trackIds.contains(track.id)) {
      await library.removeFromPlaylist(found, track);
    } else {
      await library.addToPlaylist(found ?? await library.createPlaylist('Favourites'), [track]);
    }
  }

  String time(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget seekBar(PaletteColors colors) => ValueListenableBuilder(
        valueListenable: player.position,
        builder: (_, position, __) {
          final total = player.duration.inMilliseconds;
          final max = total > 0 ? total.toDouble() : 1.0;
          final value = (drag ?? position.inMilliseconds.toDouble()).clamp(0.0, max);
          return Column(children: [
            Slider(
              activeColor: colors.primary,
              inactiveColor: colors.primary.withAlpha(60),
              max: max,
              value: value,
              onChanged: (v) => setState(() => drag = v),
              onChangeEnd: (v) async {
                await player.seek(Duration(milliseconds: v.round()));
                if (mounted) setState(() => drag = null);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(time(Duration(milliseconds: value.round()))),
                Text('-${time(Duration(milliseconds: (max - value).round()))}'),
              ]),
            ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([player, library, handler.sleepAt]),
        builder: (context, _) {
          final item = player.current;
          return PaletteBuilder(
            albumId: int.tryParse(item?.artUri?.pathSegments.last ?? ''),
            trackId: item == null ? null : int.tryParse(Uri.parse(item.id).pathSegments.last),
            builder: screen,
          );
        },
      );

  Widget screen(BuildContext context, PaletteColors colors) {
    final item = player.current;
    final track = player.currentTrack;
    final liked = library.playlists.any((p) => p.name == 'Favourites' && p.trackIds.contains(track?.id));
    final side = MediaQuery.sizeOf(context).width - 64;
    final sleeping = player.sleepEnd != null || handler.sleepAt.value != null;
    final icons = IconThemeData(color: colors.primary);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        iconTheme: icons,
        actionsIconTheme: icons,
        leading: IconButton(
            color: colors.primary,
            icon: const Icon(Icons.keyboard_arrow_down),
            onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
              color: colors.primary,
              icon: const Icon(Icons.queue_music),
              onPressed: () => showQueueSheet(context)),
          IconButton(
              color: colors.primary,
              icon: const Icon(Icons.more_vert),
              onPressed: track == null ? null : () => trackSheet(context, track)),
        ],
      ),
      body: SafeArea(
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: onScroll,
          child: ListView(
            controller: scroll,
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            children: [
              AnimatedBuilder(
                animation: scroll,
                builder: (_, child) => Transform.scale(
                  scale: scroll.hasClients ? (1 - scroll.offset / 600).clamp(0.6, 1.0) : 1,
                  child: child,
                ),
                child: Center(child: Art(size: side.clamp(120.0, 420.0))),
              ),
              const SizedBox(height: 24),
              ListTile(
                title: Text(item?.title ?? '',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
                subtitle: Text('${item?.artist ?? ''}\n${item?.album ?? ''}', maxLines: 2),
                trailing: IconButton(
                    color: liked ? colors.accent : colors.primary,
                    icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
                    onPressed: favourite),
              ),
              seekBar(colors),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                IconButton(
                    icon: Icon(Icons.shuffle, color: player.shuffle ? colors.accent : null),
                    onPressed: player.toggleShuffle),
                IconButton(
                    iconSize: 40,
                    color: colors.primary,
                    icon: const Icon(Icons.skip_previous),
                    onPressed: player.previous),
                IconButton.filled(
                    style: IconButton.styleFrom(
                        backgroundColor: colors.primary, foregroundColor: colors.onPrimary),
                    iconSize: 44,
                    icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
                    onPressed: player.playPause),
                IconButton(
                    iconSize: 40,
                    color: colors.primary,
                    icon: const Icon(Icons.skip_next),
                    onPressed: player.next),
                IconButton(
                  icon: Icon(player.repeatMode == AudioServiceRepeatMode.one ? Icons.repeat_one : Icons.repeat,
                      color: player.repeatMode == AudioServiceRepeatMode.none ? null : colors.accent),
                  onPressed: player.cycleRepeat,
                ),
              ]),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                IconButton(
                    color: colors.primary,
                    icon: const Icon(Icons.equalizer),
                    onPressed: () => showEqualizerSheet(context)),
                IconButton(
                    color: sleeping ? colors.accent : colors.primary,
                    icon: Icon(sleeping ? Icons.bedtime : Icons.bedtime_outlined),
                    onPressed: () => showSleepTimerSheet(context)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
