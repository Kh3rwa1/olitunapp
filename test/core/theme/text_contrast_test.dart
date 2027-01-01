import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/core/accessibility/wcag_audit.dart';
import 'package:itun/core/theme/app_colors.dart';
import 'package:itun/features/lessons/presentation/category_gradient.dart';

void main() {
  test('quiet text reads on every surface it is used on', () {
    for (final (ink, surface) in [
      for (final ink in [AppColors.textTertiaryLight, AppColors.webSlate])
        for (final surface in [
          Colors.white,
          AppColors.lightBackground,
          AppColors.lightSurfaceVariant,
        ])
          (ink, surface),
      for (final surface in [
        AppColors.darkBackground,
        AppColors.darkSurface,
        AppColors.darkSurfaceElevated,
      ])
        (AppColors.textTertiaryDark, surface),
      (AppColors.elevatedButtonFg, AppColors.primary),
      (AppColors.elevatedButtonFg, AppColors.primaryDark),
    ]) {
      expect(
        WcagAudit.passesNormalText(ink, surface),
        isTrue,
        reason: '$ink on $surface',
      );
    }
  });

  test('white titles read on every category colour', () {
    final gradients = [
      AppColors.heroGradientDeep,
      for (final preset in ['skyBlue', 'peach', 'mint', 'sunset', 'purple', ''])
        categoryGradient(preset),
    ];
    for (final color in gradients.expand((g) => g.colors)) {
      expect(
        WcagAudit.passesNormalText(Colors.white, color),
        isTrue,
        reason: '$color',
      );
    }
  });
}
