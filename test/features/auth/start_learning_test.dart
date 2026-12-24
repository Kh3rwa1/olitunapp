import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:itun/core/analytics/analytics_service.dart';
import 'package:itun/core/auth/auth_providers.dart';
import 'package:itun/core/auth/auth_repository.dart';
import 'package:itun/core/auth/user_entity.dart';
import 'package:itun/core/auth/worker_auth.dart';
import 'package:itun/core/error/failures.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/auth/presentation/email_auth_screen.dart';
import 'package:itun/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:itun/features/auth/presentation/widgets/start_learning_button.dart';
import 'package:itun/features/onboarding/presentation/controllers/splash_controller.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _guest = UserEntity(id: 'g1', email: '');

void main() {
  late _MockAuthRepository repo;
  late List<String> events;
  late bool signedIn;

  setUp(() {
    repo = _MockAuthRepository();
    events = [];
    signedIn = false;
    when(repo.isLoggedIn).thenAnswer((_) async => Right(signedIn));
    when(
      repo.getCurrentUser,
    ).thenAnswer((_) async => Right(signedIn ? _guest : null));
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool setupDone = false,
    List<Override> overrides = const [],
  }) async {
    SharedPreferences.setMockInitialValues({'show_onboarding': !setupDone});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(repo),
          learningAnalyticsServiceProvider.overrideWithValue(
            LearningAnalyticsService(
              prefs: prefs,
              remoteWriter: (_, payload) async =>
                  events.add(payload['eventName'] as String),
            ),
          ),
          ...overrides,
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: '/start',
            routes: [
              GoRoute(
                path: '/start',
                builder: (_, _) => Scaffold(body: child),
              ),
              for (final path in ['/', '/onboarding', '/welcome'])
                GoRoute(
                  path: path,
                  builder: (_, _) => Scaffold(body: Text('at $path')),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('one tap starts a guest and goes to setup', (tester) async {
    final gate = Completer<Either<Failure, UserEntity>>();
    when(repo.signInAnonymously).thenAnswer((_) => gate.future);
    await pump(tester, const StartLearningButton());

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    // Visible progress, and a second tap does not create a second guest.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);

    signedIn = true;
    gate.complete(const Right(_guest));
    await tester.pumpAndSettle();
    expect(find.text('at /onboarding'), findsOneWidget);
    verify(repo.signInAnonymously).called(1);
    expect(
      events,
      containsAllInOrder(['welcome_viewed', 'guest_start_tapped']),
    );
  });

  testWidgets('offline, it says so and can be tapped again', (tester) async {
    when(
      repo.signInAnonymously,
    ).thenAnswer((_) async => const Left(ServerFailure(message: 'offline')));
    await pump(tester, const StartLearningButton());

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Start Learning'), findsOneWidget);
    expect(events, contains('guest_start_failed'));
  });

  for (final setupDone in [false, true]) {
    testWidgets('relaunch with setup ${setupDone ? '' : 'un'}finished', (
      tester,
    ) async {
      signedIn = true;
      String? target;
      await pump(
        tester,
        Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () async => target =
                await SplashController.determineInitialLocation(context, ref),
            child: const Text('launch'),
          ),
        ),
        setupDone: setupDone,
      );
      await tester.tap(find.text('launch'));
      await tester.pumpAndSettle();
      expect(target, setupDone ? '/' : '/onboarding');
    });
  }

  for (final guest in [true, false]) {
    testWidgets('sign-in screen ${guest ? 'offers' : 'hides'} Google '
        '(guest: $guest)', (tester) async {
      await pump(
        tester,
        const EmailAuthScreen(),
        overrides: [
          currentUserProvider.overrideWith(
            (ref) async => guest ? _guest : null,
          ),
          signInOptionsProvider.overrideWith(
            (ref) async => WorkerAuthConfig.fallback,
          ),
        ],
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(GoogleSignInButton),
        guest ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
