import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../core/languages/providers/target_language_provider.dart';
import '../../../core/observability/crash_reporting.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/providers/providers.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../providers/onboarding_provider.dart';
import 'onboarding_language_steps.dart';

/// First-run setup: one question, then the first lesson.
///
/// The language is the only choice lessons cannot start without. Script and
/// daily goal keep their defaults and live in Settings.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  /// Setup must not hang on a slow connection; the choices are saved on the
  /// device either way.
  static const _syncTimeout = Duration(seconds: 4);

  bool _isCompleting = false;

  /// The phone's own language is pre-selected; English is never assumed.
  late String? _selectedLanguage = ref.read(deviceAppLanguageProvider);

  @override
  void initState() {
    super.initState();
    _track(LearningAnalyticsEvents.onboardingViewed);
  }

  void _track(String event, [Map<String, dynamic> metadata = const {}]) =>
      unawaited(
        ref
            .read(learningAnalyticsServiceProvider)
            .track(event, source: 'onboarding', metadata: metadata),
      );

  Future<void> _complete() async {
    final language = _selectedLanguage;
    if (_isCompleting || language == null) return;
    HapticFeedback.lightImpact();
    setState(() => _isCompleting = true);
    try {
      await ref
          .read(targetLanguageCodeProvider.notifier)
          .selectLanguage(kDefaultTargetLanguage);
      if (!mounted) return;

      updateAppLanguage(ref, language);
      updateTeachingLanguage(ref, language);
      _track(LearningAnalyticsEvents.onboardingCompleted, {
        'teachingLanguage': language,
      });

      await ref
          .read(authControllerProvider)
          .syncOnboardingPreferences(
            targetLanguage: kDefaultTargetLanguage,
            teachingLanguage: language,
          )
          .timeout(_syncTimeout, onTimeout: () {});
      if (!mounted) return;

      ref.read(openFirstLessonProvider.notifier).state = true;
      await ref.read(onboardingProvider.notifier).completeOnboarding();
      if (mounted) context.go('/');
    } catch (error, stack) {
      CrashReporting.recordError(error, stack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.prefsSaveFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCompleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canStart = _selectedLanguage != null && !_isCompleting;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Expanded(
                  child: OnboardingTeachingLanguageStep(
                    isDark: isDark,
                    selectedLanguage: _selectedLanguage,
                    onSelected: (code) {
                      if (!_isCompleting) {
                        setState(() => _selectedLanguage = code);
                      }
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: canStart ? _complete : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        foregroundColor: AppColors.elevatedButtonFg,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isCompleting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(
                              AppLocalizations.of(context)!.startLearning,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
