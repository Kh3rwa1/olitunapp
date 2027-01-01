import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../core/auth/appwrite_auth_service.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/providers/language_settings_providers.dart';
import '../../../shared/providers/local_settings_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'onboarding_ambient.dart';
import 'onboarding_step_scaffold.dart';
import '../../../core/auth/auth_providers.dart';
import '../providers/onboarding_provider.dart';
import 'onboarding_option_card.dart';

/// Five-step onboarding for the multilingual audio-first experience.
///
/// Steps: interface+teaching language → Santali proficiency → learning
/// goals → lesson audio mode → daily goal / optional sign-in / starter
/// audio. Every choice is written to SharedPreferences at tap time, so
/// guest learners are never blocked and nothing is lost on early exit.
/// Shown only when `onboardingV2Enabled` is on (see `OnboardingGate`).
class OnboardingV2Screen extends ConsumerStatefulWidget {
  /// [onFinished] is a test seam; in production leave null so the screen
  /// navigates home via GoRouter.
  const OnboardingV2Screen({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  ConsumerState<OnboardingV2Screen> createState() => _OnboardingV2ScreenState();
}

class _OnboardingV2ScreenState extends ConsumerState<OnboardingV2Screen> {
  static const _stepCount = 5;

  /// Last-visited step, so an app restart mid-flow resumes position
  /// instead of restarting at step 1. Choices themselves already persist
  /// at tap time; this only restores the page. Cleared on finish/skip.
  static const _stepIndexKey = 'onboarding_step_index';

  late final PageController _pageController;
  late int _step;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(sharedPreferencesProvider).getInt(_stepIndexKey);
    _step = saved == null ? 0 : saved.clamp(0, _stepCount - 1);
    _pageController = PageController(initialPage: _step);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    final reduceMotion = ref.read(reduceVisualEffectsProvider);
    ref.read(sharedPreferencesProvider).setInt(_stepIndexKey, step);
    if (reduceMotion) {
      // animateToPage with Duration.zero violates the scroll-activity
      // contract; reduced-motion gets an instant jump instead.
      _pageController.jumpToPage(step);
      return;
    }
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  void _trackSelection(String eventName, Map<String, dynamic> metadata) {
    unawaited(
      ref
          .read(learningAnalyticsServiceProvider)
          .track(eventName, source: 'onboarding_v2', metadata: metadata),
    );
  }

  Future<void> _finish({String via = 'continue'}) async {
    if (_completing) return;
    setState(() => _completing = true);

    _trackSelection(LearningAnalyticsEvents.onboardingCompleted, {
      'interfaceLanguage': ref.read(appLanguageProvider),
      'teachingLanguage': ref.read(teachingLanguageProvider),
      'proficiency': ref.read(santaliProficiencyProvider).name,
      'audioMode': ref.read(lessonAudioModeProvider).name,
      'goalCount': ref.read(learningGoalsProvider).length,
      'dailyGoalMinutes': ref.read(dailyGoalMinutesProvider),
      'starterAudio': ref.read(starterAudioDownloadProvider),
      'completedVia': via,
    });

    await _syncProfileToAccount();

    // Same completion path as the splash controller.
    ref.read(sharedPreferencesProvider).remove(_stepIndexKey);
    ref.read(onboardingProvider.notifier).completeOnboarding();

    if (!mounted) return;
    final onFinished = widget.onFinished;
    if (onFinished != null) {
      onFinished();
    } else {
      context.go('/');
    }
  }

  /// Best-effort copy of the onboarding choices into the Appwrite account
  /// prefs. Guests and offline users simply skip it — local
  /// SharedPreferences stay the source of truth.
  Future<void> _syncProfileToAccount() async {
    try {
      final isAuthed = await ref.read(isAuthenticatedProvider.future);
      if (!isAuthed) return;
      final prefs = ref.read(sharedPreferencesProvider);
      await ref.read(appwriteAuthServiceProvider).updatePrefs({
        'interfaceLanguage': prefs.getString('app_language') ?? 'en',
        'teachingLanguage': prefs.getString(teachingLanguageKey) ?? 'en',
        'santaliProficiency': prefs.getString(santaliProficiencyKey) ?? 'none',
        'lessonAudioMode':
            prefs.getString(lessonAudioModeKey) ?? 'translationOnDemand',
        'learningGoals':
            prefs.getStringList(learningGoalsKey) ?? const <String>[],
        'dailyGoalMinutes': prefs.getInt('daily_goal_minutes') ?? 5,
      });
    } catch (e) {
      // Sync is opportunistic; never block onboarding completion on it,
      // but surface the missed account-prefs write.
      AppLogger.warning(
        'OnboardingV2Screen: account prefs sync failed: $e',
        name: 'OnboardingV2Screen',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: OnboardingAmbient(
        isDark: isDark,
        child: SafeArea(
          // Narrow centered column on desktop PWA / wide screens: without
          // this the header, option cards, and CTA stretch full-bleed and
          // read terribly. Matches the legacy onboarding max width; phones
          // (<560dp) are unaffected.
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Row(
                      children: [
                        if (_step > 0)
                          IconButton(
                            tooltip: l10n.backButton,
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            onPressed: () => _goToStep(_step - 1),
                          )
                        else
                          const SizedBox(width: 48),
                        Expanded(
                          child: Row(
                            children: [
                              for (int i = 0; i < _stepCount; i++)
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: i < _stepCount - 1 ? 6 : 0,
                                    ),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(4),
                                        gradient: i <= _step
                                            ? const LinearGradient(
                                                colors: [
                                                  AppColors.primary,
                                                  AppColors.primaryDark,
                                                ],
                                              )
                                            : null,
                                        color: i <= _step
                                            ? null
                                            : (isDark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.08,
                                                    )
                                                  : Colors.black.withValues(
                                                      alpha: 0.06,
                                                    )),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Quiet skip: the impatient 10-20% can bail with safe
                        // defaults instead of force-quitting mid-flow. Hidden on
                        // the last step where the CTA already finishes.
                        if (_step < _stepCount - 1)
                          TextButton(
                            onPressed: _completing
                                ? null
                                : () => _finish(via: 'skip'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              l10n.skip,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white54
                                    : AppColors.textTertiaryLight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      onPageChanged: (index) => setState(() => _step = index),
                      children: [
                        _buildLanguageStep(l10n, isDark),
                        _buildProficiencyStep(l10n, isDark),
                        _buildGoalsStep(l10n, isDark),
                        _buildAudioModeStep(l10n, isDark),
                        _buildReadyStep(l10n, isDark),
                      ],
                    ),
                  ),
                  Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _completing
                                ? null
                                : () {
                                    // Product decision: Continue never blocks on
                                    // selection. Every axis has a safe migrated
                                    // default, so hurried learners flow through with
                                    // defaults instead of bouncing off a forced
                                    // choice; the funnel data will show if any step
                                    // is routinely skipped empty.
                                    if (_step < _stepCount - 1) {
                                      _goToStep(_step + 1);
                                    } else {
                                      _finish();
                                    }
                                  },
                            style:
                                ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  elevation: 0,
                                  minimumSize: const Size.fromHeight(52),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ).copyWith(
                                  backgroundBuilder: (context, states, child) =>
                                      Ink(
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              AppColors.primaryLight,
                                              AppColors.primary,
                                              AppColors.primaryDark,
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.primary
                                                  .withValues(
                                                    alpha: isDark ? 0.4 : 0.3,
                                                  ),
                                              blurRadius: 20,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                        child: child,
                                      ),
                                ),
                            child: Text(
                              _step < _stepCount - 1
                                  ? l10n.continueButton
                                  : l10n.streakStartLearning,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 450.ms)
                      .slideY(
                        begin: 0.15,
                        end: 0,
                        duration: 450.ms,
                        curve: Curves.easeOutCubic,
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Step 1: language you understand best ───

  Widget _buildLanguageStep(AppLocalizations l10n, bool isDark) {
    final current = ref.watch(appLanguageProvider);
    const options = <(String, String)>[
      ('en', 'English'),
      ('hi', 'हिंदी'),
      ('bn', 'বাংলা'),
      ('or', 'ଓଡ଼ିଆ'),
      ('sat', 'ᱥᱟᱱᱛᱟᱲᱤ'),
    ];

    return OnboardingStepScaffold(
      title: l10n.onboardingStepLanguageTitle,
      isDark: isDark,
      step: 0,
      stepCount: _stepCount,
      child: Column(
        children: [
          for (final (i, (code, label)) in options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OnboardingOptionCard(
                title: label,
                icon: Icons.language_rounded,
                selected: current == code,
                isDark: isDark,
                index: i,
                onTap: () {
                  // Normalizes, persists, couples Santali to the Ol Chiki
                  // script mode, and cascades the teaching language until
                  // the learner customizes it.
                  updateAppLanguage(ref, code);
                  _trackSelection(
                    LearningAnalyticsEvents.onboardingLanguageSelected,
                    {'interfaceLanguage': code},
                  );
                  _trackSelection(
                    LearningAnalyticsEvents.teachingLanguageSelected,
                    {
                      'teachingLanguage': ref.read(
                        effectiveTeachingLanguageProvider,
                      ),
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ─── Step 2: Santali proficiency ───

  Widget _buildProficiencyStep(AppLocalizations l10n, bool isDark) {
    final current = ref.watch(santaliProficiencyProvider);
    final options = <(SantaliProficiency, String)>[
      (SantaliProficiency.none, l10n.proficiencyNone),
      (SantaliProficiency.understandsSome, l10n.proficiencyUnderstandsSome),
      (SantaliProficiency.fluentSpeaker, l10n.proficiencyFluentSpeaker),
      (SantaliProficiency.beginnerReader, l10n.proficiencyBeginnerReader),
      (SantaliProficiency.fluentReader, l10n.proficiencyFluentReader),
    ];

    return OnboardingStepScaffold(
      title: l10n.onboardingStepProficiencyTitle,
      isDark: isDark,
      step: 1,
      stepCount: _stepCount,
      child: Column(
        children: [
          for (final (i, (value, label)) in options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OnboardingOptionCard(
                title: label,
                icon: Icons.record_voice_over_rounded,
                selected: current == value,
                isDark: isDark,
                index: i,
                onTap: () {
                  updateSantaliProficiency(ref, value);
                  _trackSelection(LearningAnalyticsEvents.proficiencySelected, {
                    'proficiency': value.name,
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  // ─── Step 3: learning goals (multi-select) ───

  Widget _buildGoalsStep(AppLocalizations l10n, bool isDark) {
    final selected = ref.watch(learningGoalsProvider);
    final options = <(LearningGoal, String)>[
      (LearningGoal.speakSantali, l10n.goalSpeakSantali),
      (LearningGoal.understandSantali, l10n.goalUnderstandSantali),
      (LearningGoal.readOlChiki, l10n.goalReadOlChiki),
      (LearningGoal.writeOlChiki, l10n.goalWriteOlChiki),
      (LearningGoal.learnEverything, l10n.goalLearnEverything),
      (LearningGoal.helpMyChild, l10n.goalHelpMyChild),
      (LearningGoal.prepareForExam, l10n.goalPrepareExam),
    ];

    return OnboardingStepScaffold(
      title: l10n.onboardingStepGoalsTitle,
      subtitle: l10n.onboardingStepGoalsSubtitle,
      isDark: isDark,
      step: 2,
      stepCount: _stepCount,
      child: Column(
        children: [
          for (final (i, (value, label)) in options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OnboardingOptionCard(
                title: label,
                icon: selected.contains(value)
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                selected: selected.contains(value),
                isDark: isDark,
                index: i,
                onTap: () {
                  toggleLearningGoal(ref, value);
                  _trackSelection(
                    LearningAnalyticsEvents.learningGoalSelected,
                    {'goal': value.name, 'selected': !selected.contains(value)},
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ─── Step 4: lesson audio mode ───

  Widget _buildAudioModeStep(AppLocalizations l10n, bool isDark) {
    final current = ref.watch(lessonAudioModeProvider);
    final options = <(LessonAudioMode, String)>[
      (LessonAudioMode.targetOnly, l10n.audioModeTargetOnly),
      (LessonAudioMode.bilingual, l10n.audioModeBilingual),
      (LessonAudioMode.translationOnDemand, l10n.audioModeTranslationOnDemand),
    ];

    return OnboardingStepScaffold(
      title: l10n.onboardingStepAudioTitle,
      isDark: isDark,
      step: 3,
      stepCount: _stepCount,
      child: Column(
        children: [
          for (final (i, (value, label)) in options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OnboardingOptionCard(
                title: label,
                icon: Icons.headphones_rounded,
                selected: current == value,
                isDark: isDark,
                index: i,
                onTap: () {
                  updateLessonAudioMode(ref, value);
                  _trackSelection(LearningAnalyticsEvents.audioModeSelected, {
                    'audioMode': value.name,
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  // ─── Step 5: daily goal, starter audio, optional sign-in ───

  Widget _buildReadyStep(AppLocalizations l10n, bool isDark) {
    final dailyGoal = ref.watch(dailyGoalMinutesProvider);
    final starterAudio = ref.watch(starterAudioDownloadProvider);

    return OnboardingStepScaffold(
      title: l10n.onboardingStepReadyTitle,
      isDark: isDark,
      step: 4,
      stepCount: _stepCount,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.dailyGoalLabel,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final minutes in const [5, 10, 15, 20])
                ChoiceChip(
                  label: Text(l10n.minutesPerDay(minutes)),
                  selected: dailyGoal == minutes,
                  onSelected: (_) => updateDailyGoalMinutes(ref, minutes),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.downloadStarterAudio,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            subtitle: Text(l10n.downloadStarterAudioSubtitle),
            value: starterAudio,
            onChanged: (value) => updateStarterAudioDownload(ref, value),
          ),
          // NOTE: sign-in deliberately lives outside onboarding. Home shows
          // a persistent guest CTA banner (`guestSignInCta`), so pulling
          // auth into this step would only add a third concept to an
          // already dense screen for zero additional conversion.
        ],
      ),
    );
  }
}
