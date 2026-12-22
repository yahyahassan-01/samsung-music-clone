import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../data/library_repository.dart';
import '../../data/models.dart';
import '../../main.dart';
import '../common/sort_sheet.dart';

class TracksTab extends StatefulWidget {
  const TracksTab({super.key, required this.query, required this.order});
  final String query;
  final SortOrder order;
  @override
  State<TracksTab> createState() => _TracksTabState();
}

class _TracksTabState extends State<TracksTab> {
  final scroll = ScrollController();
  Object? key;
  List<Track> list = [];
  Map<String, int> letters = {};

  void refresh() {
    final next = (library.tracks, widget.query, widget.order);
    if (next == key) return;
    key = next;
    list = library.sorted(library.search(widget.query), widget.order.by, ascending: widget.order.ascending);
    letters = {};
    final by = widget.order.by;
    if (by == TrackSort.dateAdded || by == TrackSort.duration) return;
    for (var i = 0; i < list.length; i++) {
      final t = list[i];
      final text = by == TrackSort.artist ? t.artist : by == TrackSort.album ? t.album : t.title;
      final first = text.isEmpty ? '#' : text[0].toUpperCase();
      letters.putIfAbsent(RegExp('[A-Z]').hasMatch(first) ? first : '#', () => i);
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void jump(double y, double height) {
    if (!scroll.hasClients || letters.isEmpty) return;
    final i = (y / height * letters.length).floor().clamp(0, letters.length - 1);
    scroll.jumpTo((letters.values.elementAt(i) * 72.0).clamp(0, scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    refresh();
    if (list.isEmpty) return const Center(child: Text('No tracks'));
    return Row(children: [
      Expanded(
        child: ListView.builder(
          controller: scroll,
          itemExtent: 72,
          itemCount: list.length,
          itemBuilder: (context, i) {
            final t = list[i];
            final d = t.duration;
            return ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.music_note),
              ),
              title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Text('${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}'),
              onTap: () => player.playList(list, i),
              onLongPress: () => trackSheet(context, t),
            );
          },
        ),
      ),
      if (letters.isNotEmpty)
        LayoutBuilder(
          builder: (_, box) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (e) => jump(e.localPosition.dy, box.maxHeight),
            onVerticalDragUpdate: (e) => jump(e.localPosition.dy, box.maxHeight),
            child: SizedBox(
              width: 24,
              height: box.maxHeight,
              child: Column(children: [
                for (final l in letters.keys) Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text(l)))
              ]),
            ),
          ),
        ),
    ]);
  }
}

Future<void> enqueue(Track t, {required bool next}) async {
  final source = handler.player.audioSource as ConcatenatingAudioSource?;
  if (source == null || source.length == 0) return player.playList([t]);
  final item = t.toMediaItem();
  final at = next ? (handler.player.currentIndex ?? -1) + 1 : source.length;
  await source.insert(at, AudioSource.uri(Uri.parse(item.id), tag: item));
}

void trackSheet(BuildContext context, Track t) => showModalBottomSheet(
      context: context,
      builder: (sheet) {
        void run(VoidCallback action) {
          Navigator.pop(sheet);
          action();
        }

        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: const Text('Play next'), onTap: () => run(() => enqueue(t, next: true))),
            ListTile(title: const Text('Add to queue'), onTap: () => run(() => enqueue(t, next: false))),
            ListTile(title: const Text('Add to playlist'), onTap: () => run(() => pickPlaylist(context, t))),
            ListTile(
              title: const Text('Details'),
              onTap: () => run(() => showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text(t.title),
                      content: Text('${t.artist}\n${t.album}\n${t.year > 0 ? t.year : ''} ${t.genre}\n${t.path}'),
                    ),
                  )),
            ),
          ]),
        );
      },
    );

void pickPlaylist(BuildContext context, Track t) => showDialog(
      context: context,
      builder: (dialog) => SimpleDialog(title: const Text('Add to playlist'), children: [
        for (final p in library.playlists)
          SimpleDialogOption(
            child: Text(p.name),
            onPressed: () {
              library.addToPlaylist(p, [t]);
              Navigator.pop(dialog);
            },
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: TextField(
            decoration: const InputDecoration(hintText: 'New playlist name'),
            onSubmitted: (name) async {
              if (name.trim().isEmpty) return;
              Navigator.pop(dialog);
              final p = await library.createPlaylist(name.trim());
              await library.addToPlaylist(p, [t]);
            },
          ),
        ),
      ]),
    );
