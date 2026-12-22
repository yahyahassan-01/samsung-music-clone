import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../library/tracks_tab.dart';
import 'queue_sheet.dart';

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

  Widget seekBar() => ValueListenableBuilder(
        valueListenable: player.position,
        builder: (_, position, __) {
          final total = player.duration.inMilliseconds;
          final max = total > 0 ? total.toDouble() : 1.0;
          final value = (drag ?? position.inMilliseconds.toDouble()).clamp(0.0, max);
          final at = Duration(milliseconds: value.round());
          return Column(children: [
            Slider(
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
                Text(time(at)),
                Text('-${time(Duration(milliseconds: (max - value).round()))}'),
              ]),
            ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([player, library]),
        builder: (context, _) {
          final item = player.current;
          final track = player.currentTrack;
          final accent = Theme.of(context).colorScheme.primary;
          final liked = library.playlists
              .any((p) => p.name == 'Favourites' && p.trackIds.contains(track?.id));
          final side = MediaQuery.sizeOf(context).width - 64;
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down), onPressed: () => Navigator.pop(context)),
              actions: [
                IconButton(icon: const Icon(Icons.queue_music), onPressed: () => showQueueSheet(context)),
                IconButton(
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
                      title: Text(item?.title ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge),
                      subtitle: Text('${item?.artist ?? ''}\n${item?.album ?? ''}', maxLines: 2),
                      trailing: IconButton(
                          icon: Icon(liked ? Icons.favorite : Icons.favorite_border,
                              color: liked ? accent : null),
                          onPressed: favourite),
                    ),
                    seekBar(),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      IconButton(
                          icon: Icon(Icons.shuffle, color: player.shuffle ? accent : null),
                          onPressed: player.toggleShuffle),
                      IconButton(
                          iconSize: 40, icon: const Icon(Icons.skip_previous), onPressed: player.previous),
                      IconButton.filled(
                          iconSize: 44,
                          icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
                          onPressed: player.playPause),
                      IconButton(iconSize: 40, icon: const Icon(Icons.skip_next), onPressed: player.next),
                      IconButton(
                        icon: Icon(
                            player.repeatMode == AudioServiceRepeatMode.one ? Icons.repeat_one : Icons.repeat,
                            color: player.repeatMode == AudioServiceRepeatMode.none ? null : accent),
                        onPressed: player.cycleRepeat,
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Center(
                      child: PopupMenuButton<int>(
                        icon: Icon(Icons.bedtime_outlined, color: player.sleepEnd == null ? null : accent),
                        tooltip: 'Sleep timer',
                        onSelected: (m) => m == 0
                            ? player.cancelSleepTimer()
                            : player.startSleepTimer(Duration(minutes: m)),
                        itemBuilder: (_) => [
                          for (final m in [0, 5, 10, 15, 30, 45, 60])
                            PopupMenuItem(value: m, child: Text(m == 0 ? 'Off' : '$m min'))
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
