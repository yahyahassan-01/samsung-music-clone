import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

enum TrackSort { title, artist, album, dateAdded, duration }

class LibraryRepository extends ChangeNotifier {
  static const _channel = MethodChannel('music/library');
  static const _key = 'playlists';

  List<Track> tracks = [];
  List<Album> albums = [];
  List<Artist> artists = [];
  List<Folder> folders = [];
  List<Playlist> playlists = [];
  Map<int, Track> _byId = {};
  Future<bool>? _loading;

  Future<bool> load({bool force = false}) {
    if (force) _loading = null;
    return _loading ??= _load().then((ok) {
      if (!ok) _loading = null;
      return ok;
    }, onError: (Object e, StackTrace s) {
      _loading = null;
      Error.throwWithStackTrace(e, s);
    });
  }

  Future<bool> _load() async {
    if (await _channel.invokeMethod<bool>('permission') != true) return false;
    final raw = await _channel.invokeListMethod<Map>('scan') ?? [];
    tracks = sorted(raw.map(Track.fromMap), TrackSort.title);
    _byId = {for (final t in tracks) t.id: t};
    albums = [
      for (final e in _group(tracks, (t) => t.albumId).entries)
        Album(
          e.key,
          e.value.first.album,
          e.value.every((t) => t.artist == e.value.first.artist) ? e.value.first.artist : 'Various artists',
          e.value..sort((a, b) => a.number.compareTo(b.number)),
        )
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    artists = [for (final e in _group(tracks, (t) => t.artist).entries) Artist(e.key, e.value)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    folders = [for (final e in _group(tracks, (t) => t.folderPath).entries) Folder(e.key, e.value)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    playlists = [
      if (saved != null)
        for (final j in jsonDecode(saved) as List) Playlist.fromJson(j as Map<String, dynamic>)
    ];
    notifyListeners();
    return true;
  }

  Map<K, List<Track>> _group<K>(List<Track> source, K Function(Track) key) {
    final map = <K, List<Track>>{};
    for (final t in source) {
      (map[key(t)] ??= []).add(t);
    }
    return map;
  }

  Track? byId(int id) => _byId[id];

  List<Track> playlistTracks(Playlist p) => [
        for (final id in p.trackIds)
          if (_byId[id] case final Track t) t
      ];

  List<Track> sorted(Iterable<Track> source, TrackSort sort, {bool ascending = true}) {
    int compare(Track a, Track b) {
      final result = switch (sort) {
        TrackSort.title => a.titleKey.compareTo(b.titleKey),
        TrackSort.artist => a.artistKey.compareTo(b.artistKey),
        TrackSort.album => a.albumKey.compareTo(b.albumKey),
        TrackSort.dateAdded => a.dateAdded.compareTo(b.dateAdded),
        TrackSort.duration => a.duration.compareTo(b.duration),
      };
      return result != 0 ? result : a.titleKey.compareTo(b.titleKey);
    }

    return source.toList()..sort(ascending ? compare : (a, b) => compare(b, a));
  }

  List<Track> search(String query) {
    final words = query.toLowerCase().split(' ').where((w) => w.isNotEmpty).toList();
    return words.isEmpty ? tracks : tracks.where((t) => words.every(t.searchKey.contains)).toList();
  }

  List<Album> searchAlbums(String query) =>
      albums.where((a) => a.name.toLowerCase().contains(query.trim().toLowerCase())).toList();

  List<Artist> searchArtists(String query) =>
      artists.where((a) => a.name.toLowerCase().contains(query.trim().toLowerCase())).toList();

  Future<Playlist> createPlaylist(String name) async {
    await load();
    final playlist = Playlist('${DateTime.now().microsecondsSinceEpoch}', name, []);
    playlists.add(playlist);
    await _save();
    return playlist;
  }

  Future<void> renamePlaylist(Playlist p, String name) {
    p.name = name;
    return _save();
  }

  Future<void> deletePlaylist(Playlist p) {
    playlists.remove(p);
    return _save();
  }

  Future<void> addToPlaylist(Playlist p, Iterable<Track> added) {
    for (final t in added) {
      if (!p.trackIds.contains(t.id)) p.trackIds.add(t.id);
    }
    return _save();
  }

  Future<void> removeFromPlaylist(Playlist p, Track t) {
    p.trackIds.remove(t.id);
    return _save();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(playlists));
  }
}
