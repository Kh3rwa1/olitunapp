import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/core/ads/widgets/banner_ad_widget.dart';
import 'package:itun/core/audio/audio_service.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/lessons/domain/letter_practice.dart';
import 'package:itun/features/lessons/presentation/lesson_block_detail_screen.dart';
import 'package:itun/features/lessons/presentation/practice/practice_guide.dart';
import 'package:itun/features/lessons/presentation/practice/tracing_view.dart';
import 'package:itun/features/lessons/presentation/providers/lesson_notifier.dart';
import 'package:itun/features/profile/domain/entities/user_stats_entity.dart';
import 'package:itun/features/profile/presentation/providers/profile_providers.dart';
import 'package:itun/features/quiz/domain/lesson_quiz_generator.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/main.dart';
import 'package:itun/shared/models/catalog/lesson_entity.dart';
import 'package:itun/shared/providers/providers.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Audio extends Mock implements AudioService {
  final played = <String>[];
  @override
  Future<void> playUrl(String url) async => played.add(url);
  @override
  Future<bool> tryPlayUrl(
    String url, {
    String title = 'Pronunciation',
    String album = 'Olitun',
    Uri? artUri,
  }) async {
    played.add(url);
    return true;
  }

  @override
  Future<void> stop() async {}
  @override
  Stream<ProcessingState> get processingStateStream => const Stream.empty();
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<bool> get isPlayingStream => const Stream.empty();
  @override
  Stream<void> get webPlaybackEndedStream => const Stream.empty();
}

class _Stats extends UserStatsNotifier {
  final practiced = <String>[];
  @override
  AsyncValue<UserStatsEntity> build() => const AsyncValue.loading();
  @override
  Future<void> practiceLetter(String letter, {double? score}) async =>
      practiced.add(letter);
  @override
  Future<void> addStars(int count) async {}
}

const _intro = LessonBlockEntity(
  type: 'text',
  textOlChiki: 'ᱨᱟᱦᱟ ᱟᱲᱟᱝ ᱫᱚ ᱛᱩᱨᱩᱭ ᱜᱚᱴᱟᱝ ᱢᱮᱱᱟᱜᱼᱟ᱾',
  textLatin: 'Six vowels',
);

LessonBlockEntity _letter(String text) => LessonBlockEntity(
  type: 'text',
  textOlChiki: text,
  textLatin: text.characters.first,
  audioUrl: 'https://example.com/${text.characters.first}.mp3',
);

final _blocks = [
  _intro,
  for (final t in [
    'ᱚ - ᱚᱞ',
    'ᱟ - ᱟᱭᱳ',
    'ᱤ - ᱤᱧ',
    'ᱩ - ᱩᱞ',
    'ᱮ - ᱮᱱᱮᱡ',
    'ᱳ - ᱳᱲᱟᱜ',
  ])
    _letter(t),
];

