import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:itun/core/accessibility/wcag_audit.dart';
import 'package:itun/core/theme/app_colors.dart';
import '../../../../../l10n/generated/app_localizations.dart';

/// Circular icon button for the lesson's top bar.
class LessonBlockFloatingButton extends StatelessWidget {
  const LessonBlockFloatingButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      icon: Icon(icon, size: 22),
      tooltip: tooltip,
      onPressed: onPressed,
      padding: const EdgeInsets.all(11),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      style: IconButton.styleFrom(
        foregroundColor: isDark ? Colors.white : AppColors.textPrimaryLight,
        backgroundColor: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : AppColors.lightSurfaceVariant,
      ),
    );
  }
}

/// Top navigation bar with animated step progress, back button, and audio action button.
class LessonBlockTopNavBar extends ConsumerWidget {
  const LessonBlockTopNavBar({
    super.key,
    required this.totalSteps,
    required this.currentStep,
    required this.accentColor,
    required this.isDark,
    required this.hasAudio,
    this.onAudioPressed,
    this.audioKey,
    this.onBackPressed,
    this.backIcon,
    this.fallbackLocation,
  });

  final int totalSteps;
  final int currentStep;
  final Color accentColor;
  final bool isDark;
  final bool hasAudio;
  final VoidCallback? onAudioPressed;
  final ValueKey<String>? audioKey;
  final VoidCallback? onBackPressed;
  final IconData? backIcon;
  final String? fallbackLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = (totalSteps > 0) ? (currentStep + 1) / totalSteps : 0.0;
    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 780 : double.infinity,
        ),
        child: Container(
          margin: EdgeInsets.symmetric(
            horizontal: isDesktop ? 24 : 16,
            vertical: 8,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 16 : 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            // Opaque: lesson text scrolls underneath.
            color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : AppColors.webBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.07),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: -10,
              ),
            ],
          ),
          child: Row(
            children: [
              LessonBlockFloatingButton(
                icon: backIcon ?? Icons.arrow_back_rounded,
                tooltip: 'Go back',
                // Leaving a lesson early is not a completion: no
                // interstitial here (completion flows show their own).
                onPressed:
                    onBackPressed ??
                    () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(fallbackLocation ?? '/');
                      }
                    },
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.stepOfTotal(currentStep + 1, totalSteps),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: isDark
                                  ? Colors.white60
                                  : AppColors.webSlate,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(progress * 100).round()}%',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: WcagAudit.readableInk(
                              accentColor,
                              isDark: isDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Stack(
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : const Color(
                                    0xFF0F172A,
                                  ).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              width: constraints.maxWidth * progress,
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    accentColor.withValues(alpha: 0.75),
                                    accentColor,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: accentColor.withValues(alpha: 0.45),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 44,
                height: 44,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: hasAudio && onAudioPressed != null
                      ? LessonBlockFloatingButton(
                          key: audioKey,
                          icon: Icons.volume_up_rounded,
                          tooltip: 'Play audio (Space)',
                          onPressed: onAudioPressed!,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
