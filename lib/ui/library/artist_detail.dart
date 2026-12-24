import 'package:flutter/material.dart';
import '../../data/artist_images.dart';
import '../../data/models.dart';
import '../../main.dart';
import 'album_detail.dart';

Future<void> changePicture(BuildContext context, Artist artist, {required bool set}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await (set ? artistImages.pick(artist.name) : artistImages.remove(artist.name));
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('Could not change the picture')));
  }
}

void artistSheet(BuildContext context, Artist artist) => showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final set in [true, false])
            if (set || artistImages.path(artist.name) != null)
              ListTile(
                title: Text(set ? 'Set picture' : 'Remove picture'),
                onTap: () {
                  Navigator.pop(sheet);
                  changePicture(context, artist, set: set);
                },
              ),
        ]),
      ),
    );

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
      header: GestureDetector(
          onTap: () => changePicture(context, artist, set: true), child: ArtistAvatar(artist, size: 220)),
      actions: [
        IconButton(icon: const Icon(Icons.more_vert), onPressed: () => artistSheet(context, artist)),
      ],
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
