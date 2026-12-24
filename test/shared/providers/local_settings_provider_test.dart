import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/main.dart';
import 'package:itun/shared/providers/local_settings_provider.dart';
import 'package:itun/shared/utils/localized_content.dart';

void main() {
  group('app language settings', () {
    test('defaults to English and maps Santali to the sat locale', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(appLanguageProvider), 'en');
      expect(appLocaleForLanguage('en').languageCode, 'en');
      expect(appLocaleForLanguage('sat').languageCode, 'sat');
    });

    test(
      'greets a new learner in the phone language, others as before',
      () async {
        Future<String> languageFor(
          String phone, [
          Map<String, Object> saved = const {},
        ]) async {
          SharedPreferences.setMockInitialValues(saved);
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(
                await SharedPreferences.getInstance(),
              ),
              deviceLocaleProvider.overrideWithValue(Locale(phone, 'IN')),
            ],
          );
          addTearDown(container.dispose);
          return container.read(appLanguageProvider);
        }

        expect(await languageFor('bn'), 'bn');
        expect(await languageFor('ta'), 'en', reason: 'not translated');
        expect(await languageFor('bn', {'app_language': 'or'}), 'or');
        expect(await languageFor('bn', {'show_onboarding': false}), 'en');
      },
    );

    testWidgets('persists and publishes selected app language', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: Consumer(
            builder: (context, ref, child) {
              capturedRef = ref;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      updateAppLanguage(capturedRef, 'sat');

      expect(capturedRef.read(appLanguageProvider), 'sat');
      expect(prefs.getString('app_language'), 'sat');
      expect(capturedRef.read(scriptModeProvider), 'olchiki');
      expect(capturedRef.read(effectiveScriptModeProvider), 'olchiki');
    });

    testWidgets('switching back to English restores mixed script display', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'sat',
        'script_mode': 'olchiki',
      });
      final prefs = await SharedPreferences.getInstance();
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: Consumer(
            builder: (context, ref, child) {
              capturedRef = ref;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      updateAppLanguage(capturedRef, 'en');

      expect(capturedRef.read(appLanguageProvider), 'en');
      expect(prefs.getString('app_language'), 'en');
      expect(capturedRef.read(scriptModeProvider), 'both');
      expect(capturedRef.read(effectiveScriptModeProvider), 'both');
    });
  });

  group('last opened lesson setting', () {
    testWidgets('persists and publishes the last opened lesson id', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: Consumer(
            builder: (context, ref, child) {
              capturedRef = ref;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      updateLastOpenedLesson(capturedRef, ' lesson_letters ');

      expect(capturedRef.read(lastOpenedLessonIdProvider), 'lesson_letters');
      expect(prefs.getString('last_opened_lesson_id'), 'lesson_letters');

      clearLastOpenedLesson(capturedRef);

      expect(capturedRef.read(lastOpenedLessonIdProvider), isNull);
      expect(prefs.containsKey('last_opened_lesson_id'), isFalse);
    });
  });

  group('localized content text', () {
    test('uses Ol Chiki as primary text in Ol Chiki mode', () {
      expect(
        primaryLocalizedText(
          olChiki: 'ᱵᱟᱠᱷᱮᱬ',
          latin: 'Bakhed',
          scriptMode: 'olchiki',
        ),
        'ᱵᱟᱠᱷᱮᱬ',
      );
      expect(
        secondaryLocalizedText(
          olChiki: 'ᱵᱟᱠᱷᱮᱬ',
          latin: 'Bakhed',
          scriptMode: 'olchiki',
        ),
        isNull,
      );
    });
  });
}
