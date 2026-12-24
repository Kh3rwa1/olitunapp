import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itun/core/api/edge_json_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:itun/features/auth/presentation/welcome_screen.dart';
import 'package:itun/features/auth/presentation/email_auth_screen.dart';
import 'package:itun/features/home/presentation/home_screen.dart';
import 'package:itun/features/lessons/presentation/lessons_screen.dart';
import 'package:itun/features/legal/presentation/legal_document_screen.dart';
import 'package:itun/l10n/generated/app_localizations.dart';

/// These tests only check that screens render, so they stay offline and use the
/// bundled content. A real request still connecting when a test ends makes
/// dart:io throw "Connection attempt cancelled" and fail the finished test.
List<Override> _overrides(SharedPreferences prefs) => [
  sharedPreferencesProvider.overrideWithValue(prefs),
  edgeHttpClientProvider.overrideWithValue(
    MockClient((_) async => http.Response('offline', 503)),
  ),
];

void main() {
  group('Screen rendering smoke suite (not backend E2E)', () {
    setUpAll(() async {
      try {
        await Hive.initFlutter();
      } catch (_) {}
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'user_name': 'Explorer',
        'user_avatar_emoji': '👶',
        'user_avatar_color': 0,
        'show_onboarding': false,
        'app_language': 'en',
      });
    });

    testWidgets('1. Auth Journey: Welcome -> Email Auth transition', (
      tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final router = GoRouter(
        initialLocation: '/welcome',
        routes: [
          GoRoute(
            path: '/welcome',
            builder: (context, state) => const WelcomeScreen(),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) => const EmailAuthScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(prefs),
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Continue with Email'), findsOneWidget);

      await tester.tap(find.text('Continue with Email'));
      await tester.pumpAndSettle();

      expect(find.byType(EmailAuthScreen), findsOneWidget);
    });

    testWidgets(
      '2. Home screen renders with purchase query parameters (no payment verification)',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation: '/home?purchase_status=success&category_id=cat_123',
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(prefs),
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      '3. Home screen renders with mock local preferences (no restart simulation)',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(prefs),
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      '4. Welcome screen renders (does not exercise account deletion)',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation: '/welcome',
          routes: [
            GoRoute(
              path: '/welcome',
              builder: (context, state) => const WelcomeScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(prefs),
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(WelcomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      '5. Lesson List Journey: Renders lesson navigation screen correctly',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation: '/lessons',
          routes: [
            GoRoute(
              path: '/lessons',
              builder: (context, state) => const LessonsScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(prefs),
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(LessonsScreen), findsOneWidget);
      },
    );

    testWidgets(
      '6. Legal & Privacy Navigation: Renders privacy and terms screens',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation: '/privacy',
          routes: [
            GoRoute(
              path: '/privacy',
              builder: (context, state) =>
                  const LegalDocumentScreen(type: LegalDocumentType.privacy),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(prefs),
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Privacy Policy'), findsOneWidget);
      },
    );

    testWidgets(
      '7. Welcome screen renders with OAuth query parameters (no sanitization assertion)',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final router = GoRouter(
          initialLocation:
              '/welcome?secret=sensitive_oauth_secret_123&code=auth_code_xyz',
          routes: [
            GoRoute(
              path: '/welcome',
              builder: (context, state) => const WelcomeScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(prefs),
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(WelcomeScreen), findsOneWidget);
      },
    );
  });
}
