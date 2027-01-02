import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/olitun_fonts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/wallpaper_design.dart';

/// The words, scenes, fonts and buttons under the wallpaper.
class WallpaperControls extends StatelessWidget {
  const WallpaperControls({
    super.key,
    required this.words,
    required this.maxLength,
    required this.formatter,
    required this.font,
    required this.scene,
    required this.typing,
    required this.canSet,
    required this.busy,
    required this.onFont,
    required this.onScene,
    required this.onSet,
    required this.onShare,
  });

  final TextEditingController words;
  final int maxLength;
  final TextInputFormatter formatter;
  final OlitunFont font;
  final WallpaperScene scene;

  /// The keyboard is open: only the words stay, so the wallpaper is in view.
  final bool typing;
  final bool canSet;
  final bool busy;
  final ValueChanged<OlitunFont> onFont;
  final ValueChanged<WallpaperScene> onScene;
  final VoidCallback onSet;
  final void Function(BuildContext buttonContext) onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final ready = !busy && words.text.trim().isNotEmpty;
    final sceneNames = {
      WallpaperScene.petals: l10n.wallpaperPetals,
      WallpaperScene.stars: l10n.wallpaperStars,
      WallpaperScene.waves: l10n.wallpaperWaves,
      WallpaperScene.rays: l10n.wallpaperRays,
    };
    const buttonSize = Size(52, 52);

    return Material(
      color: scheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: words,
                  maxLength: maxLength,
                  // Suggestions would fight the letter-by-letter change.
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [formatter],
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontFamilyFallback: ['OlChiki'],
                    fontSize: 18,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.wallpaperInput,
                    helperText: l10n.wallpaperHint,
                    helperMaxLines: 2,
                    helperStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontFamilyFallback: ['OlChiki'],
                    ),
                    counterText: '',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: words.clear,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).clearButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ),
              ),
              if (!typing) ...[
                const SizedBox(height: 8),
                _MouseRow(
                  height: 48,
                  itemCount: WallpaperScene.values.length,
                  itemBuilder: (_, i) {
                    final s = WallpaperScene.values[i];
                    return Center(
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(sceneNames[s]!),
                        selected: s == scene,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          onScene(s);
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 4),
                _MouseRow(
                  height: 72,
                  itemCount: olitunFonts.length,
                  // Opens with the chosen font in view.
                  initialOffset: (olitunFonts.indexOf(font) * 80.0 - 120).clamp(
                    0,
                    double.infinity,
                  ),
                  itemBuilder: (_, i) => _FontTile(
                    font: olitunFonts[i],
                    selected: olitunFonts[i] == font,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onFont(olitunFonts[i]);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      if (canSet) ...[
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: ready ? onSet : null,
                            style: FilledButton.styleFrom(
                              minimumSize: buttonSize,
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.elevatedButtonFg,
                            ),
                            icon: const Icon(Icons.wallpaper_rounded, size: 20),
                            label: Text(
                              l10n.wallpaperSet,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Builder(
                          builder: (context) => IconButton.outlined(
                            tooltip: l10n.wallpaperShare,
                            onPressed: ready ? () => onShare(context) : null,
                            style: IconButton.styleFrom(
                              minimumSize: buttonSize,
                            ),
                            icon: const Icon(Icons.share_rounded, size: 20),
                          ),
                        ),
                      ] else
                        Expanded(
                          child: Builder(
                            builder: (context) => FilledButton.icon(
                              onPressed: ready ? () => onShare(context) : null,
                              style: FilledButton.styleFrom(
                                minimumSize: buttonSize,
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.elevatedButtonFg,
                              ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 20,
                              ),
                              label: Text(
                                l10n.wallpaperShare,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!canSet)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      l10n.wallpaperAndroidOnly,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A row that scrolls sideways, also with a mouse, which cannot drag a list
/// by default.
class _MouseRow extends StatefulWidget {
  const _MouseRow({
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
    this.initialOffset = 0,
  });

  final double height;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double initialOffset;

  @override
  State<_MouseRow> createState() => _MouseRowState();
}

class _MouseRowState extends State<_MouseRow> {
  late final _scroll = ScrollController(
    initialScrollOffset: widget.initialOffset,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(
      context,
    ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
    child: SizedBox(
      height: widget.height,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: widget.itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: widget.itemBuilder,
      ),
    ),
  );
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
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: font.name,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            width: 3,
            color: selected
                ? Theme.of(context).colorScheme.onSurface
                : Colors.transparent,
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
                fontSize: 26,
                color: font.ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
