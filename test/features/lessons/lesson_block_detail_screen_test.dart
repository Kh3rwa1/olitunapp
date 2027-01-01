import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/lessons/presentation/lesson_block_detail_screen.dart';
import 'package:itun/shared/models/catalog/lesson_entity.dart';
import 'package:itun/shared/providers/providers.dart';
import 'package:itun/core/audio/audio_service.dart';
import 'package:itun/features/lessons/presentation/widgets/full_bleed_hero_media.dart';
import 'package:itun/features/lessons/presentation/widgets/lesson_block_detail/lesson_block_top_nav_bar.dart';
import 'package:itun/features/lessons/presentation/widgets/lesson_block_detail/lesson_next_bar.dart';
import 'package:itun/shared/widgets/buttons/pressable_button.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/features/lessons/data/learner_lesson_detail_provider.dart';
import 'package:itun/features/lessons/presentation/providers/lesson_notifier.dart';
import 'package:itun/core/analytics/analytics_service.dart';

/// Concrete overrides are required (not mocktail stubs) because the central
/// PlaybackController subscribes to these streams in its constructor — an
/// unstubbed mocktail getter would throw, and real just_audio streams would
/// leak a periodic position timer into the test binding. Empty streams keep
/// the controller idle until a page change triggers auto-play.
class MockAudioService extends Mock implements AudioService {
  @override
  Future<void> playUrl(String url) async {}

  @override
  Future<bool> tryPlayUrl(
    String url, {
    String title = 'Pronunciation',
    String album = 'Olitun',
    Uri? artUri,
  }) async => true;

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

const svgData =
    '<svg height="100" width="100"><circle cx="50" cy="50" r="40" /></svg>';

class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return FakeHttpClient();
  }
}

class FakeHttpClient implements HttpClient {
  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) =>
      Future.value(FakeHttpClientRequest());
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) =>
      Future.value(FakeHttpClientRequest());

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = FakeHttpHeaders();

  @override
  bool persistentConnection = true;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;

  @override
  void add(List<int> data) {}
  @override
  Future addStream(Stream<List<int>> stream) => Future.value();
  @override
  Future<HttpClientResponse> close() => Future.value(FakeHttpClientResponse());

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.isGetter && invocation.memberName == #done) {
      return Future.value(FakeHttpClientResponse());
    }
    return null;
  }
}

class FakeHttpClientResponse implements HttpClientResponse {
  @override
  final HttpHeaders headers = FakeHttpHeaders();

  @override
  int get statusCode => 200;
  @override
  int get contentLength => svgData.length;
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => true;
  @override
  List<RedirectInfo> get redirects => const [];

