import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'artwork.dart';
import 'models.dart';

final artistImages = ArtistImages();

class ArtistImages extends ChangeNotifier {
  static const _key = 'artist_images';
  Map<String, String> _paths = {};
  int revision = 0;
  late final Future<void> _ready = _load();

  ArtistImages() {
    _ready;
  }

  Future<void> _load() async {
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    if (saved == null) return;
    _paths = Map<String, String>.from(jsonDecode(saved) as Map);
    notifyListeners();
  }

  String? path(String artist) => _paths[artist];

  String _fileKey(String name) {
    var hash = 0xcbf29ce484222325;
    for (final byte in utf8.encode(name)) {
      hash = (hash ^ byte) * 0x100000001b3;
    }
    return hash.toRadixString(16);
  }

  Future<void> pick(String artist) async {
    await _ready;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (picked == null) return;
    final jpeg = await compute(_shrink, await picked.readAsBytes());
    if (jpeg == null) throw const FormatException('Unsupported image');
    final root = await getApplicationDocumentsDirectory();
    final file = File('${root.path}/artists/${_fileKey(artist)}.jpg');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(jpeg, flush: true);
    await FileImage(file).evict();
    _paths[artist] = file.path;
    await _save();
  }

  Future<void> remove(String artist) async {
    await _ready;
    final path = _paths.remove(artist);
    if (path == null) return;
    final file = File(path);
    await FileImage(file).evict();
    if (await file.exists()) await file.delete();
    await _save();
  }

  Future<void> _save() async {
    revision++;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(_key, jsonEncode(_paths));
  }
}

Uint8List? _shrink(Uint8List data) {
  final source = img.decodeImage(data);
  if (source == null) return null;
  var image = img.bakeOrientation(source);
  if (image.width > 512 || image.height > 512) {
    final wide = image.width >= image.height;
    image = img.copyResize(image, width: wide ? 512 : null, height: wide ? null : 512);
  }
  return img.encodeJpg(image, quality: 85);
}

class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar(this.artist, {super.key, required this.size});
  final Artist artist;
  final double size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: artistImages,
        builder: (_, __) {
          final path = artistImages.path(artist.name);
          final track = artist.tracks.first;
          final automatic = Artwork(size: size, albumId: track.albumId, trackId: track.id);
          return ClipOval(
            child: SizedBox.square(
              dimension: size,
              child: path == null
                  ? automatic
                  : Image.file(File(path),
                      key: ValueKey('$path ${artistImages.revision}'),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => automatic),
            ),
          );
        },
      );
}
