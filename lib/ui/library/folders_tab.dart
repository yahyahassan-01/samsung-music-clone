import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../main.dart';
import '../common/sort_sheet.dart';
import 'album_detail.dart';

class Node {
  Node(this.path, this.name);
  final String path, name;
  final children = <String, Node>{};
  final tracks = <Track>[];
  List<Track> get all => [...tracks, for (final c in children.values) ...c.all];
}

class FoldersTab extends StatefulWidget {
  const FoldersTab({super.key, required this.query, required this.order});
  final String query;
  final SortOrder order;
  @override
  State<FoldersTab> createState() => _FoldersTabState();
}

class _FoldersTabState extends State<FoldersTab> {
  final open = <String>{};

  @override
  Widget build(BuildContext context) {
    final root = Node('', '');
    final matches = library.folders.where((f) => f.path.toLowerCase().contains(widget.query.toLowerCase())).toList();
    for (final f in orderGroups(matches, widget.order, (f) => f.name, (f) => f.tracks)) {
      var node = root;
      final relative = f.path.replaceFirst(RegExp(r'^/storage/(emulated/\d+|[^/]+)/?'), '');
      for (final part in relative.split('/')) {
        final path = '${node.path}/$part';
        node = node.children.putIfAbsent(part, () => Node(path, part.isEmpty ? 'Storage' : part));
      }
      node.tracks.addAll(library.sorted(f.tracks, widget.order.by, ascending: widget.order.ascending));
    }
    final rows = <Widget Function()>[];
    void walk(Node node, int depth) {
      final expanded = open.contains(node.path);
      rows.add(() => ListTile(
            contentPadding: EdgeInsets.only(left: 16.0 + depth * 16, right: 8),
            leading: Icon(expanded ? Icons.folder_open : Icons.folder),
            title: Text(node.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(icon: const Icon(Icons.play_arrow), onPressed: () => playFrom(node.all)),
            onTap: () => setState(() => expanded ? open.remove(node.path) : open.add(node.path)),
          ));
      if (!expanded) return;
      for (final child in node.children.values) {
        walk(child, depth + 1);
      }
      for (var i = 0; i < node.tracks.length; i++) {
        rows.add(() => Padding(padding: EdgeInsets.only(left: (depth + 1) * 16.0), child: TrackRow(node.tracks, i)));
      }
    }

    for (final node in root.children.values) {
      walk(node, 0);
    }
    return ListView.builder(itemCount: rows.length, itemBuilder: (_, i) => rows[i]());
  }
}
