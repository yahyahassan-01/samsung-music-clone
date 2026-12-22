import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../../main.dart';

Future<void> showQueueSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.75,
        child: ListenableBuilder(
          listenable: player,
          builder: (context, _) => Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              TextButton.icon(
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Shuffle all'),
                  onPressed: () => handler.setShuffleMode(AudioServiceShuffleMode.all)),
              TextButton.icon(
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Save as playlist'),
                  onPressed: () => saveQueue(context)),
            ]),
            Expanded(
              child: ReorderableListView.builder(
                itemCount: player.queue.length,
                onReorder: (a, b) => player.move(a, b > a ? b - 1 : b),
                itemBuilder: (_, i) {
                  final item = player.queue[i];
                  return ListTile(
                    key: ObjectKey(item),
                    selected: i == player.index,
                    leading: IconButton(icon: const Icon(Icons.close), onPressed: () => player.remove(i)),
                    title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(item.artist ?? '', maxLines: 1),
                    onTap: () => player.jump(i),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );

void saveQueue(BuildContext context) => showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Save as playlist'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
          onSubmitted: (name) async {
            if (name.trim().isEmpty) return;
            final ids = [for (final m in player.queue) int.parse(Uri.parse(m.id).pathSegments.last)];
            Navigator.pop(dialog);
            final playlist = await library.createPlaylist(name.trim());
            await library.addToPlaylist(playlist, [
              for (final id in ids)
                if (library.byId(id) case final track?) track
            ]);
          },
        ),
      ),
    );
