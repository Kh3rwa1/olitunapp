import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/accessibility/learning_semantics.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/content_models.dart';
import '../../domain/quiz_option_equivalence.dart';
import 'wrong_answer_shake.dart';

class QuizOptionTile extends StatelessWidget {
  final int index;
  final int currentQuestion;
  final QuizQuestion question;
  final bool isSelected;
  final bool isAnswered;
  final bool isFocused;
  final VoidCallback onTap;

  const QuizOptionTile({
    super.key,
    required this.index,
    required this.currentQuestion,
    required this.question,
    required this.isSelected,
    required this.isAnswered,
    this.isFocused = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final optionText = index < question.optionsLatin.length
        ? question.optionsLatin[index]
        : (index < question.optionsOlChiki.length
              ? question.optionsOlChiki[index]
              : '');
    final correctLatin =
        question.correctIndex >= 0 &&
            question.correctIndex < question.optionsLatin.length
        ? question.optionsLatin[question.correctIndex]
        : '';
    final correctOlChiki =
        question.correctIndex >= 0 &&
            question.correctIndex < question.optionsOlChiki.length
        ? question.optionsOlChiki[question.correctIndex]
        : '';
    final isCorrect =
        index == question.correctIndex ||
        (optionText.isNotEmpty &&
            ((correctLatin.isNotEmpty &&
                    QuizOptionEquivalence.areEquivalent(
                      optionText,
                      correctLatin,
                      isNumber: true,
                    )) ||
                (correctOlChiki.isNotEmpty &&
                    QuizOptionEquivalence.areEquivalent(
                      optionText,
                      correctOlChiki,
                      isNumber: true,
                    ))));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktopWeb =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;

    Color bgColor;
    if (isAnswered) {
      if (isCorrect) {
        bgColor = AppColors.success;
      } else if (isSelected && !isCorrect) {
        bgColor = AppColors.error;
      } else {
        bgColor = isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white;
      }
    } else {
      bgColor = isSelected
          ? AppColors.primary.withValues(alpha: 0.15)
          : isFocused
          ? AppColors.primary.withValues(alpha: 0.08)
          : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white);
    }

    final hasOlChiki = optionText.runes.any((r) => r >= 0x1C50 && r <= 0x1C7F);

    final borderColor = isSelected
        ? AppColors.primary
        : isFocused && !isAnswered
        ? AppColors.primary
        : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05));

    final borderWidth = isSelected || (isFocused && !isAnswered) ? 2.0 : 1.0;

    return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            key: ValueKey('quiz-option-semantics-$index'),
            container: true,
            button: true,
            enabled: !isAnswered,
            selected: isSelected,
            label: LearningSemantics.quizOption(
              index: index,
              option: optionText,
              isSelected: isSelected,
              isAnswered: isAnswered,
              isCorrect: isCorrect,
            ),
            child: ExcludeSemantics(
              child: PressableScale(
                enabled: !isAnswered,
                haptic: HapticIntensity.none,
                onTap: isAnswered ? null : onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor, width: borderWidth),
                    boxShadow: (isSelected || isFocused) && !isAnswered
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(
                                alpha: isSelected ? 0.25 : 0.15,
                              ),
                              blurRadius: isSelected ? 15 : 10,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: (isAnswered && isCorrect)
                              ? Colors.white
                              : (isSelected
                                    ? AppColors.primary
                                    : Colors.transparent),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected || (isAnswered && isCorrect)
                                ? Colors.transparent
                                : isFocused && !isAnswered
                                ? AppColors.primary
                                : (isDark ? Colors.white24 : Colors.black12),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            String.fromCharCode(65 + index),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: (isAnswered && isCorrect)
                                  ? AppColors.success
                                  : (isSelected
                                        ? Colors.white
                                        : (isDark
                                              ? Colors.white54
                                              : AppColors.textTertiaryLight)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          optionText,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontFamily: hasOlChiki ? 'OlChiki' : null,
                            color: (isAnswered && (isCorrect || isSelected))
                                ? Colors.white
                                : (isDark ? Colors.white : Colors.black),
                          ),
                        ),
                      ),
                      if (!isAnswered && isDesktopWeb)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isFocused
                                ? AppColors.primary.withValues(alpha: 0.15)
                                : (isDark
                                      ? Colors.white10
                                      : Colors.black.withValues(alpha: 0.05)),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isFocused
                                  ? AppColors.primary
                                  : (isDark ? Colors.white24 : Colors.black12),
                            ),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isFocused
                                  ? AppColors.primary
                                  : (isDark ? Colors.white70 : Colors.black54),
                            ),
                          ),
                        ),
                      if (isAnswered && isCorrect)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                        ),
                      if (isAnswered && isSelected && !isCorrect)
                        const Icon(Icons.cancel_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
        )
        .animate(key: ValueKey('opt-$currentQuestion-$index-$isAnswered'))
        .fadeIn(
          delay: isAnswered ? Duration.zero : (index * 80).ms,
          duration: 300.ms,
        )
        .then()
        .swap(
          builder: (context, childWidget) {
            final child = childWidget ?? const SizedBox.shrink();
            if (!isAnswered) return child;
            if (isCorrect) {
              return child
                  .animate()
                  .scaleXY(
                    begin: 1.0,
                    end: 1.04,
                    duration: 180.ms,
                    curve: const Cubic(0.34, 1.56, 0.64, 1.0),
                  )
                  .then()
                  .scaleXY(begin: 1.0, end: 1 / 1.04, duration: 220.ms);
            }
            if (isSelected && !isCorrect) {
              return WrongAnswerShake(child: child);
            }
            return child;
          },
        );
  }
}