  @override
  String get reasonPhrase => 'OK';

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final controller = StreamController<List<int>>();
    controller.add(utf8.encode(svgData));
    controller.close();
    return controller.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeHttpHeaders implements HttpHeaders {
  @override
  List<String>? operator [](String name) => null;
  @override
  String? value(String name) => null;

  @override
  bool chunkedTransferEncoding = false;
  @override
  int contentLength = 0;
  @override
  bool persistentConnection = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late SharedPreferences prefs;

  setUpAll(() async {
    HttpOverrides.global = MockHttpOverrides();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  final mockLessons = [
    const LessonEntity(
      id: 'lesson_1',
      categoryId: 'cat_1',
      titleOlChiki: 'ᱛᱤ',
      titleLatin: 'Ti',
      blocks: [
        LessonBlockEntity(
          type: 'text',
          textOlChiki: 'ᱚ',
          textLatin: 'At',
          audioUrl: 'https://example.com/audio1.mp3',
          data: {'pronunciation': 'at', 'themeColor': '#10B981'},
        ),
        LessonBlockEntity(
          type: 'text',
          textOlChiki: 'ᱛ',
          textLatin: 'Ot',
          audioUrl: 'https://example.com/audio2.mp3',
          data: {'pronunciation': 'ot', 'themeColor': '#14B8A6'},
        ),
      ],
    ),
  ];

  testWidgets('LessonBlockDetailScreen shows loading state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          learnerLessonsProvider.overrideWithValue(const AsyncValue.loading()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonBlockDetailScreen(
            lessonId: 'lesson_1',
            initialBlockIndex: 0,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('LessonBlockDetailScreen shows error state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          learnerLessonsProvider.overrideWithValue(
            const AsyncValue.error('Error loading', StackTrace.empty),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonBlockDetailScreen(
            lessonId: 'lesson_1',
            initialBlockIndex: 0,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Could not load lesson details'), findsOneWidget);
  });

  testWidgets('LessonBlockDetailScreen shows not found state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          learnerLessonsProvider.overrideWithValue(const AsyncValue.data([])),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonBlockDetailScreen(
            lessonId: 'lesson_1',
            initialBlockIndex: 0,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Lesson not found'), findsOneWidget);
  });

  testWidgets(
    'LessonBlockDetailScreen renders content details and page swiping works',
    (tester) async {
      final mockAudioService = MockAudioService();
      final events = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            learnerLessonsProvider.overrideWithValue(
              AsyncValue.data(mockLessons),
            ),
            lessonsByCategoryProvider(
              'cat_1',
            ).overrideWithValue(AsyncValue.data(mockLessons)),
            audioServiceProvider.overrideWithValue(mockAudioService),
            reduceVisualEffectsProvider.overrideWithValue(false),
            learningAnalyticsServiceProvider.overrideWithValue(
              LearningAnalyticsService(
                prefs: prefs,
                remoteWriter: (_, payload) async =>
                    events.add(payload['eventName'] as String),
              ),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LessonBlockDetailScreen(
              lessonId: 'lesson_1',
              initialBlockIndex: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify first page renders details (LISTEN CTA is the single
      // audio affordance; the redundant TAP TO HEAR pill was removed).
      expect(find.text('At'), findsNWidgets(2));
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('TAP TO HEAR'), findsNothing);

      // Slide/Swipe to the second page
      final pageViewFinder = find.byType(PageView);
      expect(pageViewFinder, findsOneWidget);

      await tester.fling(pageViewFinder, const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();

      // Verify second page renders details
      expect(find.text('Ot'), findsNWidgets(2));
      expect(find.text('Listen'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      // Swiping through the lesson does not count as starting it again.
      expect(events.where((e) => e == 'lesson_started'), hasLength(1));
    },
  );

  testWidgets(
    'LessonBlockDetailScreen resolves and renders different media types correctly',
    (tester) async {
      final mockAudioService = MockAudioService();
      final mediaLessons = [
        const LessonEntity(
          id: 'lesson_2',
          categoryId: 'cat_1',
          titleOlChiki: 'ᱛᱤ',
          titleLatin: 'Ti',
          blocks: [
            LessonBlockEntity(
              type: 'image',
              textLatin: 'Image Block',
              imageUrl:
                  'https://example.com/storage/buckets/images/files/img/view',
            ),
            LessonBlockEntity(
              type: 'text',
              textLatin: 'SVG Block',
              imageUrl:
                  'https://example.com/storage/buckets/images/files/svg/view',
              data: {'mediaType': 'svg'},
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            learnerLessonsProvider.overrideWithValue(
              AsyncValue.data(mediaLessons),
            ),
            lessonsByCategoryProvider(
              'cat_1',
            ).overrideWithValue(AsyncValue.data(mediaLessons)),
            audioServiceProvider.overrideWithValue(mockAudioService),
            reduceVisualEffectsProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LessonBlockDetailScreen(
              lessonId: 'lesson_2',
              initialBlockIndex: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify first page renders image visual media details
      expect(find.byType(FullBleedHeroMedia), findsOneWidget);
      expect(find.text('Image Block'), findsNWidgets(3));
      expect(find.text('Listen'), findsOneWidget);

      // Swipe to second page (SVG block)
      final pageViewFinder = find.byType(PageView);
      await tester.fling(pageViewFinder, const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();

      // Verify second page renders SVG visual media details
      expect(find.byType(FullBleedHeroMedia), findsOneWidget);
      expect(find.text('SVG Block'), findsNWidgets(3));
      expect(find.text('Listen'), findsOneWidget);
    },
  );

  testWidgets(
    'Detail trusts the category-scoped ordering over stale unscoped data',
    (tester) async {
      // Reproduces the field bug where the category list showed
      // "Greetings & Basics" unlocked while the detail insisted on
      // completing "Months, Days & Seasons" first: the unscoped learner
      // query can hold a stale ordering while the scoped query (the one
      // the list screen uses) is already fresh.
      final mockAudioService = MockAudioService();
      const staleUnscoped = [
        LessonEntity(
          id: 'lesson_vocab_time',
          categoryId: 'cat_1',
          titleOlChiki: 'ᱛᱤ',
          titleLatin: 'Months, Days & Seasons',
          blocks: [
            LessonBlockEntity(type: 'text', textLatin: 'Months content'),
          ],
        ),
        LessonEntity(
          id: 'lesson_vocab_basics',
          categoryId: 'cat_1',
          titleOlChiki: 'ᱚ',
          titleLatin: 'Greetings & Basics',
          order: 1,
          blocks: [
            LessonBlockEntity(type: 'text', textLatin: 'Greetings basics'),
          ],
        ),
      ];
      const freshScoped = [
        LessonEntity(
          id: 'lesson_vocab_basics',
          categoryId: 'cat_1',
          titleOlChiki: 'ᱚ',
          titleLatin: 'Greetings & Basics',
          blocks: [
            LessonBlockEntity(type: 'text', textLatin: 'Greetings basics'),
          ],
        ),
        LessonEntity(
          id: 'lesson_vocab_time',
          categoryId: 'cat_1',
          titleOlChiki: 'ᱛᱤ',
          titleLatin: 'Months, Days & Seasons',
          order: 1,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            learnerLessonsProvider.overrideWithValue(
              const AsyncValue.data(staleUnscoped),
            ),
            lessonsByCategoryProvider(
              'cat_1',
            ).overrideWithValue(const AsyncValue.data(freshScoped)),
            audioServiceProvider.overrideWithValue(mockAudioService),
            reduceVisualEffectsProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LessonBlockDetailScreen(
              lessonId: 'lesson_vocab_basics',
              initialBlockIndex: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Lesson locked'), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('Greetings basics'), findsWidgets);
    },
  );

  testWidgets(
    'Vocabulary word blocks show both LISTEN and PRACTICE TYPING buttons',
    (tester) async {
      final mockAudioService = MockAudioService();
      const vocabLessons = [
        LessonEntity(
          id: 'lesson_vocab_test',
          categoryId: 'cat_vocab',
          titleOlChiki: 'ᱥᱟᱵᱟᱫᱽ',
          titleLatin: 'Vocabulary',
          blocks: [
            LessonBlockEntity(
              type: 'word',
              textOlChiki: 'ᱫᱟᱜ',
              textLatin: 'Daag',
              audioUrl: 'https://example.com/audio/daag.wav',
              data: {'pronunciation': 'Water', 'themeColor': '#10B981'},
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            learnerLessonsProvider.overrideWithValue(
              const AsyncValue.data(vocabLessons),
            ),
            lessonsByCategoryProvider(
              'cat_vocab',
            ).overrideWithValue(const AsyncValue.data(vocabLessons)),
            audioServiceProvider.overrideWithValue(mockAudioService),
            reduceVisualEffectsProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LessonBlockDetailScreen(
              lessonId: 'lesson_vocab_test',
              initialBlockIndex: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify BOTH LISTEN and PRACTICE TYPING buttons are present
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('PRACTICE TYPING'), findsOneWidget);

      // Verify audio playback can be triggered
      await tester.tap(find.text('Listen'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'LessonBlockDetailScreen navigates blocks with keyboard ArrowRight, ArrowLeft, and Enter',
    (tester) async {
      final mockAudioService = MockAudioService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            learnerLessonsProvider.overrideWithValue(
              AsyncValue.data(mockLessons),
            ),
            lessonsByCategoryProvider(
              'cat_1',
            ).overrideWithValue(AsyncValue.data(mockLessons)),
            audioServiceProvider.overrideWithValue(mockAudioService),
            reduceVisualEffectsProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LessonBlockDetailScreen(
              lessonId: 'lesson_1',
              initialBlockIndex: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Starts at first page ("At")
      expect(find.text('At'), findsNWidgets(2));

      // Press ArrowRight to advance
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();

      // Now at second page ("Ot")
      expect(find.text('Ot'), findsNWidgets(2));

      // Press ArrowLeft to return to first page
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();

      // Back at first page ("At")
      expect(find.text('At'), findsNWidgets(2));

      // Press Enter to advance
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // At second page ("Ot") again
      expect(find.text('Ot'), findsNWidgets(2));

      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'LessonBlockDetailScreen renders hydrated latest blocks from server over listed fallback blocks',
    (tester) async {
      final mockAudioService = MockAudioService();
      const hydratedLesson = LessonEntity(
        id: 'lesson_1',
        categoryId: 'cat_1',
        titleOlChiki: 'ᱥᱟᱱᱛᱟᱲᱤ',
        titleLatin: 'Updated From Admin',
        description: 'Latest blocks edited in admin panel',
        order: 1,
        blocks: [
          LessonBlockEntity(
            type: 'text',
            textOlChiki: 'ᱥᱟᱱᱛᱟᱲᱤ',
            textLatin: 'Admin Fresh Block 1',
            data: {'pronunciation': 'Santari', 'themeColor': '#10B981'},
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            learnerLessonsProvider.overrideWithValue(
              AsyncValue.data(mockLessons),
            ),
            lessonsByCategoryProvider(
              'cat_1',
            ).overrideWithValue(AsyncValue.data(mockLessons)),
            learnerLessonDetailProvider(
              'lesson_1',
            ).overrideWith((ref) async => hydratedLesson),
            audioServiceProvider.overrideWithValue(mockAudioService),
            reduceVisualEffectsProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LessonBlockDetailScreen(
              lessonId: 'lesson_1',
              initialBlockIndex: 0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Must display the fresh block from the server/admin panel, NOT the fallback 'At' block
      expect(find.text('Admin Fresh Block 1'), findsNWidgets(2));
      expect(find.text('At'), findsNothing);
    },
  );

  Future<void> pumpLesson(
    WidgetTester tester, {
    required List<LessonBlockEntity> blocks,
    Size size = const Size(360, 640),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lessons = [
      LessonEntity(
        id: 'lesson_1',
        categoryId: 'cat_1',
        titleOlChiki: 'ᱛᱤ',
        titleLatin: 'Ti',
        blocks: blocks,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          learnerLessonsProvider.overrideWithValue(AsyncValue.data(lessons)),
          lessonsByCategoryProvider(
            'cat_1',
          ).overrideWithValue(AsyncValue.data(lessons)),
          audioServiceProvider.overrideWithValue(MockAudioService()),
          reduceVisualEffectsProvider.overrideWithValue(false),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonBlockDetailScreen(
            lessonId: 'lesson_1',
            initialBlockIndex: 0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const plain = LessonBlockEntity(
    type: 'text',
    textOlChiki: 'ᱚ - ᱚᱞ',
    textLatin: 'A as in Ol',
  );

  testWidgets('a phone has a Next button that reaches the quiz step', (
    tester,
  ) async {
    await pumpLesson(tester, blocks: const [plain, plain]);
    final next = find.text('Next');
    expect(next, findsOneWidget);
    expect(find.byTooltip('Next block (Right arrow / Enter)'), findsNothing);
    final bar = tester.getRect(find.byType(LessonNextBar));
    final button = tester.getRect(find.byType(PrimaryButton));
    expect(button.height, greaterThanOrEqualTo(56));
    // Clear of whatever sits below: the banner ad.
    expect(bar.bottom - button.bottom, greaterThanOrEqualTo(16));

    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    await tester.tap(next);
    await tester.pumpAndSettle();
    // The quiz step has its own buttons.
    expect(find.text('STEP 3 OF 3'), findsOneWidget);
    expect(next, findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide screens keep the side arrows as well', (tester) async {
    await pumpLesson(
      tester,
      blocks: const [plain, plain],
      size: const Size(1280, 800),
    );
    expect(find.text('Next'), findsOneWidget);
    expect(find.byTooltip('Next block (Right arrow / Enter)'), findsOneWidget);
  });

  testWidgets('a lesson that does not end in a quiz offers a way out', (
    tester,
  ) async {
    await pumpLesson(
      tester,
      blocks: const [
        LessonBlockEntity(type: 'quiz', data: {'quizId': 'dynamic_quiz_x'}),
        plain,
      ],
    );
    expect(find.text('Next'), findsNothing);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('FINISH REVIEWING'), findsOneWidget);
  });

  testWidgets('a letter step shows its letter big', (tester) async {
    await pumpLesson(tester, blocks: const [plain]);
    final letter = find.text('ᱚ');
    expect(letter, findsOneWidget);
    expect(tester.getRect(letter).height, greaterThan(60));
  });

  testWidgets('a long title stays clear of the letter and the top bar', (
    tester,
  ) async {
    for (final script in ['ᱚ - ᱚᱞ', 'ᱚᱞ ᱪᱤᱠᱤ ᱯᱟᱲᱦᱟᱣ']) {
      final title = ('A long explanation of this letter ' * 5).trim();
      await pumpLesson(
        tester,
        size: const Size(320, 568),
        blocks: [
          LessonBlockEntity(
            type: 'text',
            textOlChiki: script,
            textLatin: title,
          ),
        ],
      );
      final bar = tester.getRect(find.byType(LessonBlockTopNavBar));
      final text = tester.getRect(find.text(title).first);
      expect(text.top, greaterThanOrEqualTo(bar.bottom));
      if (script.startsWith('ᱚ -')) {
        final letter = tester.getRect(find.text('ᱚ'));
        expect(letter.top, greaterThanOrEqualTo(bar.bottom));
        expect(text.top, greaterThanOrEqualTo(letter.bottom));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a word is not mistaken for its first letter', (tester) async {
    await pumpLesson(
      tester,
      blocks: const [
        LessonBlockEntity(
          type: 'text',
          textOlChiki: 'ᱚᱞ ᱪᱤᱠᱤ ᱯᱟᱲᱦᱟᱣ',
          textLatin: 'Reading',
        ),
      ],
    );
    expect(find.text('ᱚ'), findsNothing);
  });
}
