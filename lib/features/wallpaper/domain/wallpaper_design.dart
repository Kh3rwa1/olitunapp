import '../../../core/theme/olitun_fonts.dart';

/// What moves behind the words. The names are also used by the Android
/// wallpaper service (WallpaperArt.kt).
enum WallpaperScene { petals, stars, waves, rays }

class WallpaperDesign {
  const WallpaperDesign({
    required this.text,
    required this.font,
    required this.scene,
  });

  final String text;
  final OlitunFont font;
  final WallpaperScene scene;

  WallpaperDesign copyWith({
    String? text,
    OlitunFont? font,
    WallpaperScene? scene,
  }) => WallpaperDesign(
    text: text ?? this.text,
    font: font ?? this.font,
    scene: scene ?? this.scene,
  );

  /// What the Android service needs to draw the same wallpaper by itself.
  Map<String, Object> toMap() => {
    'text': text,
    'font': font.asset,
    'paper': font.paper.toARGB32(),
    'ink': font.ink.toARGB32(),
    'scene': scene.name,
  };
}

/// [words] split over the number of lines that allows the largest letters in
/// a box of [width] by [height]. [widthOf] measures a line at font size 1.
({List<String> lines, double size}) fitWords(
  List<String> words, {
  required double width,
  required double height,
  required double maxSize,
  required double Function(String line) widthOf,
}) {
  var best = (lines: <String>[], size: 0.0);
  for (var from = 0; from < words.length; from++) {
    for (var to = from + 1; to <= words.length; to++) {
      final limit = widthOf(words.sublist(from, to).join(' ')) + 1e-6;
      final lines = <String>[];
      for (final word in words) {
        final longer = lines.isEmpty ? word : '${lines.last} $word';
        if (lines.isNotEmpty && widthOf(longer) <= limit) {
          lines.last = longer;
        } else {
          lines.add(word);
        }
      }
      var widest = 0.0;
      for (final line in lines) {
        final w = widthOf(line);
        if (w > widest) widest = w;
      }
      if (widest <= 0) continue;
      var size = width / widest;
      final tall = height / (lines.length * wallpaperLineHeight);
      if (tall < size) size = tall;
      if (maxSize < size) size = maxSize;
      if (size > best.size) best = (lines: lines, size: size);
    }
  }
  return best;
}

const double wallpaperLineHeight = 1.18;
