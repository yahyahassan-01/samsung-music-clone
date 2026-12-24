import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../data/artwork.dart';

const _brand = Color(0xFF6C5CE7);

class PaletteColors {
  const PaletteColors(
      this.primary, this.secondary, this.accent, this.backgroundTop, this.backgroundBottom, this.onPrimary);
  final Color primary, secondary, accent, backgroundTop, backgroundBottom, onPrimary;

  factory PaletteColors.from(List<Color> seeds, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    Color tone(Color seed, double lightness) {
      final c = HSLColor.fromColor(seed);
      final s = c.saturation < 0.08 ? c.saturation : c.saturation.clamp(0.35, 0.85);
      return HSLColor.fromAHSL(1, c.hue, s, lightness).toColor();
    }

    final vivid = seeds.reduce(
        (a, b) => HSLColor.fromColor(b).saturation > HSLColor.fromColor(a).saturation ? b : a);
    final primary = tone(vivid, dark ? 0.75 : 0.30);
    return PaletteColors(
      primary,
      tone(seeds[1], dark ? 0.35 : 0.72),
      tone(seeds[2], dark ? 0.72 : 0.32),
      tone(seeds[0], dark ? 0.24 : 0.82),
      tone(seeds[3], dark ? 0.10 : 0.93),
      primary.computeLuminance() > 0.179 ? Colors.black : Colors.white,
    );
  }

  static PaletteColors lerp(PaletteColors a, PaletteColors b, double t) => PaletteColors(
        Color.lerp(a.primary, b.primary, t)!,
        Color.lerp(a.secondary, b.secondary, t)!,
        Color.lerp(a.accent, b.accent, t)!,
        Color.lerp(a.backgroundTop, b.backgroundTop, t)!,
        Color.lerp(a.backgroundBottom, b.backgroundBottom, t)!,
        Color.lerp(a.onPrimary, b.onPrimary, t)!,
      );
}

typedef PalettePair = ({PaletteColors dark, PaletteColors light});

PalettePair _pair(List<Color> found) {
  final seeds = [...found];
  if (seeds.isEmpty) seeds.add(_brand);
  final base = HSLColor.fromColor(seeds.first);
  for (var step = 1; seeds.length < 4; step++) {
    seeds.add(base.withHue((base.hue + step * 30) % 360).toColor());
  }
  return (
    dark: PaletteColors.from(seeds, Brightness.dark),
    light: PaletteColors.from(seeds, Brightness.light),
  );
}

final _fallback = _pair(const []);
final _cache = <int, Future<PalettePair?>>{};

Future<PalettePair?> paletteFor(int albumId, int trackId) => _cache[albumId] ??= _extract(albumId, trackId).then((p) {
      if (p == null) _cache.remove(albumId);
      return p;
    });

Future<PalettePair?> _extract(int albumId, int trackId) async {
  try {
    final data = await ArtworkService.bytes(albumId, trackId, 160);
    if (data == null) return null;
    final codec = await ui.instantiateImageCodec(data, targetWidth: 32, targetHeight: 32);
    final image = (await codec.getNextFrame()).image;
    final raw = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
    codec.dispose();
    final buckets = <int, List<int>>{};
    for (var i = 0; i + 3 < raw.length; i += 4) {
      if (raw[i + 3] < 128) continue;
      final key = (raw[i] >> 4) << 8 | (raw[i + 1] >> 4) << 4 | (raw[i + 2] >> 4);
      final b = buckets[key] ??= [0, 0, 0, 0];
      b[0]++;
      b[1] += raw[i];
      b[2] += raw[i + 1];
      b[3] += raw[i + 2];
    }
    final scored = buckets.values.map((b) {
      final color = Color.fromARGB(255, b[1] ~/ b[0], b[2] ~/ b[0], b[3] ~/ b[0]);
      final hsl = HSLColor.fromColor(color);
      final light = (1.05 - (hsl.lightness - 0.5).abs() * 1.6).clamp(0.1, 1.0);
      return (color: color, rgb: [b[1] ~/ b[0], b[2] ~/ b[0], b[3] ~/ b[0]], score: b[0] * (0.2 + hsl.saturation) * light);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    final picked = <({Color color, List<int> rgb, double score})>[];
    for (final c in scored) {
      final distinct = picked.every((p) {
        var distance = 0;
        for (var i = 0; i < 3; i++) {
          distance += (p.rgb[i] - c.rgb[i]) * (p.rgb[i] - c.rgb[i]);
        }
        return distance > 2304;
      });
      if (distinct) picked.add(c);
      if (picked.length == 6) break;
    }
    return _pair([for (final p in picked) p.color]);
  } catch (_) {
    return null;
  }
}

class _PaletteTween extends Tween<PaletteColors> {
  _PaletteTween(PaletteColors end) : super(end: end);
  @override
  PaletteColors lerp(double t) => PaletteColors.lerp(begin!, end!, t);
}

class PaletteBuilder extends StatefulWidget {
  const PaletteBuilder({super.key, required this.albumId, required this.trackId, required this.builder});
  final int? albumId, trackId;
  final Widget Function(BuildContext, PaletteColors) builder;
  @override
  State<PaletteBuilder> createState() => _PaletteBuilderState();
}

class _PaletteBuilderState extends State<PaletteBuilder> {
  PalettePair pair = _fallback;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(PaletteBuilder old) {
    super.didUpdateWidget(old);
    if (old.albumId != widget.albumId) load();
  }

  Future<void> load() async {
    final album = widget.albumId;
    final track = widget.trackId;
    final next = album == null || track == null ? null : await paletteFor(album, track);
    if (mounted && album == widget.albumId) setState(() => pair = next ?? _fallback);
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<PaletteColors>(
        tween: _PaletteTween(Theme.of(context).brightness == Brightness.dark ? pair.dark : pair.light),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
        builder: (context, colors, _) {
          final base = Theme.of(context).scaffoldBackgroundColor;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: base,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.backgroundTop,
                  Color.alphaBlend(colors.secondary.withAlpha(90), base),
                  colors.backgroundBottom,
                ],
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [base.withAlpha(0), base.withAlpha(150)],
                ),
              ),
              child: widget.builder(context, colors),
            ),
          );
        },
      );
}
