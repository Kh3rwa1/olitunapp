import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/wallpaper_design.dart';

/// Draws the wallpaper at one moment. The Android service draws the same
/// picture with the same numbers in WallpaperArt.kt: change both together.
///
/// Sizes are in units of a phone 360 wide, so every screen looks alike.
class WallpaperArt {
  WallpaperArt(this.design, this.size, {double centerY = 0.45})
    : _u = size.width / 360,
      _cy = size.height * centerY {
    _layOutWords();
  }

  final WallpaperDesign design;
  final Size size;
  final double _u;
  final double _cy;
  final _letters = <({TextPainter painter, double x, double y})>[];

  /// Seconds until every letter is written.
  late final double introSeconds;

  Color get _paper => design.font.paper;
  Color get _ink => design.font.ink;
  bool get _night => _paper.computeLuminance() < _ink.computeLuminance();
  Color _mix(double ink) => Color.lerp(_paper, _ink, ink)!;

  /// A number from 0 to 1 that is always the same for [i] and [k].
  static double _hash(int i, int k) {
    final v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  void dispose() {
    for (final l in _letters) {
      l.painter.dispose();
    }
  }

  // ── Words ──────────────────────────────────────────────────────────────

  TextStyle _style(double size) => TextStyle(
    fontFamily: design.font.family,
    fontFamilyFallback: const ['OlChiki'],
    fontSize: size,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    color: _ink,
  );

  TextPainter _painter(String text, double size) => TextPainter(
    text: TextSpan(text: text, style: _style(size)),
    textDirection: TextDirection.ltr,
  )..layout();

  void _layOutWords() {
    final words = design.text.trim().split(RegExp(r'\s+'));
    final widths = <String, double>{};
    double widthOf(String line) => widths[line] ??= () {
      final p = _painter(line, 100);
      final w = p.width / 100;
      p.dispose();
      return w;
    }();
    final fit = words.first.isEmpty
        ? (lines: <String>[], size: 0.0)
        : fitWords(
            words,
            width: size.width * 0.78,
            height: size.height * 0.34,
            maxSize: size.width * 0.3,
            widthOf: widthOf,
          );
    final high = fit.size * wallpaperLineHeight;
    for (final (i, line) in fit.lines.indexed) {
      final left = (size.width - widthOf(line) * fit.size) / 2;
      final middle = _cy + (i - (fit.lines.length - 1) / 2) * high;
      final letters = line.characters.toList();
      for (var n = 0; n < letters.length; n++) {
        if (letters[n] == ' ') continue;
        final p = _painter(letters[n], fit.size);
        // Measured up to and with this letter, so the font's kerning counts.
        final end = widthOf(letters.take(n + 1).join());
        _letters.add((
          painter: p,
          x: left + (end - widthOf(letters[n])) * fit.size,
          y: middle - p.height / 2,
        ));
      }
    }
    introSeconds = 0.3 + _letters.length * 0.09 + 0.7;
  }

  void _paintWords(Canvas canvas, double time, double intro) {
    if (_letters.isEmpty) return;
    // A band of light crosses the words every eight seconds.
    final sweep = (time % 8) / 1.6;
    final shine = intro >= introSeconds && sweep < 1;
    final all = Offset.zero & size;
    if (shine) canvas.saveLayer(all, Paint());
    for (final (i, l) in _letters.indexed) {
      final k = ((intro - 0.3 - i * 0.09) / 0.7).clamp(0.0, 1.0);
      if (k == 0) continue;
      final ease = 1 - math.pow(1 - k, 3).toDouble();
      final float = math.sin(time * 0.9 + i * 0.7) * 2.2 * _u;
      canvas.save();
      canvas.translate(
        l.x + l.painter.width / 2,
        l.y + l.painter.height / 2 + float + (1 - ease) * 26 * _u,
      );
      canvas.scale(0.7 + 0.3 * ease);
      final at = Offset(-l.painter.width / 2, -l.painter.height / 2);
      if (k < 1) {
        canvas.saveLayer(
          Rect.fromCenter(
            center: Offset.zero,
            width: l.painter.width * 2,
            height: l.painter.height * 2,
          ),
          Paint()..color = Colors.black.withValues(alpha: ease),
        );
        l.painter.paint(canvas, at);
        canvas.restore();
      } else {
        l.painter.paint(canvas, at);
      }
      canvas.restore();
    }
    if (shine) {
      final x = -0.3 * size.width + sweep * 1.6 * size.width;
      final light = Color.lerp(_ink, Colors.white, _night ? 0.85 : 0.3)!;
      canvas.drawRect(
        all,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = ui.Gradient.linear(
            Offset(x - 60 * _u, _cy - 20 * _u),
            Offset(x + 60 * _u, _cy + 20 * _u),
            [light.withValues(alpha: 0), light, light.withValues(alpha: 0)],
            const [0, 0.5, 1],
          ),
      );
      canvas.restore();
    }
  }

  // ── Scenes ─────────────────────────────────────────────────────────────

  /// [time] moves the scene. [intro] is seconds since the phone woke up.
  void paint(Canvas canvas, double time, double intro) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
          Color.lerp(_paper, Colors.white, _night ? 0.06 : 0.35)!,
          _mix(_night ? 0.1 : 0.16),
        ]),
    );
    switch (design.scene) {
      case WallpaperScene.petals:
        _paintPetals(canvas, time);
      case WallpaperScene.stars:
        _paintStars(canvas, time);
      case WallpaperScene.waves:
        _paintWaves(canvas, time, w, h);
      case WallpaperScene.rays:
        _paintRays(canvas, time);
    }
    _paintWords(canvas, time, intro);
    canvas.restore();
  }

  Path _leaf(double length, double width) => Path()
    ..moveTo(0, 0)
    ..cubicTo(length * 0.3, -width, length * 0.8, -width * 0.8, length, 0)
    ..cubicTo(length * 0.8, width * 0.5, length * 0.3, width * 0.7, 0, 0)
    ..close();

  void _paintBranch(Canvas canvas, double time, double phase) {
    final stem = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * _u
      ..strokeCap = StrokeCap.round
      ..color = _ink.withValues(alpha: 0.5);
    // Each piece bends a little more than the one below it, like a real twig.
    for (var j = 0; j < 9; j++) {
      final sway = math.sin(time * 0.7 + phase + j * 0.35) * 0.018;
      canvas.rotate(0.075 + sway);
      canvas.drawLine(Offset.zero, Offset(26 * _u, 0), stem);
      canvas.translate(26 * _u, 0);
      final long = (46 - j * 3.4) * _u;
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.rotate(side * (0.85 - j * 0.03) + sway * 3);
        canvas.drawPath(
          _leaf(long, long * 0.3),
          Paint()..color = _mix(j.isEven == side > 0 ? 0.42 : 0.28),
        );
        canvas.drawLine(
          Offset.zero,
          Offset(long * 0.8, 0),
          Paint()
            ..strokeWidth = 0.8 * _u
            ..color = _mix(0.14),
        );
        canvas.restore();
      }
    }
    canvas.drawCircle(Offset(4 * _u, 0), 5 * _u, Paint()..color = _mix(0.75));
  }

  void _paintPetals(Canvas canvas, double time) {
    final w = size.width, h = size.height;
    for (final (x, y, angle) in [
      (-14.0 * _u, h * 0.98, -1.5),
      // Moves up with the words in the preview, or it would end behind them.
      (w + 14 * _u, _cy - h * 0.43, 1.64),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      _paintBranch(canvas, time, x);
      canvas.restore();
    }
    for (var i = 0; i < 20; i++) {
      final near = _hash(i, 1);
      final long = (9 + near * 13) * _u;
      final fall = _hash(i, 2) + time * (0.018 + near * 0.022);
      final y = (fall - fall.floorToDouble()) * (h + 60 * _u) - 30 * _u;
      final x =
          _hash(i, 3) * w + math.sin(time * 0.6 + _hash(i, 4) * 6.28) * 26 * _u;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(_hash(i, 5) * 6.28 + time * (0.15 + near * 0.3));
      // Turning over while it falls.
      canvas.scale(1, 0.35 + 0.65 * math.cos(time * 0.8 + i).abs());
      canvas.drawPath(
        _leaf(long, long * 0.42),
        Paint()..color = _ink.withValues(alpha: 0.14 + near * 0.3),
      );
      canvas.restore();
    }
  }

  Path _star(double r) => Path()
    ..moveTo(0, -r)
    ..quadraticBezierTo(r * 0.1, -r * 0.1, r, 0)
    ..quadraticBezierTo(r * 0.1, r * 0.1, 0, r)
    ..quadraticBezierTo(-r * 0.1, r * 0.1, -r, 0)
    ..quadraticBezierTo(-r * 0.1, -r * 0.1, 0, -r)
    ..close();

  void _paintHill(
    Canvas canvas,
    double top,
    double rise,
    double phase,
    double ink,
  ) {
    final w = size.width, h = size.height;
    final path = Path()..moveTo(0, h);
    for (var i = 0; i <= 24; i++) {
      final x = i / 24;
      final y =
          math.sin(x * 4.2 + phase) * 0.6 + math.sin(x * 9 + phase * 2) * 0.25;
      path.lineTo(x * w, h * top - y * rise * _u);
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = _mix(ink));
  }

  void _paintStars(Canvas canvas, double time) {
    final w = size.width, h = size.height;
    final moon = Offset(w * 0.5, _cy);
    canvas.drawCircle(
      moon,
      w * 0.62,
      Paint()
        ..shader = ui.Gradient.radial(moon, w * 0.62, [
          _ink.withValues(alpha: 0.2),
          _ink.withValues(alpha: 0),
        ]),
    );
    for (var i = 0; i < 70; i++) {
      final blink = math.sin(time * (0.5 + _hash(i, 3)) + _hash(i, 4) * 6.28);
      canvas.drawCircle(
        Offset(_hash(i, 1) * w, _hash(i, 2) * h * 0.84),
        (0.7 + _hash(i, 5) * 1.3) * _u,
        Paint()..color = _ink.withValues(alpha: 0.18 + 0.5 * blink * blink),
      );
    }
    for (var i = 0; i < 11; i++) {
      final blink = math.sin(time * 0.7 + i * 1.9);
      canvas.save();
      canvas.translate(
        _hash(i, 11) * w,
        // Above and below the words, not behind them.
        (i.isEven ? 0.06 + _hash(i, 12) * 0.2 : 0.62 + _hash(i, 12) * 0.18) * h,
      );
      canvas.drawPath(
        _star((5 + _hash(i, 13) * 8) * _u * (0.65 + 0.35 * blink)),
        Paint()..color = _ink.withValues(alpha: 0.75),
      );
      canvas.restore();
    }
    // One falling star every eleven seconds.
    final shot = (time % 11) / 0.9;
    if (shot < 1) {
      final n = (time / 11).floor();
      final from = Offset((0.1 + _hash(n, 21) * 0.5) * w, h * 0.08);
      final head = from + const Offset(150, 84) * (shot * _u);
      final tail = head - const Offset(75, 42) * (_u * math.min(shot * 2, 1));
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..strokeWidth = 2 * _u
          ..strokeCap = StrokeCap.round
          ..shader = ui.Gradient.linear(tail, head, [
            _ink.withValues(alpha: 0),
            _ink.withValues(alpha: 1 - shot * 0.6),
          ]),
      );
    }
    _paintHill(canvas, 0.86, 34, 0.6, _night ? 0.16 : 0.3);
    _paintHill(canvas, 0.92, 26, 3.1, _night ? 0.26 : 0.5);
  }

  void _paintWaves(Canvas canvas, double time, double w, double h) {
    canvas.drawCircle(
      Offset(w * 0.5, _cy),
      w * 0.38 + math.sin(time * 0.5) * 3 * _u,
      Paint()..color = _mix(0.1),
    );
    canvas.drawCircle(
      Offset(w * 0.5, _cy),
      w * 0.455 + math.sin(time * 0.5 - 0.6) * 4 * _u,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * _u
        ..color = _mix(0.3),
    );
    for (var k = 0; k < 6; k++) {
      final top = h * (0.66 + k * 0.058);
      final path = Path()..moveTo(0, h);
      for (var i = 0; i <= 30; i++) {
        final x = i / 30;
        final y =
            math.sin(x * (5 + k * 0.6) + time * (0.5 + k * 0.08) + k * 1.7) *
                11 +
            math.sin(x * 11 - time * 0.4 + k) * 3.5;
        path.lineTo(x * w, top + y * _u);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = _mix(0.14 + k * 0.1));
    }
  }

  void _paintRays(Canvas canvas, double time) {
    final w = size.width, h = size.height;
    final far = math.sqrt(w * w + h * h);
    canvas.save();
    canvas.translate(w / 2, _cy);
    canvas.save();
    canvas.rotate(time * 0.04);
    final ray = Paint()..color = _mix(_night ? 0.08 : 0.12);
    for (var i = 0; i < 16; i++) {
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(far, -far * 0.0985)
          ..lineTo(far, far * 0.0985)
          ..close(),
        ray,
      );
      canvas.rotate(math.pi / 8);
    }
    canvas.restore();
    // Rings of dots that breathe outward.
    for (var ring = 0; ring < 4; ring++) {
      final r = (172 + ring * 26 + math.sin(time * 1.1 - ring * 0.7) * 5) * _u;
      for (var i = 0; i < 36; i++) {
        final a = i * math.pi / 18 + ring * math.pi / 36 - time * 0.03;
        canvas.drawCircle(
          Offset(math.cos(a) * r, math.sin(a) * r),
          (3.4 - ring * 0.6) * _u,
          Paint()..color = _ink.withValues(alpha: 0.5 - ring * 0.1),
        );
      }
    }
    canvas.restore();
  }
}
