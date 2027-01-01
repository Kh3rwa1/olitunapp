import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/core/accessibility/wcag_audit.dart';
import 'package:itun/core/theme/app_colors.dart';

void main() {
  const accents = [
    AppColors.primary,
    AppColors.primaryDark,
    AppColors.quizBadgeA,
    AppColors.accentCyan,
    AppColors.accentPurple,
    AppColors.error,
    Colors.white,
    Colors.black,
  ];

  for (final accent in accents) {
    test('$accent is readable as text on its own pale tint', () {
      for (final (isDark, surface) in [
        (false, Colors.white),
        (true, const Color(0xFF1E1E1E)),
      ]) {
        final ink = WcagAudit.readableInk(accent, isDark: isDark);
        expect(WcagAudit.passesNormalText(ink, surface), isTrue);
      }
      // Pills put the text on a 12% tint of the accent.
      final tint = Color.alphaBlend(
        accent.withValues(alpha: 0.12),
        Colors.white,
      );
      expect(
        WcagAudit.contrastRatio(
          WcagAudit.readableInk(accent, isDark: false),
          tint,
        ),
        greaterThanOrEqualTo(WcagAudit.normalTextContrast),
      );
    });
  }

  test('text on the brand green button and card is readable', () {
    for (final green in [AppColors.primary, AppColors.primaryDark]) {
      expect(
        WcagAudit.passesNormalText(AppColors.elevatedButtonFg, green),
        isTrue,
      );
    }
    expect(
      WcagAudit.passesNormalText(AppColors.brandTextLight, Colors.white),
      isTrue,
    );
  });
}
