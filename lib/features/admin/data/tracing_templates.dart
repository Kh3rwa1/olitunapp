import 'dart:ui';

import 'package:itun/shared/models/content_item.dart';
import 'package:itun/features/lessons/data/ol_chiki_strokes.dart';

/// Predefined stroke templates for Ol Chiki letters and numerals.
/// Programmatically built from ol_chiki_strokes.dart.
final Map<String, TracingConfig> tracingTemplates = _buildTracingTemplates();

Map<String, TracingConfig> _buildTracingTemplates() {
  final Map<String, TracingConfig> map = {};

  for (final entry in olChikiStrokes.entries) {
    final glyph = entry.key;
    final segments = entry.value;

    // Segments that continue from the previous one are the same pen stroke.
    // Curves become short lines, since a stroke may hold several curves.
    final paths = <List<TracingPoint>>[];
    Offset? pen;
    for (final segment in segments) {
      final pts = segment.points;
      if (pen != pts.first) {
        paths.add([TracingPoint(x: pts.first.dx, y: pts.first.dy)]);
      }
      final steps = segment.type == 'cubic' ? 3 : 1;
      for (var i = 1; i <= steps; i++) {
        final t = i / steps, u = 1 - t;
        final at = segment.type == 'cubic'
            ? pts[0] * (u * u * u) +
                  pts[1] * (3 * u * u * t) +
                  pts[2] * (3 * u * t * t) +
                  pts[3] * (t * t * t)
            : pts.last;
        paths.last.add(TracingPoint(x: at.dx, y: at.dy));
      }
      pen = pts.last;
    }

    final strokes = [
      for (var i = 0; i < paths.length; i++)
        TracingStroke(
          id: 'stroke_${glyph}_$i',
          order: i,
          path: paths[i],
          hintText: 'Stroke ${i + 1}',
        ),
    ];

    map[glyph] = TracingConfig(glyph: glyph, strokes: strokes);
  }

  return map;
}

/// Generates a default bounding-box stroke path for letters or numerals
/// that do not have refined stroke coordinates predefined.
TracingConfig getFallbackTemplate(String glyph) {
  return TracingConfig(
    glyph: glyph,
    strokes: [
      TracingStroke(
        id: 'stroke_${glyph}_fallback',
        order: 0,
        path: const [
          TracingPoint(x: 0.2, y: 0.2),
          TracingPoint(x: 0.8, y: 0.2),
          TracingPoint(x: 0.8, y: 0.8),
          TracingPoint(x: 0.2, y: 0.8),
          TracingPoint(x: 0.2, y: 0.2),
        ],
        direction: TracingDirection.clockwise,
        hintText: 'Trace the box around the glyph',
      ),
    ],
  );
}
