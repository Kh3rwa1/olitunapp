import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/core/analytics/analytics_service.dart';
import 'package:itun/core/sharing/growth_share_service.dart';
import 'package:itun/core/theme/olitun_fonts.dart';
import 'package:itun/features/wallpaper/data/wallpaper_setter.dart';
import 'package:itun/features/wallpaper/domain/ol_chiki_typing.dart';
import 'package:itun/features/wallpaper/domain/wallpaper_design.dart';
import 'package:itun/features/wallpaper/presentation/wallpaper_art.dart';
import 'package:itun/features/wallpaper/presentation/wallpaper_preview.dart';
import 'package:itun/features/wallpaper/presentation/wallpaper_screen.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/main.dart';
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

class _Setter extends WallpaperSetter {
  _Setter({this.supported = true, this.result = LiveResult.changed});

  @override
  final bool supported;
  final LiveResult? result;
  final designs = <WallpaperDesign>[];
  final pictures = <Uint8List>[];

  @override
  Future<LiveResult> setLive(WallpaperDesign design) async {
    designs.add(design);
    return result ?? (throw PlatformException(code: 'broken'));
  }

  @override
  Future<bool> setStill(Uint8List png) async {
    pictures.add(png);
    return true;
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

  Future<void> open(
    WidgetTester tester, {
    _Setter? setter,
    _Share? share,
    String? text,
    Size size = const Size(360, 740),
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          learningAnalyticsServiceProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            FallbackMaterialLocalizationsDelegate(),
            FallbackCupertinoLocalizationsDelegate(),
            FallbackWidgetsLocalizationsDelegate(),
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: WallpaperScreen(
            initialText: text,
            setter: setter ?? _Setter(),
            shareService: share ?? _Share(ShareOutcome.shared),
          ),
        ),
      ),
    );
    // The preview never stops moving, so pumpAndSettle would never return.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Taps and waits until the picture is drawn and handed over.
  Future<void> press(WidgetTester tester, Finder button) async {
    await tester.runAsync(() async {
      await tester.tap(button);
      await tester.pump();
      bool ready() =>
          tester.widget<FilledButton>(find.byType(FilledButton)).enabled;
      for (var i = 0; !ready() && i < 400; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
      expect(ready(), isTrue);
    });
    await tester.pump(const Duration(seconds: 1));
  }

  Future<(int, int)?> sizeOf(WidgetTester tester, Uint8List png) =>
      tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(png);
        final image = (await codec.getNextFrame()).image;
        return (image.width, image.height);
      });

  WallpaperDesign shown(WidgetTester tester) =>
      tester.widget<WallpaperPreview>(find.byType(WallpaperPreview)).design;

  List<Object?> tracked(String event) => verify(
    () => analytics.track(
      event,
      source: any(named: 'source'),
      metadata: captureAny(named: 'metadata'),
    ),
  ).captured;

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

  group('fitWords', () {
    // Every letter is one wide.
    double widthOf(String line) => line.length.toDouble();
    ({List<String> lines, double size}) fit(String text) => fitWords(
      text.split(' '),
      width: 100,
      height: 100,
      maxSize: 30,
      widthOf: widthOf,
    );

    test('short words share a line, a long one gets its own', () {
      expect(fit('ab').lines, ['ab']);
      expect(fit('ab').size, 30);
      expect(fit('abcdefgh ij klm').lines, ['abcdefgh', 'ij klm']);
    });

    test('never cuts a word and always fits', () {
      for (final text in ['a', 'a b c d e f g h i j', 'abcdefghij' * 4]) {
        final best = fit(text);
        expect(best.lines.join(' '), text);
        for (final line in best.lines) {
          expect(widthOf(line) * best.size, lessThanOrEqualTo(100.001));
        }
        expect(
          best.lines.length * best.size * wallpaperLineHeight,
          lessThanOrEqualTo(100.001),
        );
      }
    });
  });

  test('every font and scene draws any words at any moment', () {
    for (final font in olitunFonts) {
      for (final scene in WallpaperScene.values) {
        for (final text in ['', 'ᱡᱚᱦᱟᱨ', 'ᱫᱩᱞᱳᱨ ᱠᱤᱥᱠᱩ, 1᱾', 'ᱚ' * 40]) {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          final art = WallpaperArt(
            WallpaperDesign(text: text, font: font, scene: scene),
            const Size(360, 780),
          );
          for (final (time, intro) in [(0.0, 0.0), (0.5, 0.8), (16.4, 99.0)]) {
            art.paint(canvas, time, intro);
          }
          art.dispose();
          recorder.endRecording().dispose();
        }
      }
    }
  });

  test('Android draws the same scenes with the same numbers', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/ol/itun/WallpaperArt.kt',
    ).readAsStringSync();
    for (final scene in WallpaperScene.values.skip(1)) {
      expect(kotlin, contains('"${scene.name}" ->'));
    }
    expect(kotlin, contains('LINE_HEIGHT = ${wallpaperLineHeight}f'));
  });

  testWidgets('typed English becomes an Ol Chiki wallpaper', (tester) async {
    final setter = _Setter();
    await open(tester, setter: setter);
    await tester.enterText(find.byType(TextField), 'dulor');
    await tester.pump();
    expect(shown(tester).text, toOlChiki('dulor'));

    await tester.tap(find.text('Water'));
    await tester.pump();
    await press(tester, find.text('Set as wallpaper'));

    expect(setter.designs.single.toMap(), {
      'text': toOlChiki('dulor'),
      'font': 'web/fonts/files/Baha-Regular.ttf',
      'paper': 0xFF135354,
      'ink': 0xFFFCE5AE,
      'scene': 'waves',
    });
    expect(find.text('Your wallpaper has changed.'), findsOneWidget);
    // The learner's words are never recorded.
    expect(tracked(LearningAnalyticsEvents.wallpaperSet), [
      {'font': 'Baha', 'scene': 'waves'},
    ]);
  });

  testWidgets('opening Androids own preview is not counted as set', (
    tester,
  ) async {
    await open(tester, setter: _Setter(result: LiveResult.opened));
    await press(tester, find.text('Set as wallpaper'));
    expect(find.byType(SnackBar), findsNothing);
    expect(tracked(LearningAnalyticsEvents.wallpaperOpened), hasLength(1));
    verifyNever(
      () => analytics.track(
        LearningAnalyticsEvents.wallpaperSet,
        source: any(named: 'source'),
        metadata: any(named: 'metadata'),
      ),
    );
  });

  testWidgets('a phone without moving wallpapers gets a still one', (
    tester,
  ) async {
    final setter = _Setter(result: LiveResult.unavailable);
    await open(tester, setter: setter);
    await press(tester, find.text('Set as wallpaper'));
    expect(await sizeOf(tester, setter.pictures.single), (1080, 2400));
    expect(find.textContaining('a still one was set'), findsOneWidget);
  });

  testWidgets('a broken phone says so and can try again', (tester) async {
    await open(tester, setter: _Setter(result: null));
    await press(tester, find.text('Set as wallpaper'));
    expect(find.textContaining('could not be made'), findsOneWidget);
  });

  testWidgets('a browser shares a still picture and says why', (tester) async {
    final share = _Share(ShareOutcome.shared);
    await open(tester, setter: _Setter(supported: false), share: share);
    expect(find.text('Set as wallpaper'), findsNothing);
    expect(find.textContaining('Android phone'), findsOneWidget);
    await press(tester, find.text('Save or share picture'));
    expect(await sizeOf(tester, share.pictures.single), (1080, 2400));
    expect(share.text, contains('https://olitun.in'));
    expect(tracked(LearningAnalyticsEvents.wallpaperShared), hasLength(1));
  });

  testWidgets('a closed share sheet stays quiet, a failed one does not', (
    tester,
  ) async {
    await open(tester, share: _Share(ShareOutcome.cancelled));
    await press(tester, find.byTooltip('Save or share picture'));
    expect(find.byType(SnackBar), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await open(tester, share: _Share(ShareOutcome.failed));
    await press(tester, find.byTooltip('Save or share picture'));
    expect(find.textContaining('could not be made'), findsOneWidget);
    verifyNever(
      () => analytics.track(
        any(),
        source: any(named: 'source'),
        metadata: any(named: 'metadata'),
      ),
    );
  });

  testWidgets('without words nothing can be set', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
      isFalse,
    );
  });

  testWidgets('starts with the word it was given', (tester) async {
    await open(tester, text: 'ᱫᱟᱜ');
    expect(shown(tester).text, 'ᱫᱟᱜ');
    await tester.pumpWidget(const SizedBox());
    await open(tester, text: 'ᱚ' * 41);
    expect(shown(tester).text, 'ᱡᱚᱦᱟᱨ');
  });

  testWidgets('a tap hides the controls and brings them back', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(180, 120));
    await tester.pump();
    expect(find.byType(TextField), findsNothing);
    await tester.tapAt(const Offset(180, 120));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a mouse can reach the last font', (tester) async {
    await open(tester, size: const Size(1280, 800));
    final last = find.bySemanticsLabel(olitunFonts.last.name);
    for (var i = 0; i < 15 && last.evaluate().isEmpty; i++) {
      await tester.drag(
        find.byType(ListView).last,
        const Offset(-300, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(last);
    await tester.pump();
    expect(shown(tester).font, olitunFonts.last);
  });

  testWidgets('fits small phones, large text and every language', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final supported in [true, false]) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(
          tester,
          size: const Size(320, 568),
          locale: locale,
          setter: _Setter(supported: supported),
        );
        expect(tester.takeException(), isNull, reason: '$locale');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('stands still when animations are off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);
    await tester.pumpAndSettle();
    expect(find.byType(WallpaperPreview), findsOneWidget);
  });
}
