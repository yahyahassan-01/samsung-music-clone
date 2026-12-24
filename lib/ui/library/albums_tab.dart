import 'dart:math';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../common/sort_sheet.dart';
import 'album_detail.dart';

class AlbumsTab extends StatelessWidget {
  const AlbumsTab({super.key, required this.query, required this.order});
  final String query;
  final SortOrder order;

  @override
  Widget build(BuildContext context) {
    final albums = orderGroups(library.searchAlbums(query), order, (a) => a.name, (a) => a.tracks);
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200, childAspectRatio: 0.75, crossAxisSpacing: 12, mainAxisSpacing: 12),
      itemCount: albums.length,
      itemBuilder: (context, i) {
        final a = albums[i];
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlbumPage(a))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) => Art(
                    size: min(box.maxWidth, box.maxHeight), albumId: a.id, trackId: a.tracks.first.id),
              ),
            ),
            Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(a.artist,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          ]),
        );
      },
    );
  }
}
