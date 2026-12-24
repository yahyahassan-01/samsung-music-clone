import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ArtworkService {
  static const _channel = MethodChannel('music/art');
  static final _cache = <String, Future<Uint8List?>>{};

  static Future<Uint8List?> bytes(int albumId, int trackId, int maxSize) {
    final key = '${albumId}_$maxSize';
    final found = _cache.remove(key) ??
        _channel.invokeMethod<Uint8List>('art', {'albumId': albumId, 'trackId': trackId, 'maxSize': maxSize})
            .catchError((Object _) => null);
    _cache[key] = found;
    if (_cache.length > 150) _cache.remove(_cache.keys.first);
    return found;
  }
}

class ArtProvider extends ImageProvider<ArtProvider> {
  const ArtProvider(this.albumId, this.trackId, this.maxSize);
  final int albumId, trackId, maxSize;

  @override
  Future<ArtProvider> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(ArtProvider key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: 1);

  Future<ui.Codec> _load(ArtProvider key, ImageDecoderCallback decode) async {
    final data = await ArtworkService.bytes(key.albumId, key.trackId, key.maxSize);
    if (data == null) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      throw StateError('No artwork');
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(data),
        getTargetSize: (w, h) => ui.TargetImageSize(width: w > key.maxSize ? key.maxSize : w));
  }

  @override
  bool operator ==(Object other) => other is ArtProvider && other.albumId == albumId && other.maxSize == maxSize;

  @override
  int get hashCode => Object.hash(albumId, maxSize);
}

class Artwork extends StatelessWidget {
  const Artwork({super.key, required this.size, this.albumId, this.trackId});
  final double size;
  final int? albumId, trackId;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
        color: Theme.of(context).colorScheme.primaryContainer, child: Icon(Icons.music_note, size: size / 2));
    return ClipRRect(
      borderRadius: BorderRadius.circular((size / 4).clamp(0, 24).toDouble()),
      child: SizedBox.square(
        dimension: size,
        child: albumId == null || trackId == null
            ? placeholder
            : Image(
                image: ArtProvider(albumId!, trackId!, size <= 64 ? 160 : size <= 200 ? 512 : 1024),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (_, child, frame, __) => frame == null ? placeholder : child,
                errorBuilder: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}
