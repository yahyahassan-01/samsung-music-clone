import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../../data/artwork.dart';
import '../../main.dart';
import 'now_playing.dart';
import 'palette.dart';

class Art extends StatelessWidget {
  const Art({super.key, required this.size, this.albumId, this.trackId});
  final double size;
  final int? albumId;
  final int? trackId;

  @override
  Widget build(BuildContext context) {
    if (albumId != null || size <= 150) {
      return Artwork(size: size, albumId: albumId, trackId: trackId);
    }
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final item = player.current;
        return Artwork(size: size, albumId: albumOf(item), trackId: trackOf(item));
      },
    );
  }
}

int? albumOf(MediaItem? item) => int.tryParse(item?.artUri?.pathSegments.last ?? '');

int? trackOf(MediaItem? item) => item == null ? null : int.tryParse(Uri.parse(item.id).pathSegments.last);

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  MediaItem? dismissed;
  PalettePair? palette;
  int? paletteAlbum;

  void open() {
    Navigator.push(context, playerRoute());
  }

  Future<void> loadPalette(int? albumId, int? trackId) async {
    if (albumId == paletteAlbum) return;
    paletteAlbum = albumId;
    PalettePair? next;
    if (albumId != null && trackId != null) {
      next = await paletteFor(albumId, trackId);
    }
    if (!mounted || albumId != paletteAlbum) return;
    setState(() {
      palette = next;
    });
  }

  Future<bool> dismiss(MediaItem item) async {
    await handler.stop();
    if (mounted) {
      setState(() {
        dismissed = item;
      });
    }
    return false;
  }

  Widget progress(Color color) {
    return ValueListenableBuilder<Duration>(
      valueListenable: player.position,
      builder: (context, position, _) {
        final total = player.duration.inMilliseconds;
        final value = total > 0 ? (position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
        return LinearProgressIndicator(
          minHeight: 2,
          color: color,
          backgroundColor: color.withAlpha(40),
          value: value,
        );
      },
    );
  }

  Widget row(MediaItem item, Color color) {
    return ListTile(
      onTap: open,
      textColor: color,
      iconColor: color,
      leading: Art(size: 40, albumId: albumOf(item), trackId: trackOf(item)),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(item.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            color: color,
            icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
            onPressed: player.playPause,
          ),
          IconButton(color: color, icon: const Icon(Icons.skip_next), onPressed: player.next),
        ],
      ),
    );
  }

  Widget card(BuildContext context, MediaItem item) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surfaceContainerLow;
    final text = theme.colorScheme.onSurface;
    final colors = theme.brightness == Brightness.dark ? palette?.dark : palette?.light;
    final tint = player.playing ? colors?.backgroundTop ?? surface : surface;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [tint, Color.alphaBlend(tint.withAlpha(140), surface)]),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [progress(text), row(item, text)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final item = player.current;
        if (item == null || (identical(item, dismissed) && !player.playing)) {
          return const SizedBox.shrink();
        }
        loadPalette(albumOf(item), trackOf(item));
        return Dismissible(
          key: const ValueKey('mini'),
          confirmDismiss: (_) => dismiss(item),
          child: GestureDetector(
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -100) open();
            },
            child: card(context, item),
          ),
        );
      },
    );
  }
}
