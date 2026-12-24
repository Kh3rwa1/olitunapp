import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:itun/core/logging/app_logger.dart';

import '../../../../core/auth/auth_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../onboarding/providers/onboarding_provider.dart';
import '../controllers/auth_controller.dart';

/// "Continue with Google", used on the welcome screen and, for guests saving
/// their progress, on the sign-in screen.
class GoogleSignInButton extends ConsumerStatefulWidget {
  final bool isDark;
  const GoogleSignInButton({super.key, required this.isDark});

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _isLoading = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();

    try {
      final auth = ref.read(authControllerProvider);
      final result = await auth.signInWithGoogle();

      await result.fold(
        (failure) async {
          if (!mounted) return;
          setState(() => _isLoading = false);

          final displayMsg = auth.googleSignInUserMessage(failure);
          if (displayMsg == null) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(displayMsg),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        },
        (_) async {
          if (mounted) {
            try {
              final _ = await ref.refresh(isAuthenticatedProvider.future);
              ref.invalidate(currentUserProvider);
            } catch (e) {
              AppLogger.debug(
                'Refreshing auth state after sign-in failed: $e',
                name: 'GoogleSignInButton',
              );
            }
            if (!mounted) return;
            setState(() => _isLoading = false);
            final showOnboarding = ref.read(onboardingProvider);
            if (!kIsWeb) {
              if (showOnboarding) {
                context.go('/onboarding');
              } else {
                context.go('/');
              }
            }
          }
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      final displayMsg = ref
          .read(authControllerProvider)
          .googleSignInExceptionMessage(e);
      if (displayMsg == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(displayMsg),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : _handleGoogleSignIn,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: widget.isDark ? Colors.white : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: widget.isDark
                ? Colors.white.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: widget.isDark ? 0.3 : 0.08),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoading)
              const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            else ...[
              // Google "G" icon
              Image.asset(
                'assets/icons/google_logo.png',
                width: 22,
                height: 22,
                fit: BoxFit.contain,
                cacheWidth: (22 * MediaQuery.devicePixelRatioOf(context))
                    .round(),
              ),
              const SizedBox(width: 12),
              Text(
                AppLocalizations.of(context)!.continueWithGoogle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondaryLight,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
