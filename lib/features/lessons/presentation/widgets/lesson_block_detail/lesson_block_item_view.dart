import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:itun/core/languages/ol_chiki_multilingual_helper.dart';
import 'package:itun/core/languages/providers/target_language_provider.dart';
import 'package:itun/core/presentation/layout/responsive_layout.dart';
import 'package:itun/core/theme/app_colors.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/shared/models/catalog/lesson_entity.dart';
import 'package:itun/features/practice/data/typing_practice_settings.dart';
import 'package:itun/features/practice/presentation/providers/typing_practice_controller.dart';
import 'package:itun/features/practice/presentation/widgets/typing_practice_panel.dart';
import 'package:itun/features/quiz/data/quiz_repository.dart';
import 'package:itun/shared/providers/providers.dart';
import 'lesson_block_card_content.dart';
import 'lesson_block_hero_header.dart';
import 'lesson_block_quiz_cta.dart';
import 'package:itun/features/quiz/data/quizzes_provider.dart';

/// Single item view within the lesson block PageView.
class LessonBlockItemView extends ConsumerWidget {
  const LessonBlockItemView({
    super.key,
    required this.block,
    required this.index,
    required this.accentColor,
    required this.isDark,
    required this.lesson,
    required this.isDismissedQuiz,
    required this.isAudioPlaying,
    required this.playingId,
    required this.onPlayAudio,
    required this.onDismissQuiz,
    required this.visualMediaUrl,
  });

