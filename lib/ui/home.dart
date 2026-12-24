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

  void toggleSearch(int tab) {
    setState(() {
      queries[tab] = queries[tab] == null ? '' : null;
    });
  }

  Future<void> pickSort(int tab) async {
    final picked = await showSortSheet(context, settings.sorts[tab]);
    if (picked == null) return;
    await settings.update(() {
      settings.sorts = [...settings.sorts]..[tab] = picked;
    });
  }

  void openSettings() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  void retry() {
    setState(() {
      loading = library.load(force: true);
    });
  }

  PreferredSizeWidget topBar(int tab) {
    final query = queries[tab];
    return AppBar(
      title: query == null
          ? Text(AppSettings.tabNames[tab])
          : SearchField(
              key: ValueKey(tab),
              initial: query,
              onChanged: (v) => setState(() => queries[tab] = v),
            ),
      actions: [
        IconButton(icon: Icon(query == null ? Icons.search : Icons.close), onPressed: () => toggleSearch(tab)),
        IconButton(icon: const Icon(Icons.sort), onPressed: () => pickSort(tab)),
        IconButton(icon: const Icon(Icons.settings_outlined), onPressed: openSettings),
      ],
    );
  }

  Widget emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/logo.png', height: 120, cacheHeight: 360),
          const SizedBox(height: 16),
          const Text('No music found'),
        ],
      ),
    );
  }

  Widget pages(int tab) {
    if (library.tracks.isEmpty && tab != 3) return emptyState();
    return IndexedStack(
      index: tab,
      children: [
        TracksTab(query: queries[0] ?? '', order: settings.sorts[0]),
        AlbumsTab(query: queries[1] ?? '', order: settings.sorts[1]),
        ArtistsTab(query: queries[2] ?? '', order: settings.sorts[2]),
        PlaylistsTab(query: queries[3] ?? '', order: settings.sorts[3]),
        FoldersTab(query: queries[4] ?? '', order: settings.sorts[4]),
      ],
    );
  }

  Widget content(int tab) {
    return FutureBuilder<bool>(
      future: loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data != true && library.tracks.isEmpty) {
          return Center(
            child: FilledButton(
              onPressed: retry,
              child: Text(snapshot.hasError ? 'Scan failed. Retry' : 'Allow audio access'),
            ),
          );
        }
        return ListenableBuilder(listenable: library, builder: (context, _) => pages(tab));
      },
    );
  }

  Widget bottomBar(List<int> tabs, int tab) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MiniPlayer(),
        NavigationBar(
          selectedIndex: tabs.indexOf(tab),
          onDestinationSelected: (i) => setState(() => selected = tabs[i]),
          destinations: [
            for (final t in tabs) NavigationDestination(icon: Icon(icons[t]), label: AppSettings.tabNames[t]),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final tabs = settings.tabs;
        if (!tabs.contains(selected)) selected = tabs.first;
        final tab = selected;
        return Scaffold(
          appBar: topBar(tab),
          body: content(tab),
          bottomNavigationBar: bottomBar(tabs, tab),
        );
      },
    );
  }
}
