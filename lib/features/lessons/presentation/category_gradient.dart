import 'package:flutter/painting.dart';
import 'package:itun/core/accessibility/wcag_audit.dart';
import 'package:itun/core/theme/app_colors.dart';

/// The colours behind a category's white title. The pale presets are deepened
/// until that title reads.
LinearGradient categoryGradient(String preset) =>
    WcagAudit.readableGradient(switch (preset) {
      'skyBlue' => AppColors.skyBlueGradient,
      'peach' => AppColors.peachGradient,
      'mint' => AppColors.mintGradient,
      'sunset' => AppColors.sunsetGradient,
      'purple' => AppColors.purpleGradient,
      _ => AppColors.heroGradient,
    });