void main() {
  group('LetterPractice', () {
    test('every vowel is followed by practice, the intro comes last', () {
      final pages = LetterPractice.addTo(_blocks);
      expect(pages, hasLength(13));
      expect(pages.last, _intro);
      for (var i = 0; i < 12; i += 2) {
        final letter = LetterPractice.letterOf(pages[i])!;
        final practice = pages[i + 1];
        expect(practice.type, LetterPractice.blockType);
        expect(practice.textOlChiki, letter);
        expect(practice.audioUrl, pages[i].audioUrl);
        final options = practice.data!['options'] as List;
        expect(options.toSet(), hasLength(3));
        expect(options, contains(letter));
      }
      // Later questions bring back the letters just learned.
      expect(pages[7].data!['options'], ['ᱩ', 'ᱤ', 'ᱟ']);
    });

    test('every letter lesson shipped with the app is recognised', () {
      final lessons =
          jsonDecode(
                File('assets/seed/alphabet_lessons.json').readAsStringSync(),
              )
              as List;
      for (final lesson in lessons.cast<Map<String, dynamic>>()) {
        final raw = lesson['blocks'];
        final blocks = [
          for (final b in (raw is String ? jsonDecode(raw) : raw) as List)
            LessonBlockEntity(
              type: b['type'] as String,
              textOlChiki: b['textOlChiki'] as String?,
            ),
        ];
        final added = LetterPractice.addTo(blocks).length - blocks.length;
        // Six vowels, three groups of eight consonants, then the modifiers,
        // which are not letters anyone can be quizzed on.
        expect(added, switch (lesson['id']) {
          'lesson_alphabet_0' => 6,
          'lesson_alphabet_4' => 0,
          _ => 8,
        }, reason: '${lesson['id']}');
      }
    });

    test('other lessons are left exactly as they are', () {
      for (final blocks in <List<LessonBlockEntity>>[
        [],
        [_intro],
        [_letter('ᱚ'), _letter('ᱟ')],
        [_letter('ᱚᱞ'), _letter('ᱟᱭᱳ'), _letter('ᱤᱧ')],
        [_letter('᱑'), _letter('᱒'), _letter('᱓')],
      ]) {
        expect(identical(LetterPractice.addTo(blocks), blocks), isTrue);
      }
    });

    test('a page an editor adds between letters keeps its place', () {
      const video = LessonBlockEntity(type: 'video');
      final pages = LetterPractice.addTo([
        ..._blocks.take(3),
        video,
        ..._blocks.skip(3),
      ]);
      expect(pages[4], video);
      expect(pages.last, _intro);
    });

    test('pageAfter', () {
      final pages = LetterPractice.addTo(_blocks);
      expect(pages[LetterPractice.pageAfter('ᱚ', pages)], _blocks[2]);
      expect(LetterPractice.pageAfter('ᱛ', pages), 0);
      expect(LetterPractice.pageAfter('ᱚ', _blocks), 0);
    });

    test('the final quiz still asks about the lesson, not the practice', () {
      final quiz = LessonQuizGenerator.generate(
        LessonEntity(
          id: 'v',
          categoryId: 'cat_alphabets',
          titleOlChiki: '',
          titleLatin: '',
          blocks: _blocks,
        ),
      );
      expect(quiz.questions.length, greaterThanOrEqualTo(6));
    });
  });

  Future<(_Audio, _Stats)> pump(
    WidgetTester tester, {
    String? afterLetter,
    Size size = const Size(360, 640),
    double textScale = 1,
    Locale locale = const Locale('en'),
    bool dark = false,
    List<LessonBlockEntity>? blocks,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final audio = _Audio();
    final stats = _Stats();
    final lessons = [
      LessonEntity(
        id: 'vowels',
        categoryId: 'cat_alphabets',
        titleOlChiki: 'ᱨᱟᱦᱟ',
        titleLatin: 'Vowels',
        blocks: blocks ?? _blocks,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          learnerLessonsProvider.overrideWithValue(AsyncValue.data(lessons)),
          lessonsByCategoryProvider(
            'cat_alphabets',
          ).overrideWithValue(AsyncValue.data(lessons)),
          audioServiceProvider.overrideWithValue(audio),
          userStatsProvider.overrideWith(() => stats),
          reduceVisualEffectsProvider.overrideWithValue(true),
        ],
        child: MaterialApp(
          theme: dark ? ThemeData.dark() : null,
          locale: locale,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            FallbackMaterialLocalizationsDelegate(),
            FallbackCupertinoLocalizationsDelegate(),
            FallbackWidgetsLocalizationsDelegate(),
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonBlockDetailScreen(
            lessonId: 'vowels',
            initialBlockIndex: 0,
            afterLetter: afterLetter,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return (audio, stats);
  }

  // The tracing dot pulses forever, so never pumpAndSettle here.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder option(String char) => find.widgetWithText(OutlinedButton, char);

  Future<void> trace(WidgetTester tester, String char) async {
    final board = tester.getRect(
      find
          .descendant(
            of: find.byType(TracingView),
            matching: find.byWidgetPredicate(
              (w) => w is GestureDetector && w.onPanStart != null,
            ),
          )
          .first,
    );
    for (final metric in buildPracticeGuidePath(
      board.size,
      char,
    ).computeMetrics()) {
      final gesture = await tester.startGesture(
        board.topLeft + metric.getTangentForOffset(0)!.position,
      );
      for (var d = 4.0; d < metric.length; d += 4) {
        await gesture.moveTo(
          board.topLeft + metric.getTangentForOffset(d)!.position,
        );
      }
      await gesture.up();
    }
    await tester.pump();
  }

  testWidgets('all six vowels: see, trace, answer, and on to the quiz', (
    tester,
  ) async {
    final (audio, stats) = await pump(tester);
    for (final block in _blocks.skip(1)) {
      final char = LetterPractice.letterOf(block)!;
      expect(find.byType(TracingView), findsNothing);
      await tap(tester, find.text('Next'));

      // A traced line goes sideways; the page must stay put.
      expect(find.byType(TracingView), findsOneWidget, reason: char);
      await trace(tester, char);
      expect(find.byType(TracingView), findsOneWidget, reason: char);
      await settle(tester);
      expect(stats.practiced.last, char);

      expect(find.byType(OutlinedButton), findsNWidgets(3));
      expect(find.text('Next').hitTestable(), findsNothing);
      audio.played.clear();
      await tap(tester, option(char));
      expect(find.text('Nice!'), findsOneWidget);
      expect(audio.played, [block.audioUrl]);
      await tap(tester, find.text('Next'));
    }
    expect(stats.practiced, hasLength(6));
    expect(find.textContaining('ᱨᱟᱦᱟ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wrong answer can be retried, skipping earns nothing', (
    tester,
  ) async {
    final (_, stats) = await pump(tester);
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Skip for now'));
    expect(stats.practiced, isEmpty);
    await tap(tester, option('ᱟ'));
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsNothing);
    expect(find.bySemanticsLabel('Next'), findsNothing);
    final before = tester.getRect(option('ᱚ'));
    await tap(tester, option('ᱚ'));
    expect(find.text('Next').hitTestable(), findsOneWidget);
    expect(tester.getRect(option('ᱚ')), before, reason: 'answers jumped');
  });

  testWidgets('swiping back shows the question as already solved', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Skip for now'));
    await tap(tester, option('ᱚ'));
    await tap(tester, find.text('Next'));
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await settle(tester);
    expect(find.text('Nice!'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('continues after the letter learned in the first lesson', (
    tester,
  ) async {
    await pump(tester, afterLetter: 'ᱚ');
    expect(find.text('ᱟ'), findsWidgets);
    expect(find.textContaining('STEP 3 OF'), findsOneWidget);
  });

  testWidgets('an unknown letter starts at the beginning', (tester) async {
    await pump(tester, afterLetter: 'x');
    expect(find.textContaining('STEP 1 OF'), findsOneWidget);
  });

  testWidgets('no ad next to the tracing board', (tester) async {
    await pump(tester);
    expect(find.byType(BannerAdWidget), findsOneWidget);
    await tap(tester, find.text('Next'));
    expect(find.byType(BannerAdWidget), findsNothing);
  });

  testWidgets('a letter without sound still works', (tester) async {
    await pump(
      tester,
      blocks: [
        for (final c in ['ᱚ', 'ᱟ', 'ᱤ'])
          LessonBlockEntity(type: 'text', textOlChiki: c, textLatin: c),
      ],
    );
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Skip for now'));
    await tap(tester, option('ᱚ'));
    await tap(tester, find.text('Next'));
    expect(tester.takeException(), isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits a small phone in $locale at ${scale}x text', (
        tester,
      ) async {
        await pump(
          tester,
          size: const Size(320, 568),
          locale: locale,
          textScale: scale,
          dark: scale == 2,
        );
        final l10n = lookupAppLocalizations(locale);
        await tap(tester, find.text(l10n.nextButton));
        final board = find.descendant(
          of: find.byType(TracingView),
          matching: find.byWidgetPredicate(
            (w) => w is GestureDetector && w.onPanStart != null,
          ),
        );
        // Big enough to trace on.
        expect(tester.getSize(board.first).height, greaterThan(180));
        await tap(tester, find.text(l10n.skipForNow));
        await tap(tester, option('ᱚ'));
        await tap(tester, find.text(l10n.nextButton));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
