import 'package:flutter/material.dart';
import '../main.dart';
import 'common/search_bar.dart';
import 'common/sort_sheet.dart';
import 'library/albums_tab.dart';
import 'library/artists_tab.dart';
import 'library/folders_tab.dart';
import 'library/playlists_tab.dart';
import 'library/tracks_tab.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const titles = ['Tracks', 'Albums', 'Artists', 'Playlists', 'Folders'];
  static const icons = [Icons.music_note, Icons.album, Icons.person, Icons.queue_music, Icons.folder];
  int tab = 0;
  final queries = List<String?>.filled(5, null);
  final sorts = List.filled(5, const SortOrder());
  late Future<bool> loading = library.load();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: queries[tab] == null
              ? Text(titles[tab])
              : SearchField(
                  key: ValueKey(tab),
                  initial: queries[tab]!,
                  onChanged: (v) => setState(() => queries[tab] = v)),
          actions: [
            IconButton(
              icon: Icon(queries[tab] == null ? Icons.search : Icons.close),
              onPressed: () => setState(() => queries[tab] = queries[tab] == null ? '' : null),
            ),
            IconButton(
              icon: const Icon(Icons.sort),
              onPressed: () async {
                final t = tab;
                final picked = await showSortSheet(context, sorts[t]);
                if (picked != null && mounted) setState(() => sorts[t] = picked);
              },
            ),
          ],
        ),
        body: FutureBuilder(
          future: loading,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.data != true) {
              return Center(
                child: FilledButton(
                  onPressed: () => setState(() => loading = library.load(force: true)),
                  child: Text(s.hasError ? 'Scan failed. Retry' : 'Allow audio access'),
                ),
              );
            }
            return ListenableBuilder(
              listenable: library,
              builder: (_, __) => IndexedStack(index: tab, children: [
                TracksTab(query: queries[0] ?? '', order: sorts[0]),
                AlbumsTab(query: queries[1] ?? '', order: sorts[1]),
                ArtistsTab(query: queries[2] ?? '', order: sorts[2]),
                PlaylistsTab(query: queries[3] ?? '', order: sorts[3]),
                FoldersTab(query: queries[4] ?? '', order: sorts[4]),
              ]),
            );
          },
        ),
        bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              for (var i = 0; i < 5; i++) NavigationDestination(icon: Icon(icons[i]), label: titles[i])
            ],
          ),
        ]),
      );
}
