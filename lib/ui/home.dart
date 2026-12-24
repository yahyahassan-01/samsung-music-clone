import 'package:flutter/material.dart';
import '../data/app_settings.dart';
import '../main.dart';
import 'common/search_bar.dart';
import 'common/sort_sheet.dart';
import 'library/albums_tab.dart';
import 'library/artists_tab.dart';
import 'library/folders_tab.dart';
import 'library/playlists_tab.dart';
import 'library/tracks_tab.dart';
import 'settings_screen.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const icons = [Icons.music_note, Icons.album, Icons.person, Icons.queue_music, Icons.folder];
  int selected = settings.startTab;
  final queries = List<String?>.filled(5, null);
  late Future<bool> loading = library.load();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final tabs = settings.tabs;
          if (!tabs.contains(selected)) selected = tabs.first;
          final tab = selected;
          return Scaffold(
            appBar: AppBar(
              title: queries[tab] == null
                  ? Text(AppSettings.tabNames[tab])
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
                    final picked = await showSortSheet(context, settings.sorts[tab]);
                    if (picked != null) {
                      await settings.update(() => settings.sorts = [...settings.sorts]..[tab] = picked);
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                ),
              ],
            ),
            body: FutureBuilder(
              future: loading,
              builder: (_, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.data != true && library.tracks.isEmpty) {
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
                    TracksTab(query: queries[0] ?? '', order: settings.sorts[0]),
                    AlbumsTab(query: queries[1] ?? '', order: settings.sorts[1]),
                    ArtistsTab(query: queries[2] ?? '', order: settings.sorts[2]),
                    PlaylistsTab(query: queries[3] ?? '', order: settings.sorts[3]),
                    FoldersTab(query: queries[4] ?? '', order: settings.sorts[4]),
                  ]),
                );
              },
            ),
            bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
              const MiniPlayer(),
              NavigationBar(
                selectedIndex: tabs.indexOf(tab),
                onDestinationSelected: (i) => setState(() => selected = tabs[i]),
                destinations: [
                  for (final t in tabs) NavigationDestination(icon: Icon(icons[t]), label: AppSettings.tabNames[t])
                ],
              ),
            ]),
          );
        },
      );
}
