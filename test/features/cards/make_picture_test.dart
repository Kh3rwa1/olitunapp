import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/core/analytics/analytics_service.dart';
import 'package:itun/core/sharing/growth_share_service.dart';
import 'package:itun/core/theme/olitun_fonts.dart';
import 'package:itun/features/cards/domain/ol_chiki_typing.dart';
import 'package:itun/features/cards/presentation/make_picture_screen.dart';
import 'package:itun/features/cards/presentation/picture_card.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:mocktail/mocktail.dart';

class _Share extends GrowthShareService {
  _Share(this.outcome);

  final ShareOutcome outcome;
  final pictures = <Uint8List>[];
  String? text;

  @override
  Future<ShareOutcome> shareCardImage({
    required Uint8List imageBytes,
    required String filename,
    required String title,
    required String text,
    Rect? shareOrigin,
  }) async {
    pictures.add(imageBytes);
    this.text = text;
    return outcome;
  }
}

class _Analytics extends Mock implements LearningAnalyticsService {}

void main() {
  late _Analytics analytics;

  // Loaded in real time and once: a load that starts inside one widget test
  // never finishes for the next one. Fails if a font is not in the app.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Future.wait(olitunFonts.map((f) => f.load()));
  });

  setUp(() {
    analytics = _Analytics();
    when(
      () => analytics.track(
        any(),
        source: any(named: 'source'),
        metadata: any(named: 'metadata'),
      ),
    ).thenAnswer((_) async {});
  });

  Future<void> open(WidgetTester tester, _Share share) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          learningAnalyticsServiceProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MakePictureScreen(shareService: share),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapShare(WidgetTester tester) async {
    bool ready() =>
        tester.widget<FilledButton>(find.byType(FilledButton)).enabled;
    final canShare = ready();
    await tester.runAsync(() async {
      await tester.tap(find.text('Share picture'));
      await tester.pump();
      // The button is off until the picture is drawn and handed over.
      for (var i = 0; canShare && !ready() && i < 400; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
    });
    await tester.pump();
    expect(ready(), canShare);
  }

  test('keys match the fonts page', () {
    final page = File('web/fonts/typing.js').readAsStringSync();
    final keys = {
      for (final m in RegExp(r"(?:'(\\?[^'])'|\b(\w)): '(.)'").allMatches(page))
        (m[1] ?? m[2])!.replaceFirst(r'\\', r'\').characters.last: m[3]!,
    };
    expect(olChikiKeys, keys);
    expect(toOlChiki('Johar 1|'), 'ᱡᱚᱦᱟᱨ 1᱾');
  });

  test('fonts and colours match the fonts page', () {
    final page = File('web/fonts/posters.js').readAsStringSync();
    final list = jsonDecode(
      RegExp(r'const FONTS = (\[.*?\]);', dotAll: true).firstMatch(page)![1]!,
    );
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    expect(
      [
        for (final f in olitunFonts) [f.name, hex(f.paper), hex(f.ink)],
      ],
      [
        for (final f in list as List) [f['name'], f['paper'], f['ink']],
      ],
    );
    expect(olitunFonts, hasLength(27));
  });

  testWidgets('no font cuts a word in two', (tester) async {
    for (final font in olitunFonts) {
      for (final words in ['johar', 'sagunjiliwelagotela', 'jo TDHMOgjqyz']) {
        final text = toOlChiki(words);
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 328,
                child: PictureCard(text: text, font: font),
              ),
            ),
          ),
        );
        final line = tester.renderObject<RenderParagraph>(
          find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == text,
          ),
        );
        var start = 0;
        for (final word in text.split(' ')) {
          final boxes = line.getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + word.length),
          );
          expect(
            boxes.map((b) => b.top.round()).toSet(),
            hasLength(1),
            reason: '${font.name}: $words',
          );
          start += word.length + 1;
        }
      }
    }
  });

  testWidgets('typed English is shared as an Ol Chiki picture', (tester) async {
    final share = _Share(ShareOutcome.shared);
    await open(tester, share);
    await tester.enterText(find.byType(TextField), 'dulor');
    await tester.pump();
    expect(
      tester.widget<PictureCard>(find.byType(PictureCard)).text,
      toOlChiki('dulor'),
    );

    await tapShare(tester);

    expect(share.text, contains('https://olitun.in'));
    final size = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(share.pictures.single);
      final image = (await codec.getNextFrame()).image;
      return (image.width, image.height);
    });
    expect(size, (1080, 1080));
    final sent = verify(
      () => analytics.track(
        LearningAnalyticsEvents.pictureShared,
        source: any(named: 'source'),
        metadata: captureAny(named: 'metadata'),
      ),
    ).captured.single;
    expect(sent, {'font': olitunFonts.first.name});
  });

  testWidgets('choosing a font changes the picture', (tester) async {
    await open(tester, _Share(ShareOutcome.shared));
    await tester.ensureVisible(find.bySemanticsLabel(olitunFonts[1].name));
    await tester.tap(find.bySemanticsLabel(olitunFonts[1].name));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PictureCard>(find.byType(PictureCard)).font,
      olitunFonts[1],
    );
  });

  testWidgets('styles are in view on a short phone', (tester) async {
    await open(tester, _Share(ShareOutcome.shared));
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.bySemanticsLabel(olitunFonts.first.name)).dy,
      lessThan(tester.getTopLeft(find.byType(FilledButton)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a mouse can reach the last style', (tester) async {
    await open(tester, _Share(ShareOutcome.shared));
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    final last = find.bySemanticsLabel(olitunFonts.last.name);
    for (var i = 0; i < 15 && last.evaluate().isEmpty; i++) {
      await tester.drag(
        find.byType(ListView),
        const Offset(-400, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
    }
    expect(last, findsOneWidget);
  });

  testWidgets('an empty picture cannot be shared', (tester) async {
    final share = _Share(ShareOutcome.shared);
    await open(tester, share);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    await tapShare(tester);
    expect(share.pictures, isEmpty);
  });

  testWidgets('a failed share says so and is not counted', (tester) async {
    await open(tester, _Share(ShareOutcome.failed));
    await tapShare(tester);
    expect(find.textContaining('could not be shared'), findsOneWidget);
    verifyNever(
      () => analytics.track(
        any(),
        source: any(named: 'source'),
        metadata: any(named: 'metadata'),
      ),
    );
  });

  testWidgets('a closed share sheet stays quiet', (tester) async {
    await open(tester, _Share(ShareOutcome.cancelled));
    await tapShare(tester);
    expect(find.byType(SnackBar), findsNothing);
  });
}
