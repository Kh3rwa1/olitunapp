import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:itun/core/logging/app_logger.dart';

import '../../../../core/analytics/analytics_service.dart';
import '../../../../core/auth/auth_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../onboarding/providers/onboarding_provider.dart';
import '../controllers/auth_controller.dart';

/// Starts a guest session and goes straight to learning.
class StartLearningButton extends ConsumerStatefulWidget {
  const StartLearningButton({super.key});

  @override
  ConsumerState<StartLearningButton> createState() =>
      _StartLearningButtonState();
}

class _StartLearningButtonState extends ConsumerState<StartLearningButton> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _track(LearningAnalyticsEvents.welcomeViewed);
  }

  void _track(String event) => unawaited(
    ref.read(learningAnalyticsServiceProvider).track(event, source: 'welcome'),
  );

  Future<void> _start() async {
    if (_isLoading) return;
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    _track(LearningAnalyticsEvents.guestStartTapped);

    var authed = false;
    try {
      await ref.read(authControllerProvider).signInAnonymously();
      if (!mounted) return;
      // Refresh the cached auth state before navigating: the router guard
      // still holds the signed-out value and would bounce back to /welcome.
      authed = await ref.refresh(isAuthenticatedProvider.future);
      ref.invalidate(currentUserProvider);
    } catch (e) {
      AppLogger.debug('Guest start failed: $e', name: 'StartLearningButton');
    }
    if (!mounted) return;
    if (authed) {
      context.go(ref.read(onboardingProvider) ? '/onboarding' : '/');
      return;
    }
    _track(LearningAnalyticsEvents.guestStartFailed);
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.guestSessionFailed),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _isLoading ? null : _start,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDark,
          foregroundColor: AppColors.elevatedButtonFg,
          disabledBackgroundColor: AppColors.primaryDark,
          minimumSize: const Size.fromHeight(60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.elevatedButtonFg,
                ),
              )
            : Text(
                AppLocalizations.of(context)!.startLearning,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}
