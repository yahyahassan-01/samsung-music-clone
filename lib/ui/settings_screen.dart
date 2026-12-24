import 'package:flutter/material.dart';
import '../data/app_settings.dart';
import '../main.dart';
import '../widget/music_widget_bridge.dart';
import 'common/reorder_tabs.dart';
import 'common/sort_sheet.dart';
import 'player/equalizer_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget section(BuildContext context, String title, List<Widget> children) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ]);

  Future<void> rescan(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Scan failed';
    try {
      if (await library.load(force: true)) message = 'Tracks found: ${library.tracks.length}';
    } catch (_) {}
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> setWidgetAppearance(WidgetAppearance value) async {
    await settings.update(() => settings.widgetAppearance = value);
    await MusicWidgetBridge.setAppearance(value.index);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(8), children: [
            Center(child: Image.asset('assets/logo.png', height: 80, cacheHeight: 240)),
            section(context, 'Appearance', [
              Padding(
                padding: const EdgeInsets.all(12),
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.update(() => settings.themeMode = s.first),
                ),
              ),
              SwitchListTile(
                title: const Text('Follow artwork'),
                value: settings.followArtwork,
                onChanged: (v) => settings.update(() => settings.followArtwork = v),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (var i = 0; i < AppSettings.accents.length; i++)
                  IconButton(
                    color: AppSettings.accents[i],
                    iconSize: 32,
                    icon: Icon(!settings.followArtwork && settings.accent == i ? Icons.check_circle : Icons.circle),
                    onPressed: () => settings.update(() {
                      settings.accent = i;
                      settings.followArtwork = false;
                    }),
                  ),
              ]),
            ]),
            section(context, 'Home-screen widget', [
              const ListTile(title: Text('Widget appearance')),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: SegmentedButton<WidgetAppearance>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: WidgetAppearance.automatic, label: Text('Automatic')),
                    ButtonSegment(value: WidgetAppearance.light, label: Text('Light')),
                    ButtonSegment(value: WidgetAppearance.dark, label: Text('Dark')),
                  ],
                  selected: {settings.widgetAppearance},
                  onSelectionChanged: (s) => setWidgetAppearance(s.first),
                ),
              ),
            ]),
            section(context, 'Bottom tabs', const [ReorderTabs()]),
            section(context, 'Library', [
              ListTile(
                title: const Text('Start tab'),
                trailing: DropdownButton<int>(
                  value: settings.tabs.contains(settings.startTab) ? settings.startTab : settings.tabs.first,
                  items: [
                    for (final t in settings.tabs) DropdownMenuItem(value: t, child: Text(AppSettings.tabNames[t]))
                  ],
                  onChanged: (t) => settings.update(() => settings.startTab = t!),
                ),
              ),
              for (var i = 0; i < AppSettings.tabNames.length; i++)
                ListTile(
                  title: Text('Sort ${AppSettings.tabNames[i].toLowerCase()}'),
                  trailing: const Icon(Icons.sort),
                  onTap: () async {
                    final picked = await showSortSheet(context, settings.sorts[i]);
                    if (picked != null) await settings.update(() => settings.sorts = [...settings.sorts]..[i] = picked);
                  },
                ),
              ListTile(title: const Text('Rescan library'), onTap: () => rescan(context)),
            ]),
            section(context, 'Playback', [
              ListTile(title: const Text('Equalizer'), onTap: () => showEqualizerSheet(context)),
            ]),
            section(context, 'About', const [
              ListTile(title: Text('Version'), trailing: Text(AppSettings.version)),
              ListTile(title: Text('Fully offline. No data leaves this device.')),
            ]),
          ]),
        ),
      );
}
