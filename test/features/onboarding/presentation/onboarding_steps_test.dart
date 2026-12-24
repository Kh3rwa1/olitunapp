import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:itun/core/analytics/analytics_service.dart';
import 'package:itun/core/auth/auth_providers.dart';
import 'package:itun/core/auth/auth_repository.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/features/onboarding/presentation/onboarding_screen.dart';
import 'package:itun/features/onboarding/providers/onboarding_provider.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/shared/providers/local_settings_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository authRepository;
  late SharedPreferences prefs;
  late List<String> events;
  late ProviderContainer container;

  setUp(() {
    events = [];
    authRepository = _MockAuthRepository();
    when(
      () => authRepository.isLoggedIn(),
    ).thenAnswer((_) async => right(false));
  });

  Future<void> pumpOnboarding(
    WidgetTester tester, {
    Locale phone = const Locale('en'),
    Size size = const Size(1080, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(authRepository),
        deviceLocaleProvider.overrideWithValue(phone),
        learningAnalyticsServiceProvider.overrideWithValue(
          LearningAnalyticsService(
            prefs: prefs,
            remoteWriter: (_, payload) async =>
                events.add(payload['eventName'] as String),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/onboarding',
            routes: [
              GoRoute(
                path: '/onboarding',
                builder: (_, _) => const OnboardingScreen(),
              ),
              GoRoute(path: '/', builder: (_, _) => const Text('Home')),
            ],
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  FilledButton startButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Start Learning'));

  testWidgets('one language choice is all it takes to start', (tester) async {
    await pumpOnboarding(tester);

    expect(startButton(tester).onPressed, isNull, reason: 'nothing chosen');
    await tester.tap(find.text('বাংলা'));
    await tester.pump();
    await tester.tap(find.text('Start Learning'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(prefs.getBool('show_onboarding'), isFalse);
    expect(prefs.getString('teaching_language'), 'bn');
    expect(prefs.getString('app_language'), 'bn');
    expect(prefs.getString('selected_target_language'), 'sat');
    expect(container.read(openFirstLessonProvider), isTrue);
    expect(
      events,
      containsAllInOrder(['onboarding_viewed', 'onboarding_completed']),
    );
  });

  testWidgets('pre-selects the phone language, but never assumes English', (
    tester,
  ) async {
    await pumpOnboarding(tester, phone: const Locale('hi', 'IN'));
    expect(startButton(tester).onPressed, isNotNull);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(1280, 800)]) {
    testWidgets('fits a ${size.width.toInt()}px screen', (tester) async {
      await pumpOnboarding(tester, size: size);
      expect(tester.takeException(), isNull);
      final button = tester.getRect(find.byType(FilledButton));
      expect(button.bottom, lessThanOrEqualTo(size.height));
      expect(button.width, lessThanOrEqualTo(560));
    });
  }
}
