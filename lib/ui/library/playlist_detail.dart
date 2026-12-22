import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../main.dart';
import 'album_detail.dart';

class PlaylistPage extends StatelessWidget {
  const PlaylistPage(this.playlist, {super.key});
  final Playlist playlist;

  void reorder(List<Track> tracks, int from, int to) {
    final ids = [for (final t in tracks) t.id];
    ids.insert(to > from ? to - 1 : to, ids.removeAt(from));
    final missing = playlist.trackIds.where((id) => library.byId(id) == null).toList();
    playlist.trackIds
      ..clear()
      ..addAll(ids)
      ..addAll(missing);
    library.renamePlaylist(playlist, playlist.name);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final tracks = library.playlistTracks(playlist);
          return DetailPage(
            title: playlist.name,
            subtitle: summary(tracks),
            tracks: tracks,
            slivers: [
              SliverReorderableList(
                itemCount: tracks.length,
                onReorder: (a, b) => reorder(tracks, a, b),
                itemBuilder: (_, i) => Material(
                  key: ValueKey(tracks[i].id),
                  child: TrackRow(
                    tracks,
                    i,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => library.removeFromPlaylist(playlist, tracks[i])),
                      ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
                    ]),
                  ),
                ),
              ),
            ],
          );
        },
      );
}
