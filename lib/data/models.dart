import 'package:audio_service/audio_service.dart';

Uri albumArtUri(int albumId) => Uri.parse('content://media/external/audio/albumart/$albumId');

class Track {
  Track.fromMap(Map m)
      : id = m['id'] as int,
        albumId = m['albumId'] as int? ?? 0,
        title = m['title'] as String? ?? 'Unknown',
        artist = m['artist'] as String? ?? 'Unknown artist',
        album = m['album'] as String? ?? 'Unknown album',
        duration = Duration(milliseconds: m['duration'] as int? ?? 0),
        dateAdded = m['dateAdded'] as int? ?? 0,
        number = m['track'] as int? ?? 0,
        year = m['year'] as int? ?? 0,
        genre = m['genre'] as String? ?? '',
        path = m['path'] as String? ?? '';

  final int id, albumId, dateAdded, number, year;
  final String title, artist, album, genre, path;
  final Duration duration;

  late final String titleKey = title.toLowerCase();
  late final String artistKey = artist.toLowerCase();
  late final String albumKey = album.toLowerCase();
  late final String searchKey = '$titleKey\n$artistKey\n$albumKey';

  String get folderPath => path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '';
  Uri get artUri => albumArtUri(albumId);

  MediaItem toMediaItem() => MediaItem(
        id: 'content://media/external/audio/media/$id',
        title: title,
        artist: artist,
        album: album,
        genre: genre,
        duration: duration,
        artUri: artUri,
      );
}

class Album {
  Album(this.id, this.name, this.artist, this.tracks);
  final int id;
  final String name, artist;
  final List<Track> tracks;
  Uri get artUri => albumArtUri(id);
}

class Artist {
  Artist(this.name, this.tracks);
  final String name;
  final List<Track> tracks;
  int get albumCount => tracks.map((t) => t.albumId).toSet().length;
}

class Folder {
  Folder(this.path, this.tracks);
  final String path;
  final List<Track> tracks;
  String get name => path.split('/').last;
}

class Playlist {
  Playlist(this.id, this.name, this.trackIds);
  Playlist.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = j['name'] as String,
        trackIds = List<int>.from(j['tracks'] as List);
  final String id;
  String name;
  final List<int> trackIds;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'tracks': trackIds};
}
