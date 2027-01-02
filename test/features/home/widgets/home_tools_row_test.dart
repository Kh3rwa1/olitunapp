import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itun/features/home/presentation/widgets/home_tools_row.dart';
import 'package:itun/l10n/generated/app_localizations.dart';

void main() {
  for (final (title, path) in [
    ('Wallpaper', '/wallpaper'),
    ('Instant Translate', '/translate'),
    ('AI Voice', '/voice'),
    ('AI Studio', '/studio'),
  ]) {
    testWidgets('$title opens $path on a small phone', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: HomeToolsRow()),
              ),
              GoRoute(
                path: '/:tool',
                builder: (_, s) => Text('opened ${s.uri.path}'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('opened $path'), findsOneWidget);
    });
  }
}
