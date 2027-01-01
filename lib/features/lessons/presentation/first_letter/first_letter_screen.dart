import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:itun/core/analytics/analytics_service.dart';
import 'package:itun/core/audio/audio_service.dart';
import 'package:itun/core/theme/app_colors.dart';
import 'package:itun/core/theme/app_typography.dart';
import 'package:itun/features/lessons/data/ol_chiki_strokes.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/shared/models/content/letter_model.dart';
import 'package:itun/shared/providers/providers.dart';
import '../practice/letter_practice_steps.dart';
import '../practice/practice_guide.dart';
import '../widgets/lesson_block_detail/lesson_block_top_nav_bar.dart';
import '../widgets/lesson_block_detail/lesson_next_bar.dart';

enum _Step { meet, trace, question, done }

/// A newcomer's first minute: see one letter, hear it, trace it, recognise
/// it, celebrate. Then the normal first lesson opens.
///
/// Works with no network: the letter falls back to ᱚ, just without sound.
class FirstLetterScreen extends ConsumerStatefulWidget {
  const FirstLetterScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<FirstLetterScreen> createState() => _FirstLetterScreenState();
}

class _FirstLetterScreenState extends ConsumerState<FirstLetterScreen> {
  static final _fallback = LetterModel(
    id: 'first_letter',
    charOlChiki: 'ᱚ',
    transliterationLatin: 'La (a)',
  );

  _Step _step = _Step.meet;
  bool _autoPlayed = false;

  /// Fixed on leaving the first step, so a late content refresh cannot swap
  /// the letter mid-way.
  LetterModel? _chosen;
  List<String> _options = const [];
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _track();
  }

  void _track() {
    unawaited(
      ref
          .read(learningAnalyticsServiceProvider)
          .track(
            LearningAnalyticsEvents.firstLetterStep,
            source: 'onboarding',
            sourceId: widget.lessonId,
            metadata: {'step': _step.name},
          ),
    );
  }

  LetterModel _letter(List<LetterModel> letters) {
    final traceable = [
      for (final letter in letters)
        if (letter.isActive &&
            olChikiStrokes.containsKey(
              normalizePracticeCharacter(letter.charOlChiki),
            ))
          letter,
    ]..sort((a, b) => a.order.compareTo(b.order));
    return traceable.firstOrNull ?? _fallback;
  }

  void _goTo(_Step step) {
    if (step.index <= _step.index) return;
    setState(() => _step = step);
    _track();
  }

  Future<void> _play(LetterModel letter) async {
    final url = letter.audioUrl?.trim() ?? '';
    if (url.isEmpty) return;
    try {
      await ref.read(audioServiceProvider).playUrl(url);
    } catch (_) {
      // No sound must never stop the first lesson.
    }
  }

  void _startTracing(LetterModel letter) {
    final char = normalizePracticeCharacter(letter.charOlChiki);
    _chosen = letter;
    // Letters that look nothing like each other: the first question is a win.
    _options = [
      char,
      ...['ᱛ', 'ᱢ', 'ᱥ'].where((c) => c != char).take(2),
    ]..shuffle();
    _goTo(_Step.trace);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final letters = ref.watch(learnerLettersProvider).valueOrNull ?? const [];
    final letter = _chosen ?? _letter(letters);
    final char = normalizePracticeCharacter(letter.charOlChiki);
    final hasAudio = (letter.audioUrl ?? '').trim().isNotEmpty;

    if (_step == _Step.meet && hasAudio && !_autoPlayed) {
      _autoPlayed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _play(letter);
      });
    }

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.translatorDarkMid
          : AppColors.translatorLightBg,
      bottomNavigationBar: switch (_step) {
        _Step.meet => LessonNextBar(
          label: l10n.nextButton,
          isDark: isDark,
          onPressed: () => _startTracing(letter),
        ),
        _Step.trace => LetterSkipBar(
          isDark: isDark,
          onPressed: () => _goTo(_Step.question),
        ),
        _Step.question =>
          _answered
              ? LessonNextBar(
                  label: l10n.nextButton,
                  isDark: isDark,
                  onPressed: () => _goTo(_Step.done),
                )
              : null,
        _Step.done => LessonNextBar(
          label: l10n.continueLearning,
          isDark: isDark,
          onPressed: () => context.pushReplacement(
            // The lesson carries on after this letter, not with it again.
            '/lesson/${Uri.encodeComponent(widget.lessonId)}/block/0'
            '?after=${Uri.encodeQueryComponent(char)}',
          ),
        ),
      },
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            LessonBlockTopNavBar(
              totalSteps: _Step.values.length,
              currentStep: _step.index,
              accentColor: AppColors.primary,
              isDark: isDark,
              hasAudio: hasAudio,
              onAudioPressed: () => _play(letter),
            ),
            Expanded(
              child: switch (_step) {
                _Step.meet => LetterStepLayout(
                  title: l10n.firstLetterMeet,
                  isDark: isDark,
                  children: [
                    _BigLetter(char: char, isDark: isDark),
                    const SizedBox(height: 8),
                    Text(
                      letter.transliterationLatin,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    if (hasAudio) ...[
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => _play(letter),
                        icon: const Icon(Icons.volume_up_rounded),
                        label: Text(l10n.listenNow),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          backgroundColor: isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.lightSurfaceVariant,
                          foregroundColor: isDark
                              ? Colors.white
                              : Colors.black87,
                        ),
                      ),
                    ],
                  ],
                ),
                _Step.trace => LetterTraceStep(
                  char: char,
                  isDark: isDark,
                  onTraced: () => _goTo(_Step.question),
                ),
                _Step.question => LetterQuestionStep(
                  char: char,
                  options: _options,
                  isDark: isDark,
                  onRight: () {
                    setState(() => _answered = true);
                    unawaited(_play(letter));
                  },
                ),
                _Step.done => LetterStepLayout(
                  title: l10n.wellDone,
                  isDark: isDark,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: MediaQuery.disableAnimationsOf(context) ? 1 : .6,
                        end: 1,
                      ),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.elasticOut,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: _BigLetter(char: char, isDark: isDark),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.firstLetterDone,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BigLetter extends StatelessWidget {
  const _BigLetter({required this.char, required this.isDark});

  final String char;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? AppColors.quizDarkCard : Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.primary, width: 3),
      ),
      child: Text(
        char,
        // Already huge, and must fit its frame.
        textScaler: TextScaler.noScaling,
        style: AppTypography.olChiki(
          fontSize: 190,
          fontWeight: FontWeight.w700,
          height: 1,
          color: isDark ? Colors.white : AppColors.textPrimaryLight,
        ),
      ),
    );
  }
}
