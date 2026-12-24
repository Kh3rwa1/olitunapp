import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/features/admin/data/tracing_templates.dart';
import 'package:itun/features/lessons/presentation/practice/ol_chiki_glyph_guide.dart';
import 'package:itun/features/lessons/presentation/practice/practice_guide.dart';

const _size = Size(400, 400);

// Same tolerance the tracing screen gives a learner: 9% of the board.
const _tolerance = 36.0;

/// Which pixels of the practice board the real letter covers.
Future<bool Function(Offset)> _glyphInk(String letter) async {
  final recorder = ui.PictureRecorder();
  OlChikiGlyphGuidePainter(
    character: letter,
    fillColor: Colors.black,
    outlineColor: Colors.transparent,
  ).paint(Canvas(recorder), _size);
  final image = await recorder.endRecording().toImage(400, 400);
  final bytes = (await image.toByteData())!;
  return (p) => bytes.getUint8((p.dy.round() * 400 + p.dx.round()) * 4 + 3) > 0;
}

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/OlChiki.ttf').readAsBytesSync();
    await (FontLoader(
      'OlChiki',
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  for (var code = 0x1C50; code <= 0x1C7D; code++) {
    final letter = String.fromCharCode(code);
    testWidgets('$letter strokes trace the real letter', (tester) async {
      await tester.runAsync(() async {
        final isInk = await _glyphInk(letter);
        final guide = samplePath(buildPracticeGuidePath(_size, letter));

        expect(guide.where((p) => !isInk(p)), isEmpty);

        // No part of the letter is left without a stroke.
        final missed = [
          for (var x = 0.0; x < 400; x += 4)
            for (var y = 0.0; y < 400; y += 4)
              if (isInk(Offset(x, y)) &&
                  !guide.any((p) => (p - Offset(x, y)).distance < _tolerance))
                Offset(x, y),
        ];
        expect(missed, isEmpty);

        final score = computeTraceScore(
          guidePoints: guide,
          tracedPoints: guide,
          tolerance: _tolerance,
        );
        expect(score.isComplete, isTrue);

        // The admin tracing templates are built from the same strokes.
        for (final stroke in tracingTemplates[letter]!.strokes) {
          expect(stroke.path.length, greaterThan(1));
          for (final p in stroke.path) {
            expect(isInk(Offset(p.x * 400, p.y * 400)), isTrue);
          }
        }
      });
    });
  }
}
