import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:itun/core/auth/user_entity.dart';
import 'package:itun/core/storage/cache_service.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/categories/presentation/providers/category_notifier.dart';
import 'package:itun/features/home/presentation/home_screen.dart';
import 'package:itun/features/lessons/presentation/providers/lesson_notifier.dart';
import 'package:itun/features/onboarding/providers/onboarding_provider.dart';
import 'package:itun/features/profile/domain/entities/user_stats_entity.dart';
import 'package:itun/features/profile/presentation/providers/profile_providers.dart';
import 'package:itun/features/quiz/data/quizzes_provider.dart';
import 'package:itun/features/quiz/presentation/providers/mistake_provider.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/shared/models/catalog/category_entity.dart';
import 'package:itun/shared/models/catalog/lesson_entity.dart';
import 'package:itun/shared/providers/providers.dart';
import 'package:itun/shared/widgets/state_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_screen_test.dart'
    show
        MockBannersNotifier,
        MockLessonNotifier,
        MockLettersNotifier,
        MockMistakeNotifier,
        MockNumbersNotifier,
        MockQuizzesNotifier,
        MockSentencesNotifier,
        MockWordsNotifier;

class _Categories extends CategoryNotifier {
  @override
  List<CategoryEntity> build() => const [
    CategoryEntity(id: 'letters', titleOlChiki: 'ᱚ', titleLatin: 'Letters'),
  ];
}

class _Stats extends UserStatsNotifier {
  _Stats(this.completed);
  final Set<String> completed;

  @override
  AsyncValue<UserStatsEntity> build() => AsyncValue.data(
    UserStatsEntity(
      practicedLetters: const {},
      completedLessons: completed,
      quizHistory: const {},
      categoryMastery: const {},
      totalLearningMinutes: 0,
      lastActiveDate: '',
      currentStreak: 0,
      totalStars: 0,
    ),
  );
}

void main() {
  setUpAll(() async {
    Hive.init((await Directory.systemTemp.createTemp('first_run_home_')).path);
    CacheService.resetForTesting();
  });

  Future<ProviderContainer> pumpHome(
    WidgetTester tester, {
    required bool justFinishedSetup,
    Set<String> completed = const {},
    String email = '',
  }) async {
    SharedPreferences.setMockInitialValues({'reduce_visual_effects': true});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(2000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        isAuthenticatedProvider.overrideWith((ref) async => true),
        currentUserProvider.overrideWith(
          (ref) async => UserEntity(id: 'u1', email: email),
        ),
        categoryNotifierProvider.overrideWith(_Categories.new),
        lessonNotifierProvider.overrideWith(MockLessonNotifier.new),
        learnerLessonsProvider.overrideWithValue(
          const AsyncValue.data([
            LessonEntity(
              id: 'first',
              categoryId: 'letters',
              titleOlChiki: 'ᱚ',
              titleLatin: 'Vowels',
            ),
            LessonEntity(
              id: 'second',
              categoryId: 'letters',
              titleOlChiki: 'ᱛ',
              titleLatin: 'Consonants',
              order: 1,
            ),
          ]),
        ),
        for (final kind in ContentKind.values)
          contentListProvider((kind, null)).overrideWith((ref) async => []),
        purchasedCategoriesProvider.overrideWith((ref) async => const {}),
        quizzesProvider.overrideWith(MockQuizzesNotifier.new),
        userStatsProvider.overrideWith(() => _Stats(completed)),
        bannersProvider.overrideWith(MockBannersNotifier.new),
        wordsProvider.overrideWith(MockWordsNotifier.new),
        numbersProvider.overrideWith(MockNumbersNotifier.new),
        sentencesProvider.overrideWith(MockSentencesNotifier.new),
        lettersProvider.overrideWith(MockLettersNotifier.new),
        mistakeProvider.overrideWith(MockMistakeNotifier.new),
        appConnectivityProvider.overrideWith(
          (ref) => Stream.value([ConnectivityResult.wifi]),
        ),
        openFirstLessonProvider.overrideWith((ref) => justFinishedSetup),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: HomeScreen()),
              ),
              GoRoute(
                path: '/lesson/:id/block/:block',
                builder: (_, s) =>
                    Scaffold(body: Text('lesson ${s.pathParameters['id']}')),
              ),
              GoRoute(
                path: '/first-letter/:id',
                builder: (_, s) => Scaffold(
                  body: Text('first letter ${s.pathParameters['id']}'),
                ),
              ),
              GoRoute(
                path: '/login',
                builder: (_, _) => const Scaffold(body: Text('login')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    return container;
  }

  testWidgets('setup leads straight into the first letter, once', (
    tester,
  ) async {
    final container = await pumpHome(tester, justFinishedSetup: true);
    expect(find.text('first letter first'), findsOneWidget);
    expect(container.read(openFirstLessonProvider), isFalse);
  });

  testWidgets('an ordinary launch stays on Home', (tester) async {
    await pumpHome(tester, justFinishedSetup: false);
    expect(find.textContaining('lesson '), findsNothing);
    expect(find.textContaining('first letter '), findsNothing);
  });

  testWidgets('someone with progress is not pushed into a lesson', (
    tester,
  ) async {
    final container = await pumpHome(
      tester,
      justFinishedSetup: true,
      completed: {'first'},
    );
    expect(find.text('lesson second'), findsNothing);
    expect(find.textContaining('first letter '), findsNothing);
    expect(container.read(openFirstLessonProvider), isFalse);
  });

  testWidgets('a guest is offered sign-in to keep their progress', (
    tester,
  ) async {
    await pumpHome(tester, justFinishedSetup: false);
    await tester.tap(find.text('Sign in to save your progress'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('login'), findsOneWidget);
  });

  testWidgets('a real account is not nagged to sign in', (tester) async {
    await pumpHome(tester, justFinishedSetup: false, email: 'a@b.in');
    expect(find.text('Sign in to save your progress'), findsNothing);
  });
}
