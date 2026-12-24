import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../main.dart';
import 'album_detail.dart';

class ArtistPage extends StatelessWidget {
  const ArtistPage(this.artist, {super.key});
  final Artist artist;

  @override
  Widget build(BuildContext context) {
    final albums = library.albums.where((a) => a.tracks.any((t) => t.artist == artist.name)).toList();
    return DetailPage(
      title: artist.name,
      subtitle: summary(artist.tracks),
      tracks: artist.tracks,
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 150,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: albums.length,
              itemBuilder: (context, i) => InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlbumPage(albums[i]))),
                child: SizedBox(
                  width: 128,
                  child: Column(children: [
                    Art(size: 112, albumId: albums[i].id, trackId: albums[i].tracks.first.id),
                    Text(albums[i].name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ),
            ),
          ),
        ),
        SliverList.builder(itemCount: artist.tracks.length, itemBuilder: (_, i) => TrackRow(artist.tracks, i)),
      ],
    );
  }
}
