import 'package:flutter/material.dart';
import 'package:itun/core/accessibility/wcag_audit.dart';
import 'package:itun/core/theme/app_colors.dart';

import '../../../../../shared/widgets/eyebrow.dart';
import '../../../../../core/motion/motion.dart';
import '../../../../../l10n/generated/app_localizations.dart';

class CategoryBrowseAllCard extends StatelessWidget {
  final String label;
  final String olChikiLabel;
  final String? scriptFontFamily;
  final String description;
  final VoidCallback onTap;
  final bool isDark;
  final LinearGradient gradient;
  final Color themeColor;

  const CategoryBrowseAllCard({
    super.key,
    required this.label,
    required this.olChikiLabel,
    this.scriptFontFamily,
    required this.description,
    required this.onTap,
    required this.isDark,
    required this.gradient,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    final activeBgColor = isDark
        ? const Color(0xFF0F172A).withValues(alpha: 0.6)
        : Colors.white;
    final activeBorderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.04);

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: activeBgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: activeBorderColor),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: themeColor.withValues(alpha: 0.03),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(
                    AppLocalizations.of(context)!.browseView,
                    color: WcagAudit.readableInk(themeColor, isDark: isDark),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : Colors.black87,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (olChikiLabel.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      olChikiLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        fontFamily: scriptFontFamily ?? 'OlChiki',
                        color: isDark
                            ? Colors.white54
                            : AppColors.textTertiaryLight,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textTertiaryDark
                          : Colors.black54,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: themeColor.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
