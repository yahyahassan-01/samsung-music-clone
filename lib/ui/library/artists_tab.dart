import 'package:flutter/material.dart';
import '../../main.dart';
import '../common/sort_sheet.dart';
import 'artist_detail.dart';

class ArtistsTab extends StatelessWidget {
  const ArtistsTab({super.key, required this.query, required this.order});
  final String query;
  final SortOrder order;

  @override
  Widget build(BuildContext context) {
    final artists = orderGroups(library.searchArtists(query), order, (a) => a.name, (a) => a.tracks);
    return ListView.builder(
      itemExtent: 72,
      itemCount: artists.length,
      itemBuilder: (context, i) {
        final a = artists[i];
        return ListTile(
          leading: const CircleAvatar(radius: 24, child: Icon(Icons.person)),
          title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('Albums: ${a.albumCount} · Tracks: ${a.tracks.length}'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistPage(a))),
        );
      },
    );
  }
}
