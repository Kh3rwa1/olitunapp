import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itun/core/analytics/analytics_service.dart';
import 'package:itun/core/audio/audio_service.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/lessons/presentation/first_letter/first_letter_screen.dart';
import 'package:itun/features/lessons/presentation/practice/practice_guide.dart';
import 'package:itun/features/lessons/presentation/practice/tracing_view.dart';
import 'package:itun/features/profile/domain/entities/user_stats_entity.dart';
import 'package:itun/features/profile/presentation/providers/profile_providers.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/main.dart';
import 'package:itun/shared/models/content/letter_model.dart';
import 'package:itun/shared/providers/providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Audio extends Mock implements AudioService {
  _Audio({this.fails = false});
  final bool fails;
  final played = <String>[];

  @override
  Future<void> playUrl(String url) async {
    played.add(url);
    if (fails) throw Exception('no sound');
  }
}

class _Stats extends UserStatsNotifier {
  final practiced = <String>[];
  int stars = 0;

  @override
  AsyncValue<UserStatsEntity> build() => const AsyncValue.loading();

  @override
  Future<void> practiceLetter(String letter, {double? score}) async =>
      practiced.add(letter);

  @override
  Future<void> addStars(int count) async => stars += count;
}

void main() {
  final letters = [
    LetterModel(
      id: 'l_at',
      charOlChiki: 'ᱛ',
      transliterationLatin: 'At (t)',
      order: 1,
    ),
    LetterModel(
      id: 'l_la',
      charOlChiki: 'ᱚ',
      transliterationLatin: 'La (a)',
      audioUrl: 'https://example.com/la.mp3',
    ),
  ];

  Future<(_Audio, _Stats, List<String>)> pump(
    WidgetTester tester, {
    AsyncValue<List<LetterModel>>? content,
    bool audioFails = false,
    Size size = const Size(360, 640),
    double textScale = 1,
    Locale locale = const Locale('en'),
    bool dark = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final audio = _Audio(fails: audioFails);
    final stats = _Stats();
    final steps = <String>[];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/first-letter/:id',
          builder: (_, s) =>
              FirstLetterScreen(lessonId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/lesson/:id/block/:block',
          builder: (_, s) =>
              Scaffold(body: Text('lesson ${s.pathParameters['id']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          learnerLettersProvider.overrideWithValue(
            content ?? AsyncValue.data(letters),
          ),
          audioServiceProvider.overrideWithValue(audio),
          userStatsProvider.overrideWith(() => stats),
          learningAnalyticsServiceProvider.overrideWithValue(
            LearningAnalyticsService(
              prefs: prefs,
              remoteWriter: (_, payload) async {
                if (payload['eventName'] == 'first_letter_step') {
                  steps.add('${payload['metadata']}');
                }
              },
            ),
          ),
        ],
        child: MaterialApp.router(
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
          routerConfig: router,
        ),
      ),
    );
    router.push('/first-letter/vowels');
    // The tracing dot pulses forever, so never pumpAndSettle here.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return (audio, stats, steps);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> trace(WidgetTester tester) async {
    final area = find
        .descendant(
          of: find.byType(TracingView),
          matching: find.byWidgetPredicate(
            (w) => w is GestureDetector && w.onPanStart != null,
          ),
        )
        .first;
    final board = tester.getRect(area);
    for (final metric in buildPracticeGuidePath(
      board.size,
      'ᱚ',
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

  testWidgets('see, hear, trace, answer, celebrate, then the lesson', (
    tester,
  ) async {
    final (audio, stats, steps) = await pump(tester);
    expect(find.text('Your first Ol Chiki letter'), findsOneWidget);
    // First by order, not first in the list.
    expect(find.text('ᱚ'), findsOneWidget);
    expect(audio.played, hasLength(1));

    await tap(tester, find.text('Listen now'));
    expect(audio.played, hasLength(2));

    await tap(tester, find.text('Next'));
    expect(find.text('Trace it with your finger'), findsOneWidget);
    await trace(tester);
    expect(stats.practiced, ['ᱚ']);
    expect(stats.stars, inInclusiveRange(10, 20));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.text('Which letter did you just learn?'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNWidgets(3));

    await tap(tester, find.widgetWithText(OutlinedButton, 'ᱛ'));
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsNothing);

    await tap(tester, find.widgetWithText(OutlinedButton, 'ᱚ'));
    expect(find.text('Nice!'), findsOneWidget);
    await tap(tester, find.text('Next'));

    expect(
      find.text('You learned your first Ol Chiki letter!'),
      findsOneWidget,
    );
    await tap(tester, find.text('Continue Learning'));
    expect(find.text('lesson vowels'), findsOneWidget);
    expect(stats.practiced, ['ᱚ']);

    for (final step in ['meet', 'trace', 'question', 'done']) {
      expect(steps.where((s) => s.contains(step)), hasLength(1));
    }
  });

  testWidgets('tracing can be skipped and then earns nothing', (tester) async {
    final (_, stats, _) = await pump(tester);
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Skip for now'));
    expect(find.text('Which letter did you just learn?'), findsOneWidget);
    expect(stats.practiced, isEmpty);
    expect(stats.stars, 0);
  });

  testWidgets('skipping right after finishing does not jump steps', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, find.text('Next'));
    await trace(tester);
    await tester.tap(find.text('Skip for now'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Which letter did you just learn?'), findsOneWidget);
  });

  testWidgets('leaving mid-celebration is safe and goes Home', (tester) async {
    await pump(tester);
    await tap(tester, find.text('Next'));
    await trace(tester);
    await tester.tap(find.byTooltip('Go back'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, content) in <(String, AsyncValue<List<LetterModel>>)>[
    ('loading', const AsyncValue.loading()),
    ('failed', const AsyncValue.error('offline', StackTrace.empty)),
    ('empty', const AsyncValue.data([])),
  ]) {
    testWidgets('works when letters are $name', (tester) async {
      await pump(tester, content: content);
      expect(find.text('ᱚ'), findsOneWidget);
      expect(find.text('Listen now'), findsNothing);
      await tap(tester, find.text('Next'));
      await tap(tester, find.text('Skip for now'));
      await tap(tester, find.widgetWithText(OutlinedButton, 'ᱚ'));
      await tap(tester, find.text('Next'));
      await tap(tester, find.text('Continue Learning'));
      expect(find.text('lesson vowels'), findsOneWidget);
    });
  }

  testWidgets('broken audio does not break the flow', (tester) async {
    await pump(tester, audioFails: true);
    await tap(tester, find.text('Listen now'));
    await tap(tester, find.text('Next'));
    expect(find.text('Trace it with your finger'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Hindi learner gets tracing hints in Hindi', (tester) async {
    await pump(tester, locale: const Locale('hi'));
    await tap(tester, find.text('आगे'));
    expect(find.textContaining('शुरुआती बिंदु'), findsOneWidget);
    expect(find.textContaining(RegExp('[A-Za-z]{2}')), findsNothing);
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
        // The board must stay big enough to trace on.
        final board = find.descendant(
          of: find.byType(TracingView),
          matching: find.byWidgetPredicate(
            (w) => w is GestureDetector && w.onPanStart != null,
          ),
        );
        expect(tester.getSize(board.first).height, greaterThan(180));
        await tap(tester, find.text(l10n.skipForNow));
        await tap(tester, find.widgetWithText(OutlinedButton, 'ᱚ'));
        await tap(tester, find.text(l10n.nextButton));
        await tap(tester, find.text(l10n.continueLearning));
        expect(tester.takeException(), isNull);
        expect(find.text('lesson vowels'), findsOneWidget);
      });
    }
  }
}
