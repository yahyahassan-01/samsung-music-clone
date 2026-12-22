import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import 'now_playing.dart';

class Art extends StatelessWidget {
  const Art({super.key, required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(size / 8)),
        child: Icon(Icons.music_note, size: size / 2),
      );
}

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});
  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  MediaItem? dismissed;

  void open() => Navigator.push(context, playerRoute());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: player,
        builder: (context, _) {
          final item = player.current;
          if (item == null || (identical(item, dismissed) && !player.playing)) return const SizedBox.shrink();
          return Dismissible(
            key: const ValueKey('mini'),
            confirmDismiss: (_) async {
              await handler.stop();
              if (mounted) setState(() => dismissed = item);
              return false;
            },
            child: GestureDetector(
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < -100) open();
              },
              child: Card(
                margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ValueListenableBuilder(
                    valueListenable: player.position,
                    builder: (_, p, __) {
                      final total = player.duration.inMilliseconds;
                      return LinearProgressIndicator(
                          minHeight: 2, value: total > 0 ? (p.inMilliseconds / total).clamp(0.0, 1.0) : 0);
                    },
                  ),
                  ListTile(
                    onTap: open,
                    leading: const Art(size: 44),
                    title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(item.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
                          onPressed: player.playPause),
                      IconButton(icon: const Icon(Icons.skip_next), onPressed: player.next),
                    ]),
                  ),
                ]),
              ),
            ),
          );
        },
      );
}
