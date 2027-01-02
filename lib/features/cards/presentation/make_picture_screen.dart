import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../core/sharing/growth_share_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/olitun_fonts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/ol_chiki_typing.dart';
import 'picture_card.dart';

/// Write a name or greeting, choose one of the 27 Olitun fonts, share it.
class MakePictureScreen extends ConsumerStatefulWidget {
  const MakePictureScreen({
    super.key,
    this.shareService = const GrowthShareService(),
  });

  final GrowthShareService shareService;

  @override
  ConsumerState<MakePictureScreen> createState() => _MakePictureScreenState();
}

class _MakePictureScreenState extends ConsumerState<MakePictureScreen> {
  final _words = TextEditingController(text: 'ᱡᱚᱦᱟᱨ');
  final _picture = GlobalKey();
  final _styles = ScrollController();
  OlitunFont _font = olitunFonts.first;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _words.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _words.dispose();
    _styles.dispose();
    super.dispose();
  }

  Future<void> _share(BuildContext buttonContext) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final button = buttonContext.findRenderObject()! as RenderBox;
    final origin = button.localToGlobal(Offset.zero) & button.size;
    FocusScope.of(context).unfocus();
    setState(() => _sharing = true);
    final font = _font;
    var outcome = ShareOutcome.failed;
    try {
      await font.load();
      await WidgetsBinding.instance.endOfFrame;
      final width = _picture.currentContext!.size!.width;
      final bytes = await widget.shareService.captureWidgetToImage(
        _picture,
        pixelRatio: 1080 / width,
      );
      if (bytes != null) {
        outcome = await widget.shareService.shareCardImage(
          imageBytes: bytes,
          filename: 'olitun-${font.name.toLowerCase()}.png',
          title: 'Olitun',
          text: l10n.makePictureMessage('https://olitun.in'),
          shareOrigin: origin,
        );
      }
    } catch (_) {
      outcome = ShareOutcome.failed;
    }
    if (!mounted) return;
    setState(() => _sharing = false);
    if (outcome == ShareOutcome.shared) {
      unawaited(
        ref
            .read(learningAnalyticsServiceProvider)
            .track(
              LearningAnalyticsEvents.pictureShared,
              source: 'make_picture',
              metadata: {'font': font.name},
            ),
      );
    } else if (outcome != ShareOutcome.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.makePictureFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = _words.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.makePictureTitle)),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: Builder(
                builder: (buttonContext) => FilledButton.icon(
                  onPressed: text.isEmpty || _sharing
                      ? null
                      : () => _share(buttonContext),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.elevatedButtonFg,
                  ),
                  icon: const Icon(Icons.share_rounded, size: 20),
                  label: Text(l10n.makePictureShare),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _words,
                        maxLength: 40,
                        // Suggestions would fight the letter-by-letter change.
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        inputFormatters: const [OlChikiTypingFormatter()],
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontFamilyFallback: ['OlChiki'],
                          fontSize: 20,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.makePictureInput,
                          helperText: l10n.makePictureHint,
                          helperMaxLines: 2,
                          helperStyle: const TextStyle(
                            fontFamily: 'Inter',
                            fontFamilyFallback: ['OlChiki'],
                          ),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: _words.clear,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).clearButtonTooltip,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Small enough that the styles below it stay in view.
                      Center(
                        child: SizedBox(
                          width: MediaQuery.sizeOf(context).height * 0.4,
                          child: RepaintBoundary(
                            key: _picture,
                            // Built again once the font is there, so the words
                            // are measured in it and not in the fallback.
                            child: FutureBuilder(
                              key: ValueKey(_font.name),
                              future: _font.load(),
                              builder: (_, _) =>
                                  PictureCard(text: text, font: _font),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.makePictureFont,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // A mouse cannot drag a row by default, so on a computer most
                // styles would be out of reach.
                ScrollConfiguration(
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                  child: Scrollbar(
                    controller: _styles,
                    thumbVisibility: MediaQuery.sizeOf(context).width >= 600,
                    child: SizedBox(
                      height: 104,
                      child: ListView.separated(
                        controller: _styles,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        itemCount: olitunFonts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => _FontTile(
                          font: olitunFonts[i],
                          selected: olitunFonts[i] == _font,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _font = olitunFonts[i]);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FontTile extends StatelessWidget {
  const _FontTile({
    required this.font,
    required this.selected,
    required this.onTap,
  });

  final OlitunFont font;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: font.name,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 92,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              width: 3,
              color: selected ? scheme.onSurface : Colors.transparent,
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: font.paper,
              borderRadius: BorderRadius.circular(10),
            ),
            child: FutureBuilder(
              future: font.load(),
              builder: (_, _) => Text(
                'ᱚᱞ',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: font.family,
                  fontFamilyFallback: const ['OlChiki'],
                  fontSize: 32,
                  color: font.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