  final LessonBlockEntity block;
  final int index;
  final Color accentColor;
  final bool isDark;
  final LessonEntity lesson;
  final bool isDismissedQuiz;
  final bool isAudioPlaying;
  final String? playingId;
  final void Function(String url, String id) onPlayAudio;
  final VoidCallback onDismissQuiz;
  final String? visualMediaUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (block.type == 'quiz') {
      final quizId =
          block.data?['quizId'] as String? ??
          block.data?['quizRefId'] as String? ??
          '';
      if (quizId.isEmpty) {
        return _InlineQuizUnavailable(
          isDark: isDark,
          accentColor: accentColor,
          isError: false,
          onSkip: onDismissQuiz,
        );
      }

      if (quizId.startsWith('listening_quiz_')) {
        final quiz = ref.watch(listeningLessonQuizProvider(lesson));
        if (quiz.questions.isEmpty) {
          return _InlineQuizUnavailable(
            isDark: isDark,
            accentColor: accentColor,
            isError: false,
            onSkip: onDismissQuiz,
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => LessonBlockQuizCTA(
            lessonId: lesson.id,
            quizId: quizId,
            quiz: quiz,
            accentColor: accentColor,
            isDark: isDark,
            maxHeight: constraints.maxHeight,
            onDismiss: onDismissQuiz,
            isDismissed: isDismissedQuiz,
          ),
        );
      }

      if (quizId.startsWith('dynamic_quiz_')) {
        final quiz = ref.watch(dynamicLessonQuizProvider(lesson));
        // Fail closed: invalid lesson content yields an empty quiz, which
        // must surface an honest unavailable state — never a fake question.
        if (quiz.questions.isEmpty) {
          return _InlineQuizUnavailable(
            isDark: isDark,
            accentColor: accentColor,
            isError: false,
            onSkip: onDismissQuiz,
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => LessonBlockQuizCTA(
            lessonId: lesson.id,
            quizId: quizId,
            quiz: quiz,
            accentColor: accentColor,
            isDark: isDark,
            maxHeight: constraints.maxHeight,
            onDismiss: onDismissQuiz,
            isDismissed: isDismissedQuiz,
          ),
        );
      }

      return ref
          .watch(quizzesByIdProvider)
          .when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
            error: (err, _) => _InlineQuizUnavailable(
              isDark: isDark,
              accentColor: accentColor,
              isError: true,
              onSkip: onDismissQuiz,
              onRetry: () => ref.invalidate(quizzesProvider),
            ),
            data: (quizzesMap) {
              if (!quizzesMap.containsKey(quizId)) {
                return _InlineQuizUnavailable(
                  isDark: isDark,
                  accentColor: accentColor,
                  isError: false,
                  onSkip: onDismissQuiz,
                );
              }
              final quiz = quizzesMap[quizId]!;
              return LayoutBuilder(
                builder: (context, constraints) => LessonBlockQuizCTA(
                  lessonId: lesson.id,
                  quizId: quizId,
                  quiz: quiz,
                  accentColor: accentColor,
                  isDark: isDark,
                  maxHeight: constraints.maxHeight,
                  onDismiss: onDismissQuiz,
                  isDismissed: isDismissedQuiz,
                ),
              );
            },
          );
    }

    final typingEnabled = ref.watch(
      typingPracticeSettingsProvider.select((s) => s.enabled),
    );
    final bool isEligible =
        typingEnabled &&
        (block.type == 'word' || block.type == 'sentence') &&
        block.type != 'rhyme' &&
        block.type != 'rhymes' &&
        block.textOlChiki != null &&
        block.textOlChiki!.isNotEmpty &&
        block.textOlChiki!.runes.any((r) => r >= 0x1C50 && r <= 0x1C7F);

    final typingPracticeArgs = isEligible
        ? TypingPracticeArgs(
            itemKey:
                '${lesson.id}_${block.textOlChiki ?? block.textLatin ?? block.type}_$index',
            target: block.textOlChiki!,
            latin: block.textLatin ?? '',
            meaning: (block.data?['pronunciation'] as String?) ?? '',
            contentType: block.type,
          )
        : null;

    // Only the idle/active flag is used; the typing view watches the full
    // state itself, so keystrokes don't rebuild this item.
    final isTypingActive =
        isEligible &&
        typingPracticeArgs != null &&
        ref.watch(
          typingPracticeControllerProvider(
            typingPracticeArgs,
          ).select((s) => s.phase != TypingPhase.idle),
        );

    final teachingLanguage = ref.watch(effectiveTeachingLanguageProvider);
    final scriptMode = ref.watch(effectiveScriptModeProvider);
    final manifest = ref.watch(activeLanguageManifestProvider);

    final display = OlChikiMultilingualHelper.resolveBlockDisplay(
      textOlChiki: block.textOlChiki,
      textLatin: block.textLatin,
      textBengali:
          block.textBengali ??
          (block.data?['textBengali'] as String?) ??
          (block.data?['pronunciation_bn'] as String?) ??
          (block.data?['transliteration_bn'] as String?),
      textHindi:
          block.textHindi ??
          (block.data?['textHindi'] as String?) ??
          (block.data?['pronunciation_hi'] as String?) ??
          (block.data?['transliteration_hi'] as String?),
      textOdia:
          block.textOdia ??
          (block.data?['textOdia'] as String?) ??
          (block.data?['pronunciation_or'] as String?) ??
          (block.data?['transliteration_or'] as String?),
      explicitMeaning:
          block.data?['meaning_$teachingLanguage'] as String? ??
          block.data?['meaning'] as String?,
      explicitPronunciation:
          block.data?['pronunciation_$teachingLanguage'] as String? ??
          block.data?['transliteration_$teachingLanguage'] as String? ??
          block.data?['pronunciation'] as String?,
      teachingLanguage: teachingLanguage,
      scriptMode: scriptMode,
    );

    final cleanScript = display.scriptText.trim();
    final glyph = (cleanScript.isNotEmpty && cleanScript.length <= 4)
        ? cleanScript.characters.first
        : '';

    // "ᱚ" or "ᱚ - ᱚᱞ" teaches one letter: show that letter big.
    final heroLetter =
        visualMediaUrl == null &&
            RegExp(
              r'^[\u1C50-\u1C7F](\s*$|\s*[-–—:=]\s*\S)',
            ).hasMatch(cleanScript)
        ? cleanScript.characters.first
        : null;

    final displayText = display.title;
    final isLongText = displayText.length > 18 || displayText.contains('\n');

    return LayoutBuilder(
      builder: (context, constraints) {
        if (isTypingActive) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  maxWidth: ResponsiveLayout.maxNarrowWidth(context),
                ),
                child: Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 80,
                    left: 20,
                    right: 20,
                    bottom: 40,
                  ),
                  child: TypingPracticePanel(
                    args: typingPracticeArgs,
                    audioUrl: block.audioUrl,
                  ),
                ),
              ),
            ),
          );
        }

        final topHeight = constraints.maxHeight * 0.44;
        final blendColor = isDark
            ? const Color(0xFF0F1422)
            : const Color(0xFFF5F7FB);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
                maxWidth: ResponsiveLayout.maxNarrowWidth(context),
              ),
              child: Column(
                children: [
                  LessonBlockHeroHeader(
                    block: block,
                    accentColor: accentColor,
                    isDark: isDark,
                    topHeight: topHeight,
                    blendColor: blendColor,
                    displayText: displayText,
                    glyph: glyph,
                    heroLetter: heroLetter,
                    isLongText: isLongText,
                    animationUrl: visualMediaUrl,
                    fontFamily: manifest.primaryFontFamily,
                  ),
                  LessonBlockCardContent(
                    block: block,
                    index: index,
                    accentColor: accentColor,
                    isDark: isDark,
                    lesson: lesson,
                    displayText: displayText,
                    isAudioPlaying: isAudioPlaying,
                    playingId: playingId,
                    onPlayAudio: onPlayAudio,
                    typingPracticeArgs: typingPracticeArgs,
                    isEligibleForTyping: isEligible,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InlineQuizUnavailable extends StatelessWidget {
  const _InlineQuizUnavailable({
    required this.isDark,
    required this.accentColor,
    required this.isError,
    required this.onSkip,
    this.onRetry,
  });

  final bool isDark;
  final Color accentColor;
  final bool isError;
  final VoidCallback onSkip;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = isError ? l10n.somethingWentWrong : l10n.noQuestionsYet;
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.quiz_outlined,
              size: 56,
              semanticLabel: title,
              color: isError
                  ? AppColors.error.withValues(alpha: 0.8)
                  : accentColor.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 24),
            if (onRetry != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(l10n.retry),
                ),
              ),
            if (onRetry != null) const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  l10n.skip,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
