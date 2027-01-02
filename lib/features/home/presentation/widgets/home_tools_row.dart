import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// All tools in one quiet row, so the learning cards stay the loudest thing
/// on Home.
class HomeToolsRow extends StatelessWidget {
  const HomeToolsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, title, accent, path) in [
          (
            Icons.wallpaper_rounded,
            l10n.wallpaperTitle,
            AppColors.accentTerracotta,
            '/wallpaper',
          ),
          (
            Icons.translate_rounded,
            l10n.instantTranslate,
            AppColors.indigoVivid,
            '/translate',
          ),
          (
            Icons.mic_rounded,
            l10n.aiVoiceTitle,
            AppColors.accentPurple,
            '/voice',
          ),
          (
            Icons.graphic_eq_rounded,
            l10n.aiStudioTitle,
            AppColors.emeraldTeal,
            '/studio',
          ),
        ])
          Expanded(
            child: PressableScale(
              semanticLabel: title,
              onTap: () => context.push(path),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        icon,
                        color: isDark
                            ? Color.lerp(accent, Colors.white, 0.35)
                            : accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.webInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
