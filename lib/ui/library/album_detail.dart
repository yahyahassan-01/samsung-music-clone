import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../main.dart';
import 'tracks_tab.dart';

String clock(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

String summary(List<Track> tracks) {
  final total = tracks.fold(Duration.zero, (sum, t) => sum + t.duration);
  return 'Tracks: ${tracks.length} · ${clock(total)}';
}

Future<void> playFrom(List<Track> tracks, {bool shuffle = false}) async {
  if (tracks.isEmpty) return;
  await handler.setShuffleMode(shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none);
  await player.playList(tracks, shuffle ? Random().nextInt(tracks.length) : 0);
}

class TrackRow extends StatelessWidget {
  const TrackRow(this.tracks, this.index, {super.key, this.trailing});
  final List<Track> tracks;
  final int index;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = tracks[index];
    return ListTile(
      leading: Art(size: 48, albumId: t.albumId, trackId: t.id),
      title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${t.artist} · ${clock(t.duration)}', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: trailing,
      onTap: () => player.playList(tracks, index),
      onLongPress: () => trackSheet(context, t),
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.tracks,
      required this.slivers,
      this.header,
      this.actions = const []});
  final String title, subtitle;
  final List<Track> tracks;
  final List<Widget> slivers, actions;
  final Widget? header;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(actions: actions),
        bottomNavigationBar: const SafeArea(child: MiniPlayer()),
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                header ??
                    Art(size: 220, albumId: tracks.firstOrNull?.albumId ?? -1, trackId: tracks.firstOrNull?.id ?? -1),
                const SizedBox(height: 16),
                Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                Text(subtitle, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                      child: FilledButton.icon(
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play'),
                          onPressed: () => playFrom(tracks))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.shuffle),
                          label: const Text('Shuffle'),
                          onPressed: () => playFrom(tracks, shuffle: true))),
                ]),
              ]),
            ),
          ),
          ...slivers,
        ]),
      );
}

class AlbumPage extends StatelessWidget {
  const AlbumPage(this.album, {super.key});
  final Album album;

  @override
  Widget build(BuildContext context) => DetailPage(
        title: album.name,
        subtitle: '${album.artist}\n${summary(album.tracks)}',
        tracks: album.tracks,
        slivers: [
          SliverList.builder(itemCount: album.tracks.length, itemBuilder: (_, i) => TrackRow(album.tracks, i))
        ],
      );
}
