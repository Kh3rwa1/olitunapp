import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/auth/worker_auth.dart' show WorkerAuthConfig;
import 'widgets/oauth_failure_notice.dart';
import 'widgets/google_sign_in_button.dart';
import 'widgets/start_learning_button.dart';
import '../../../l10n/generated/app_localizations.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Shows a one-time OAuth failure (e.g. ?error= after a redirect
          // back from Google) that would otherwise sit silently in the URL.
          const OAuthFailureNotice(),

          // Animated gradient background
          _buildBackground(isDark, size),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const Spacer(),

                  // Logo and branding
                  _buildLogo(context)
                      .animate()
                      .fadeIn(duration: 800.ms)
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        curve: Curves.easeOutBack,
                      ),

                  const SizedBox(height: 20),

                  // Title
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                    ).createShader(bounds),
                    child: Text(
                      AppLocalizations.of(context)!.olitun,
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2,
                        color: Colors.white,
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms, duration: 600.ms),

                  const SizedBox(height: 8),

                  Text(
                    AppLocalizations.of(context)!.welcomeTagline,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ).animate().fadeIn(delay: 400.ms, duration: 600.ms),

                  const Spacer(),

                  // CTA Buttons
                  _buildCTAButtons(context, ref, isDark),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(bool isDark, Size size) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      AppColors.quizDarkBackground,
                      AppColors.darkSurfaceElevated,
                    ]
                  : [Colors.white, AppColors.quizLightSuccessSurface],
            ),
          ),
        ),
        // Floating orbs
        Positioned(
          top: -size.height * 0.15,
          right: -size.width * 0.25,
          child: Container(
            width: size.width * 0.7,
            height: size.width * 0.7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.2),
                  AppColors.primary.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -size.height * 0.1,
          left: -size.width * 0.2,
          child: Container(
            width: size.width * 0.5,
            height: size.width * 0.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.accentPurple.withValues(alpha: 0.15),
                  AppColors.accentPurple.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogo(BuildContext context) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.4),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Image.asset(
          'assets/icons/olitun_logo.png',
          fit: BoxFit.cover,
          cacheWidth: (160 * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (_, _, _) => const Center(
            child: Text(
              'ᱚ',
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCTAButtons(BuildContext context, WidgetRef ref, bool isDark) {
    // Hide a method the backend has not been set up for yet, so nobody taps
    // into a guaranteed failure. Everything shows while the answer is unknown.
    final options =
        ref.watch(signInOptionsProvider).asData?.value ??
        WorkerAuthConfig.fallback;
    return Column(
      children: [
        // The main path needs no account: learning comes first, and a guest
        // can save their progress to an account later.
        const StartLearningButton()
            .animate()
            .fadeIn(delay: 700.ms, duration: 500.ms)
            .slideY(begin: 0.3),
        const SizedBox(height: 14),

        if (options.google)
          GoogleSignInButton(isDark: isDark)
              .animate()
              .fadeIn(delay: 800.ms, duration: 500.ms)
              .slideY(begin: 0.3),

        if (options.email) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => context.go('/login'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(
              AppLocalizations.of(context)!.continueWithEmail,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ).animate().fadeIn(delay: 900.ms, duration: 500.ms),
        ],
      ],
    );
  }
}
