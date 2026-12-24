import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:itun/features/learn/presentation/screens/content_grid_screen.dart';
import 'package:itun/shared/models/content_item.dart';
import 'package:itun/shared/repositories/content_repository.dart';
import 'package:itun/core/audio/audio_cache_manager.dart';
import 'package:itun/core/audio/audio_service.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/core/auth/auth_providers.dart';
import 'package:itun/l10n/generated/app_localizations.dart';

/// Test double for [AudioService]. Tile playback now routes through the
/// central PlaybackController, which subscribes to the position/duration/
/// processing-state streams in its constructor — overriding them with empty
/// streams avoids just_audio's periodic position timer leaking into the
/// test binding. [tryPlayUrl] records the URL because the controller uses
/// it (not [playUrl]) and surfaces success/failure.
class MockAudioService extends AudioService {
  String? lastPlayedUrl;
  bool didStopAudio = false;

  @override
  Future<bool> tryPlayUrl(
    String url, {
    String title = 'Pronunciation',
    String album = 'Olitun',
    Uri? artUri,
  }) async {
    lastPlayedUrl = url;
    return true;
  }

  @override
  Future<void> playUrl(String url) async {
    lastPlayedUrl = url;
  }

  @override
  Future<void> stop() async {
    didStopAudio = true;
  }

  @override
  Stream<ProcessingState> get processingStateStream => const Stream.empty();

  @override
  Stream<Duration> get positionStream => const Stream.empty();

  @override
  Stream<Duration?> get durationStream => const Stream.empty();

  @override
  Stream<bool> get isPlayingStream => const Stream.empty();
}

class _CountingAudioCacheManager implements AudioCacheManager {
  final calls = <List<String>>[];

  @override
  Future<void> precache(Iterable<String> urls) async => calls.add([...urls]);

  @override
  Future<Uri> getPlayableUri(String url) async => Uri.parse(url);

  @override
  Future<bool> isCached(String url) async => false;

  @override
  Future<void> clearCache() async {}
}

