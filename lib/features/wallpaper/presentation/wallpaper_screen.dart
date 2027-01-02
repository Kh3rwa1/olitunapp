import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ads/ad_service.dart';
import '../../../core/analytics/analytics_service.dart';
import '../../../core/sharing/growth_share_service.dart';
import '../../../core/theme/olitun_fonts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/wallpaper_setter.dart';
import '../domain/ol_chiki_typing.dart';
import '../domain/wallpaper_design.dart';
import 'wallpaper_art.dart';
import 'wallpaper_controls.dart';
import 'wallpaper_preview.dart';

/// Write a few words, choose a scene and one of the 27 Olitun fonts, and put
/// it on the phone. The wallpaper fills the screen while it is being made.
class WallpaperScreen extends ConsumerStatefulWidget {
  const WallpaperScreen({
    super.key,
    this.initialText,
    this.setter = const WallpaperSetter(),
    this.shareService = const GrowthShareService(),
  });

  final String? initialText;
  final WallpaperSetter setter;
  final GrowthShareService shareService;

  @override
  ConsumerState<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends ConsumerState<WallpaperScreen> {
  static const _maxLength = 40;

  late final _words = TextEditingController(text: _firstWords());
  final _panel = GlobalKey();
  double _panelHeight = 320;
  OlitunFont _font = olitunFonts.firstWhere((f) => f.name == 'Baha');
  WallpaperScene _scene = WallpaperScene.petals;
  bool _busy = false;
  bool _fullView = false;

  String _firstWords() {
    final given = widget.initialText?.trim() ?? '';
    return given.isEmpty || given.length > _maxLength ? 'ᱡᱚᱦᱟᱨ' : given;
  }

  WallpaperDesign get _design =>
      WallpaperDesign(text: _words.text.trim(), font: _font, scene: _scene);

  @override
  void initState() {
    super.initState();
    _words.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<Uint8List> _picture(WallpaperDesign design) async {
    await design.font.load();
    const size = Size(1080, 2400);
    final recorder = ui.PictureRecorder();
    final art = WallpaperArt(design, size)
      ..paint(Canvas(recorder), stillTime, double.infinity);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    art.dispose();
    picture.dispose();
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<void> _run(Future<String?> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.wallpaperFailed;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    String? message;
    try {
      message = await action();
    } catch (_) {
      message = failed;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
    }
  }

  void _track(String event, WallpaperDesign design) => unawaited(
    ref
        .read(learningAnalyticsServiceProvider)
        .track(
          event,
          source: 'wallpaper',
          metadata: {'font': design.font.name, 'scene': design.scene.name},
        ),
  );

  Future<void> _set() => _run(() async {
    final l10n = AppLocalizations.of(context)!;
    final design = _design;
    // Android's own screen opens; coming back from it must not show an ad.
    AdService.instance.skipNextAppOpen();
    final result = await widget.setter.setLive(design);
    if (result == LiveResult.unavailable &&
        !await widget.setter.setStill(await _picture(design))) {
      return l10n.wallpaperFailed;
    }
    _track(
      result == LiveResult.opened
          ? LearningAnalyticsEvents.wallpaperOpened
          : LearningAnalyticsEvents.wallpaperSet,
      design,
    );
    return switch (result) {
      LiveResult.changed => l10n.wallpaperDone,
      LiveResult.opened => null,
      LiveResult.unavailable => l10n.wallpaperStillOnly,
    };
  });

  Future<void> _share(BuildContext buttonContext) => _run(() async {
    final l10n = AppLocalizations.of(context)!;
    final button = buttonContext.findRenderObject()! as RenderBox;
    final origin = button.localToGlobal(Offset.zero) & button.size;
    final design = _design;
    final outcome = await widget.shareService.shareCardImage(
      imageBytes: await _picture(design),
      filename: 'olitun-${design.font.name.toLowerCase()}.png',
      title: 'Olitun',
      text: l10n.wallpaperMessage('https://olitun.in'),
      shareOrigin: origin,
    );
    switch (outcome) {
      case ShareOutcome.shared:
        _track(LearningAnalyticsEvents.wallpaperShared, design);
        return null;
      case ShareOutcome.cancelled:
        return null;
      case _:
        return l10n.wallpaperFailed;
    }
  });

  void _measurePanel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final height = _panel.currentContext?.size?.height;
      if (height != null && (height - _panelHeight).abs() > 1) {
        setState(() => _panelHeight = height);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final screen = MediaQuery.sizeOf(context);
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final top = MediaQuery.viewPaddingOf(context).top + kToolbarHeight;
    final wide = screen.width >= 600;
    final width = wide
        ? math.min(screen.width, screen.height * 0.52)
        : screen.width;
    // The words sit in the middle of what the panel leaves free.
    final free = screen.height - _panelHeight - insets;
    final centerY = _fullView
        ? 0.45
        : ((top + math.max(free, top)) / 2 / screen.height).clamp(0.12, 0.45);
    final dark = ThemeData.estimateBrightnessForColor(_font.paper);
    _measurePanel();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Center(
          child: SizedBox(
            width: width,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  button: true,
                  label: l10n.wallpaperFullView,
                  child: GestureDetector(
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      setState(() => _fullView = !_fullView);
                    },
                    child: WallpaperPreview(design: _design, centerY: centerY),
                  ),
                ),
                if (!_fullView) ...[
                  Align(
                    alignment: Alignment.topCenter,
                    child: SafeArea(
                      child: Row(
                        children: [
                          BackButton(color: _font.ink),
                          Expanded(
                            child: Text(
                              l10n.wallpaperTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _font.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: insets,
                    child: WallpaperControls(
                      key: _panel,
                      words: _words,
                      maxLength: _maxLength,
                      formatter: const OlChikiTypingFormatter(),
                      font: _font,
                      scene: _scene,
                      typing: insets > 0,
                      canSet: widget.setter.supported,
                      busy: _busy,
                      onFont: (f) => setState(() => _font = f),
                      onScene: (s) => setState(() => _scene = s),
                      onSet: _set,
                      onShare: _share,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
