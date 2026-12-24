import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:itun/core/languages/providers/target_language_provider.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/auth/presentation/controllers/auth_controller.dart';
import 'package:itun/features/onboarding/presentation/onboarding_screen.dart';
import 'package:itun/shared/providers/providers.dart';
import 'package:itun/l10n/generated/app_localizations.dart';

class _DelayedAuthController extends Fake implements AuthController {
  final completion = Completer<void>();
  int calls = 0;

  @override
  Future<void> syncOnboardingPreferences({
    required String targetLanguage,
    required String teachingLanguage,
  }) {
    calls++;
    return completion.future;
  }
}

class _DelayedTargetLanguage extends TargetLanguageNotifier {
  final completion = Completer<void>();

  @override
  Future<void> selectLanguage(String code) => completion.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> flush(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<SharedPreferences> pumpFlow(
    WidgetTester tester,
    _DelayedAuthController auth,
    ValueNotifier<bool> showOnboarding, {
    _DelayedTargetLanguage? targetLanguage,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => ValueListenableBuilder<bool>(
            valueListenable: showOnboarding,
            builder: (context, visible, child) => visible
                ? const OnboardingScreen()
                : const Scaffold(body: Text('Left onboarding')),
          ),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('Home')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          reduceVisualEffectsProvider.overrideWithValue(true),
          authControllerProvider.overrideWithValue(auth),
          if (targetLanguage != null)
            targetLanguageCodeProvider.overrideWith(() => targetLanguage),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await flush(tester);
    await tester.tap(find.text('English'));
    await tester.pump();
    return prefs;
  }

  testWidgets('leaving during remote sync never reads a disposed WidgetRef', (
    tester,
  ) async {
    final auth = _DelayedAuthController();
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final prefs = await pumpFlow(tester, auth, visible);

    await tester.tap(find.text('Start Learning'));
    await flush(tester);
    expect(auth.calls, 1);
    visible.value = false;
    await tester.pump();
    auth.completion.complete();
    await flush(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Left onboarding'), findsOneWidget);
    expect(prefs.getBool('show_onboarding'), isNull);
  });

  testWidgets('leaving during language persistence stops later widget work', (
    tester,
  ) async {
    final auth = _DelayedAuthController();
    final targetLanguage = _DelayedTargetLanguage();
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final prefs = await pumpFlow(
      tester,
      auth,
      visible,
      targetLanguage: targetLanguage,
    );

    await tester.tap(find.text('Start Learning'));
    await tester.pump();
    visible.value = false;
    await tester.pump();
    targetLanguage.completion.complete();
    await flush(tester);

    expect(tester.takeException(), isNull);
    expect(auth.calls, 0);
    expect(prefs.getBool('show_onboarding'), isNull);
  });

  testWidgets('repeated completion taps perform one sync', (tester) async {
    final auth = _DelayedAuthController();
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final prefs = await pumpFlow(tester, auth, visible);

    await tester.tap(find.text('Start Learning'));
    await tester.tap(find.text('Start Learning'), warnIfMissed: false);
    await flush(tester);
    expect(auth.calls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    auth.completion.complete();
    await flush(tester);

    expect(tester.takeException(), isNull);
    expect(auth.calls, 1);
    expect(prefs.getBool('show_onboarding'), isFalse);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a hanging connection cannot trap the learner in setup', (
    tester,
  ) async {
    final auth = _DelayedAuthController(); // never completes
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final prefs = await pumpFlow(tester, auth, visible);

    await tester.tap(find.text('Start Learning'));
    await tester.pump(const Duration(seconds: 5));
    await flush(tester);

    expect(prefs.getBool('show_onboarding'), isFalse);
    expect(find.text('Home'), findsOneWidget);
  });
}