void main() {
  final mockLetterItemWithAudioAndTracing = ContentItem(
    id: 'letter_1',
    kind: ContentKind.letter,
    categoryId: 'alphabets',
    title: 'A',
    olChiki: 'ᱚ',
    audioUrl: 'https://example.com/audio/a.mp3',
    tracing: const TracingConfig(glyph: 'ᱚ', strokes: []),
    blocks: const [],
    updatedAt: DateTime(2026, 5, 25),
  );

  final mockWordItem = ContentItem(
    id: 'word_1',
    kind: ContentKind.letter,
    categoryId: 'alphabets',
    title: 'Mit',
    olChiki: 'ᱢᱤᱫ',
    blocks: const [],
    updatedAt: DateTime(2026, 5, 25),
  );

  final mockLetterItemSilentNoTracing = ContentItem(
    id: 'letter_2',
    kind: ContentKind.letter,
    categoryId: 'alphabets',
    title: 'B',
    olChiki: 'ᱛ',
    blocks: const [],
    updatedAt: DateTime(2026, 5, 25),
  );

  testWidgets('ContentGridScreen shows loading state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(MockAudioService()),
          contentListProvider((
            ContentKind.letter,
            null,
          )).overrideWith((ref) => Completer<List<ContentItem>>().future),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentGridScreen(kind: ContentKind.letter),
        ),
      ),
    );

    expect(find.text('Johar... Loading'), findsOneWidget);
  });

  testWidgets('ContentGridScreen shows empty state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(MockAudioService()),
          contentListProvider((
            ContentKind.letter,
            null,
          )).overrideWith((ref) => []),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentGridScreen(kind: ContentKind.letter),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No items found'), findsOneWidget);
  });

  testWidgets('ContentGridScreen shows error state and supports retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    int callCount = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(MockAudioService()),
          contentListProvider((ContentKind.letter, null)).overrideWith((ref) {
            callCount++;
            if (callCount == 1) {
              throw Exception('Database connection error');
            }
            return [mockLetterItemSilentNoTracing];
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentGridScreen(kind: ContentKind.letter),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.textContaining('Database connection error'), findsOneWidget);

    // Tap retry
    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();

    expect(find.text('B'), findsOneWidget);
    expect(callCount, equals(2));
  });

  testWidgets('ContentGridScreen renders responsive grid columns', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Set screen width to mobile (e.g. 400 width)
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(MockAudioService()),
          contentListProvider((
            ContentKind.letter,
            null,
          )).overrideWith((ref) => [mockLetterItemSilentNoTracing]),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentGridScreen(kind: ContentKind.letter),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final gridView = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, equals(3));

    // Now set screen width to tablet (e.g. 800 width)
    tester.view.physicalSize = const Size(800, 800);
    await tester.pump();
    await tester.pumpAndSettle();

    final gridViewTablet = tester.widget<GridView>(find.byType(GridView));
    final delegateTablet =
        gridViewTablet.gridDelegate
            as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegateTablet.crossAxisCount, equals(4));

    // Now set screen width to desktop (e.g. 1200 width)
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    await tester.pumpAndSettle();

    final gridViewDesktop = tester.widget<GridView>(find.byType(GridView));
    final delegateDesktop =
        gridViewDesktop.gridDelegate
            as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegateDesktop.crossAxisCount, equals(6));
  });

  testWidgets(
    'ContentGridScreen renders 5 columns for numbers on tablet/desktop',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockNumberItem = ContentItem(
        id: 'num_1',
        kind: ContentKind.number,
        categoryId: 'numbers',
        title: 'One',
        olChiki: '᱑',
        blocks: const [],
        updatedAt: DateTime(2026, 5, 25),
      );

      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAuthenticatedProvider.overrideWith((ref) async => false),
            currentUserProvider.overrideWith((ref) async => null),
            audioServiceProvider.overrideWithValue(MockAudioService()),
            contentListProvider((
              ContentKind.number,
              null,
            )).overrideWith((ref) => [mockNumberItem]),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ContentGridScreen(kind: ContentKind.number),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final gridView = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, equals(5));
    },
  );

  testWidgets(
    'ContentGridScreen triggers audio playback and conditional trace icon',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final mockAudio = MockAudioService();

      final router = GoRouter(
        initialLocation: '/grid',
        routes: [
          GoRoute(
            path: '/grid',
            builder: (context, state) =>
                const ContentGridScreen(kind: ContentKind.letter),
          ),
          GoRoute(
            path: '/practice/:char/:name',
            builder: (context, state) {
              return Scaffold(
                body: Text(
                  'Practice char: ${state.pathParameters['char']}, name: ${state.pathParameters['name']}, mode: ${state.uri.queryParameters['mode']}',
                ),
              );
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAuthenticatedProvider.overrideWith((ref) async => false),
            currentUserProvider.overrideWith((ref) async => null),
            audioServiceProvider.overrideWithValue(mockAudio),
            contentListProvider((ContentKind.letter, null)).overrideWith(
              (ref) => [
                mockLetterItemWithAudioAndTracing,
                mockLetterItemSilentNoTracing,
                mockWordItem,
              ],
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify both items render
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);

      // Single letters have strokes to trace, with or without an admin-made
      // tracing config; the word does not.
      // The trace icon uses Icons.gesture_rounded
      expect(find.text('Mit'), findsOneWidget);
      expect(find.byIcon(Icons.gesture_rounded), findsNWidgets(2));

      // Tap tile 2 (silent, no tracing)
      await tester.tap(find.text('B'));
      await tester.pump();

      // Verify no audio played for item 2
      expect(mockAudio.lastPlayedUrl, isNull);

      // Tap tile 1 body (not the trace icon)
      await tester.tap(find.text('A'));
      await tester.pump();

      // Verify audio played
      expect(
        mockAudio.lastPlayedUrl,
        equals('https://example.com/audio/a.mp3'),
      );

      // Reset last played URL
      mockAudio.lastPlayedUrl = null;

      // Tap the trace icon of tile 1
      await tester.tap(find.byIcon(Icons.gesture_rounded).first);
      await tester.pumpAndSettle();

      // Verify navigated to practice screen with correct params
      expect(
        find.textContaining('Practice char: ᱚ, name: A, mode: trace'),
        findsOneWidget,
      );

      // Verify audio did NOT play when tapping the trace icon (HitTestBehavior.opaque nested consumption)
      expect(mockAudio.lastPlayedUrl, isNull);
    },
  );

  testWidgets('ContentGridScreen stops audio when app goes to background', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final mockAudio = MockAudioService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(mockAudio),
          contentListProvider((
            ContentKind.letter,
            null,
          )).overrideWith((ref) => [mockLetterItemWithAudioAndTracing]),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentGridScreen(kind: ContentKind.letter),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap tile 1 to trigger audio
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(mockAudio.lastPlayedUrl, equals('https://example.com/audio/a.mp3'));

    // The central PlaybackController stops any prior clip before playing,
    // so reset the flag — the meaningful assertion is the lifecycle stop below.
    mockAudio.didStopAudio = false;

    // Trigger app backgrounding
    expect(mockAudio.didStopAudio, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    // Verify audio stopped
    expect(mockAudio.didStopAudio, isTrue);
  });

  testWidgets('ContentGridScreen stops audio when screen is popped', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final mockAudio = MockAudioService();

    final router = GoRouter(
      initialLocation: '/other',
      routes: [
        GoRoute(
          path: '/grid',
          builder: (context, state) =>
              const ContentGridScreen(kind: ContentKind.letter),
        ),
        GoRoute(
          path: '/other',
          builder: (context, state) =>
              const Scaffold(body: Text('Other Screen')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(mockAudio),
          contentListProvider((
            ContentKind.letter,
            null,
          )).overrideWith((ref) => [mockLetterItemWithAudioAndTracing]),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Other Screen'), findsOneWidget);

    // Navigate to grid screen
    router.push('/grid');
    await tester.pumpAndSettle();

    // Tap tile 1 to trigger audio
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(mockAudio.lastPlayedUrl, equals('https://example.com/audio/a.mp3'));

    // The central PlaybackController stops any prior clip before playing,
    // so reset the flag — the meaningful assertion is the dispose stop below.
    mockAudio.didStopAudio = false;

    // Verify didStopAudio is false initially
    expect(mockAudio.didStopAudio, isFalse);

    // Pop the screen
    final context = tester.element(find.byType(ContentGridScreen));
    context.pop();
    await tester.pumpAndSettle();

    // Verify screen popped and didStopAudio is true
    expect(mockAudio.didStopAudio, isTrue);
  });

  testWidgets(
    'ContentGridScreen shows Study Cards action button and navigates',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final router = GoRouter(
        initialLocation: '/grid/lesson_123',
        routes: [
          GoRoute(
            path: '/grid/:subcategoryId',
            builder: (context, state) => ContentGridScreen(
              kind: ContentKind.letter,
              subcategoryId: state.pathParameters['subcategoryId'],
            ),
          ),
          GoRoute(
            path: '/lesson/:lessonId',
            builder: (context, state) {
              return Scaffold(
                body: Text(
                  'Lesson Detail: ${state.pathParameters['lessonId']}',
                ),
              );
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAuthenticatedProvider.overrideWith((ref) async => false),
            currentUserProvider.overrideWith((ref) async => null),
            audioServiceProvider.overrideWithValue(MockAudioService()),
            contentListProvider((
              ContentKind.letter,
              'lesson_123',
            )).overrideWith((ref) => [mockLetterItemSilentNoTracing]),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Study Cards button is present
      expect(find.byIcon(Icons.view_carousel_rounded), findsOneWidget);

      // Tap Study Cards button
      await tester.tap(find.byIcon(Icons.view_carousel_rounded));
      await tester.pumpAndSettle();

      // Verify navigation occurred to /lesson/lesson_123
      expect(find.text('Lesson Detail: lesson_123'), findsOneWidget);
    },
  );

  testWidgets(
    'Route /letter/standalone/:subcategoryId successfully mounts ContentGridScreen (Scenario D protection)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final router = GoRouter(
        initialLocation: '/letter/standalone/lesson_123',
        routes: [
          GoRoute(
            path: '/letter/standalone/:subcategoryId',
            builder: (context, state) => ContentGridScreen(
              kind: ContentKind.letter,
              subcategoryId: state.pathParameters['subcategoryId'],
            ),
          ),
          GoRoute(
            path: '/letter/:lessonId/:letterId',
            builder: (context, state) =>
                const Scaffold(body: Text('Interception Target Detail')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAuthenticatedProvider.overrideWith((ref) async => false),
            currentUserProvider.overrideWith((ref) async => null),
            audioServiceProvider.overrideWithValue(MockAudioService()),
            contentListProvider((
              ContentKind.letter,
              'lesson_123',
            )).overrideWith((ref) => [mockLetterItemSilentNoTracing]),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify ContentGridScreen is rendered and NOT Interception Target Detail
      expect(find.byType(ContentGridScreen), findsOneWidget);
      expect(find.text('Interception Target Detail'), findsNothing);
    },
  );

  testWidgets(
    'Route /letter/:lessonId/:letterId successfully bypasses standalone route and mounts detail screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final router = GoRouter(
        initialLocation: '/letter/lesson_123/letter_a',
        routes: [
          GoRoute(
            path: '/letter/standalone/:subcategoryId',
            builder: (context, state) => ContentGridScreen(
              kind: ContentKind.letter,
              subcategoryId: state.pathParameters['subcategoryId'],
            ),
          ),
          GoRoute(
            path: '/letter/:lessonId/:letterId',
            builder: (context, state) => Scaffold(
              body: Text(
                'Detail: ${state.pathParameters['lessonId']} - ${state.pathParameters['letterId']}',
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAuthenticatedProvider.overrideWith((ref) async => false),
            currentUserProvider.overrideWith((ref) async => null),
            audioServiceProvider.overrideWithValue(MockAudioService()),
            contentListProvider((
              ContentKind.letter,
              'lesson_123',
            )).overrideWith((ref) => [mockLetterItemSilentNoTracing]),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify detail screen is rendered and NOT ContentGridScreen
      expect(find.text('Detail: lesson_123 - letter_a'), findsOneWidget);
      expect(find.byType(ContentGridScreen), findsNothing);
    },
  );

  testWidgets('precaches tile audio once per list emission, not per build', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final cache = _CountingAudioCacheManager();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isAuthenticatedProvider.overrideWith((ref) async => false),
          currentUserProvider.overrideWith((ref) async => null),
          audioServiceProvider.overrideWithValue(MockAudioService()),
          audioCacheManagerProvider.overrideWithValue(cache),
          contentListProvider((ContentKind.letter, null)).overrideWith(
            (ref) => [
              mockLetterItemWithAudioAndTracing,
              mockLetterItemSilentNoTracing,
            ],
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ContentGridScreen(kind: ContentKind.letter),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Force extra rebuilds (e.g. MediaQuery change) without new data.
    tester.view.physicalSize = const Size(420, 820);
    await tester.pumpAndSettle();

    expect(cache.calls, [
      ['https://example.com/audio/a.mp3'],
    ]);
  });
}
