import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/features/lessons/data/ol_chiki_strokes.dart';
import 'package:itun/features/lessons/presentation/practice/practice_guide.dart';
import 'package:itun/features/lessons/presentation/practice/stroke_order_view.dart';
import 'package:itun/features/lessons/presentation/practice/tracing_view.dart';
import 'package:itun/l10n/generated/app_localizations.dart';

Future<void> _pump(WidgetTester tester, Size screen, Widget child) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}

/// The drawing area: the largest CustomPaint inside [view].
Rect _board(WidgetTester tester, Type view) => tester.getRect(
  find
      .descendant(of: find.byType(view), matching: find.byType(CustomPaint))
      .first,
);

void main() {
  for (final screen in const [Size(360, 640), Size(412, 800), Size(700, 500)]) {
    testWidgets('board is square and the start dot is on the letter: $screen', (
      tester,
    ) async {
      await _pump(tester, screen, const StrokeOrderView(letterChar: 'ᱧ'));
      final orderBoard = _board(tester, StrokeOrderView);
      expect(orderBoard.width, moreOrLessEquals(orderBoard.height));

      await _pump(tester, screen, const TracingView(letterChar: 'ᱧ'));
      final board = _board(tester, TracingView);
      expect(board.width, moreOrLessEquals(board.height));

      final start = olChikiStrokes['ᱧ']!.first.points.first * board.width;
      final dot = tester.getCenter(find.byIcon(Icons.touch_app_rounded));
      expect((dot - board.topLeft - start).distance, lessThan(3));
    });
  }

  for (final letter in olChikiStrokes.keys) {
    testWidgets('tracing $letter with a finger on a phone completes it', (
      tester,
    ) async {
      double? score;
      await _pump(
        tester,
        const Size(360, 640),
        TracingView(letterChar: letter, onComplete: (s) => score = s),
      );
      final board = _board(tester, TracingView);

      final guide = buildPracticeGuidePath(board.size, letter);
      final strokes = <List<Offset>>[];
      for (final metric in guide.computeMetrics()) {
        final points = [
          for (var d = 0.0; d < metric.length; d += 4)
            metric.getTangentForOffset(d)!.position,
          metric.getTangentForOffset(metric.length)!.position,
        ];
        // The finger only lifts where the next segment starts elsewhere.
        if (strokes.isNotEmpty &&
            (strokes.last.last - points.first).distance < 1) {
          strokes.last.addAll(points);
        } else {
          strokes.add(points);
        }
      }

      for (final stroke in strokes) {
        final finger = await tester.startGesture(board.topLeft + stroke.first);
        for (final point in stroke.skip(1)) {
          await finger.moveTo(board.topLeft + point);
        }
        await finger.up();
      }
      await tester.pump();

      expect(score, isNotNull);
    });
  }
}
