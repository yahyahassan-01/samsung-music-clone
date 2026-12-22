import 'package:flutter/material.dart';
import '../../main.dart';
import '../common/sort_sheet.dart';
import 'playlist_detail.dart';

Future<String?> askName(BuildContext context, String title, [String initial = '']) {
  var name = initial;
  return showDialog<String>(
    context: context,
    builder: (dialog) {
      void done() {
        if (name.trim().isNotEmpty) Navigator.pop(dialog, name.trim());
      }

      return AlertDialog(
        title: Text(title),
        content: TextFormField(
            initialValue: initial, autofocus: true, onChanged: (v) => name = v, onFieldSubmitted: (_) => done()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
          TextButton(onPressed: done, child: const Text('OK')),
        ],
      );
    },
  );
}

class PlaylistsTab extends StatelessWidget {
  const PlaylistsTab({super.key, required this.query, required this.order});
  final String query;
  final SortOrder order;

  @override
  Widget build(BuildContext context) {
    final sorted = library.playlists.where((p) => p.name.toLowerCase().contains(query.toLowerCase())).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final items = order.ascending ? sorted : sorted.reversed.toList();
    return ListView.builder(
      itemCount: items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return ListTile(
            leading: const Icon(Icons.add),
            title: const Text('Create playlist'),
            onTap: () async {
              final name = await askName(context, 'Create playlist');
              if (name != null) await library.createPlaylist(name);
            },
          );
        }
        final p = items[i - 1];
        return ListTile(
          leading: const Art(size: 48),
          title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('Tracks: ${library.playlistTracks(p).length}'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlaylistPage(p))),
          trailing: PopupMenuButton<bool>(
            onSelected: (rename) async {
              if (!rename) return library.deletePlaylist(p);
              final name = await askName(context, 'Rename playlist', p.name);
              if (name != null) await library.renamePlaylist(p, name);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: true, child: Text('Rename')),
              PopupMenuItem(value: false, child: Text('Delete')),
            ],
          ),
        );
      },
    );
  }
}
