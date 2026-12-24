import 'package:flutter/material.dart';
import '../../data/app_settings.dart';
import '../../main.dart';

class ReorderTabs extends StatelessWidget {
  const ReorderTabs({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (_, __) => ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: settings.order.length,
          onReorder: (from, to) => settings.update(() {
            final next = [...settings.order];
            next.insert(to > from ? to - 1 : to, next.removeAt(from));
            settings.order = next;
          }),
          itemBuilder: (_, i) {
            final tab = settings.order[i];
            final shown = !settings.hidden.contains(tab);
            return ListTile(
              key: ValueKey(tab),
              leading: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
              title: Text(AppSettings.tabNames[tab]),
              trailing: Switch(
                value: shown,
                onChanged: shown && settings.tabs.length <= 2
                    ? null
                    : (on) => settings.update(() => on ? settings.hidden.remove(tab) : settings.hidden.add(tab)),
              ),
            );
          },
        ),
      );
}
