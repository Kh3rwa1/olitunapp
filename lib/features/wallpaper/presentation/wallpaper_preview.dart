import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../domain/wallpaper_design.dart';
import 'wallpaper_art.dart';

/// The moving wallpaper. Stands still for people who turned animations off.
class WallpaperPreview extends StatefulWidget {
  const WallpaperPreview({
    super.key,
    required this.design,
    this.centerY = 0.45,
  });

  final WallpaperDesign design;

  /// Where the middle of the words is, as a part of the height.
  final double centerY;

  @override
  State<WallpaperPreview> createState() => _WallpaperPreviewState();
}

class _WallpaperPreviewState extends State<WallpaperPreview>
    with SingleTickerProviderStateMixin {
  /// The scene starts here, after the first band of light and falling star.
  static const _start = 2.0;

  final _clock = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (t) => _clock.value = t.inMicroseconds / 1e6,
  );
  double _introFrom = 0;
  bool _still = false;
  WallpaperArt? _art;
  Object? _artKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _introFrom = 0;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(WallpaperPreview old) {
    super.didUpdateWidget(old);
    // A new font or scene writes the words again. Typing does not, or every
    // key would restart them.
    if (old.design.font != widget.design.font ||
        old.design.scene != widget.design.scene) {
      _introFrom = _clock.value;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _art?.dispose();
    super.dispose();
  }

  WallpaperArt _artFor(Size size, bool fontReady) {
    final key = (
      widget.design.text,
      widget.design.font,
      widget.design.scene,
      widget.centerY,
      size,
      fontReady,
    );
    if (key != _artKey) {
      _art?.dispose();
      _art = WallpaperArt(widget.design, size, centerY: widget.centerY);
      _artKey = key;
    }
    return _art!;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    // Measured again once the font is there.
    key: ValueKey(widget.design.font.name),
    future: widget.design.font.load(),
    builder: (_, font) => LayoutBuilder(
      builder: (_, box) => RepaintBoundary(
        child: CustomPaint(
          size: box.biggest,
          painter: _ArtPainter(
            _artFor(box.biggest, font.connectionState == ConnectionState.done),
            _clock,
            () => _still
                ? (time: stillTime, intro: double.infinity)
                : (
                    time: _start + _clock.value,
                    intro: _clock.value - _introFrom,
                  ),
          ),
        ),
      ),
    ),
  );
}

/// A moment without a falling star or a band of light, for a still picture.
const double stillTime = 12;

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art, Listenable clock, this.now) : super(repaint: clock);

  final WallpaperArt art;
  final ({double time, double intro}) Function() now;

  @override
  void paint(Canvas canvas, Size size) {
    final n = now();
    art.paint(canvas, n.time, n.intro);
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}
