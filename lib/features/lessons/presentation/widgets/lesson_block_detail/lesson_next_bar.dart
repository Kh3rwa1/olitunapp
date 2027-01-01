import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:itun/core/theme/app_colors.dart';
import 'package:itun/shared/widgets/buttons/pressable_button.dart';

/// The one obvious way forward, pinned to the bottom of a lesson.
///
/// Phones had none: pages only moved by swiping, which nothing explained.
class LessonNextBar extends StatelessWidget {
  const LessonNextBar({
    super.key,
    required this.label,
    required this.onPressed,
    required this.isDark,
    this.visible = true,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isDark;

  /// False keeps the space, so the page does not jump when it appears.
  final bool visible;

  @override
  Widget build(BuildContext context) {
    // The gap below also keeps the button clear of a banner ad, so a tap on
    // Next never lands on the ad.
    final bottom = math.max(20.0, MediaQuery.viewPaddingOf(context).bottom + 8);
    return Visibility(
      maintainSize: true,
      maintainState: true,
      maintainAnimation: true,
      visible: visible,
      child: ColoredBox(
        color: isDark ? AppColors.translatorDarkMid : Colors.white,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: PrimaryButton(
                text: label,
                width: double.infinity,
                onPressed: onPressed,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
