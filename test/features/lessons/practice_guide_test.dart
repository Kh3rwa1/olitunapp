import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/features/lessons/presentation/practice/practice_guide.dart';

void main() {
  group('computeTraceScore', () {
    late List<Offset> guidePoints;

    setUp(() {
      final path = Path()
        ..moveTo(10, 10)
        ..lineTo(110, 10);
      guidePoints = samplePath(path, samplesPerMetric: 64);
    });

    test('rewards a precise trace that starts and stays on the guide', () {
      final tracedPoints = <Offset?>[
        for (var i = 0; i < guidePoints.length; i += 2) guidePoints[i],
        guidePoints.last,
        null,
      ];

      final score = computeTraceScore(
        guidePoints: guidePoints,
        tracedPoints: tracedPoints,
        tolerance: 8,
      );

      expect(score.isComplete, isTrue);
      expect(score.overall, greaterThanOrEqualTo(0.86));
      expect(score.coverage, greaterThanOrEqualTo(0.82));
      expect(score.precision, greaterThanOrEqualTo(0.95));
      expect(score.startAccuracy, 1);
    });

    test('rejects off-guide scribbling even with lots of movement', () {
      final tracedPoints = <Offset?>[
        for (var i = 0; i <= 120; i++) Offset(10 + i.toDouble(), 80),
        null,
      ];

      final score = computeTraceScore(
        guidePoints: guidePoints,
        tracedPoints: tracedPoints,
        tolerance: 8,
      );

      expect(score.isComplete, isFalse);
      expect(score.overall, lessThan(0.45));
      expect(score.precision, lessThan(0.2));
    });

    test('penalizes traces that begin far from the start point', () {
      final tracedPoints = <Offset?>[
        for (final point in guidePoints.reversed) point,
        null,
      ];

      final score = computeTraceScore(
        guidePoints: guidePoints,
        tracedPoints: tracedPoints,
        tolerance: 8,
      );

      expect(score.isComplete, isFalse);
      expect(score.startAccuracy, 0);
    });

    test(
      'auto-advances at a 70 percent score with most of the letter traced',
      () {
        const readyScore = TraceScore(
          overall: 0.70,
          coverage: 0.82,
          precision: 0.64,
          startAccuracy: 0.60,
          completion: 0.60,
        );
        const almostReadyScore = TraceScore(
          overall: 0.69,
          coverage: 1,
          precision: 1,
          startAccuracy: 1,
          completion: 1,
        );

        expect(readyScore.shouldAutoAdvance, isTrue);
        expect(almostReadyScore.shouldAutoAdvance, isFalse);
      },
    );
  });

  group('buildPracticeGuidePath', () {
    test('uses authored stroke guides for Ol Chiki and ASCII numerals', () {
      final olChikiPath = buildPracticeGuidePath(const Size.square(200), '᱑');
      final asciiPath = buildPracticeGuidePath(const Size.square(200), '1');

      final olChikiPoints = samplePath(olChikiPath, samplesPerMetric: 64);
      final asciiPoints = samplePath(asciiPath, samplesPerMetric: 64);

      expect(olChikiPoints, isNotEmpty);
      expect(asciiPoints.length, olChikiPoints.length);
      expect(asciiPoints.first, olChikiPoints.first);
    });

    test('normalizes Latin labels and Ol Chiki words to Ol Chiki glyphs', () {
      expect(normalizePracticeCharacter('La'), 'ᱚ');
      expect(normalizePracticeCharacter('Aah'), 'ᱟ');
      expect(normalizePracticeCharacter('t'), 'ᱛ');
      expect(normalizePracticeCharacter('ᱡᱚᱦᱟᱨ'), 'ᱡ');
      expect(normalizePracticeCharacter(Uri.encodeComponent('ᱛ')), 'ᱛ');
      expect(normalizePracticeCharacter('Am (m)'), 'ᱢ');
      expect(normalizePracticeCharacter('At (t)'), 'ᱛ');
    });

    test('has authored guides for common Ol Chiki letters beyond numerals', () {
      for (final character in ['ᱛ', 'ᱞ', 'ᱢ', 'ᱥ', 'ᱦ', 'ᱨ']) {
        final path = buildPracticeGuidePath(const Size.square(200), character);
        final points = samplePath(path, samplesPerMetric: 64);
        expect(points, isNotEmpty, reason: '$character should be traceable');
      }
    });
  });

  test('tracing half a letter neatly does not pass', () {
    final guide = [for (var i = 0; i <= 100; i++) Offset(i * 4.0, 0)];
    TraceScore trace(int points) => computeTraceScore(
      guidePoints: guide,
      tracedPoints: guide.take(points).toList(),
      tolerance: 36,
    );

    final half = trace(51);
    expect(half.overall, greaterThan(TraceScore.autoAdvanceThreshold));
    expect(half.shouldAutoAdvance, isFalse);
    expect(trace(101).shouldAutoAdvance, isTrue);
  });

  group('a line that ignores the letter', () {
    final guide = [for (var i = 0; i <= 100; i++) Offset(i * 4.0, 200)];

    test('is not credited as half right', () {
      final score = computeTraceScore(
        guidePoints: guide,
        tracedPoints: [for (var i = 0; i <= 100; i++) Offset(200, i * 4.0)],
        tolerance: 36,
      );
      expect(score.shown, lessThan(0.1));
    });

    test('scribbling over the whole board does not pass', () {
      final score = computeTraceScore(
        guidePoints: guide,
        tracedPoints: [
          for (var x = 0; x <= 400; x += 20)
            for (var y = 0; y <= 400; y += 10)
              Offset(x.toDouble(), (x ~/ 20).isEven ? y * 1.0 : 400.0 - y),
        ],
        tolerance: 36,
      );
      expect(score.coverage, greaterThan(0.95));
      expect(score.shouldAutoAdvance, isFalse);
    });

    test('a clean trace shows full marks', () {
      final score = computeTraceScore(
        guidePoints: guide,
        tracedPoints: guide,
        tolerance: 36,
      );
      expect(score.shown, 1);
    });
  });
}
