import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:itun/core/accessibility/wcag_audit.dart';
import 'package:itun/core/theme/app_colors.dart';
import 'package:itun/core/theme/app_typography.dart';
import 'package:itun/features/profile/presentation/providers/profile_providers.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'practice_guide.dart';
import 'tracing_view.dart';

/// Trace [char], earn the practice reward, then move on.
class LetterTraceStep extends ConsumerStatefulWidget {
  const LetterTraceStep({
    super.key,
    required this.char,
    required this.isDark,
    required this.onTraced,
  });

  final String char;
  final bool isDark;

  /// Called once, after the celebration has been seen.
  final VoidCallback onTraced;

  @override
  ConsumerState<LetterTraceStep> createState() => _LetterTraceStepState();
}

class _LetterTraceStepState extends ConsumerState<LetterTraceStep> {
  bool _traced = false;

  Future<void> _onTraced(double score) async {
    if (_traced) return;
    _traced = true;
    final stats = ref.read(userStatsProvider.notifier);
    unawaited(
      stats.practiceLetter(
        normalizePracticeCharacter(widget.char),
        score: score,
      ),
    );
    unawaited(stats.addStars(10 + (score * 10).round().clamp(0, 10)));
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (mounted) widget.onTraced();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery.withClampedTextScaling(
        // Large text takes its space from the tracing board.
        maxScaleFactor: constraints.maxHeight < 560 ? 1 : 1.3,
        child: Column(
          children: [
            const SizedBox(height: 12),
            LetterStepTitle(
              AppLocalizations.of(context)!.firstLetterTrace,
              isDark: widget.isDark,
            ),
            Expanded(
              child: TracingView(
                letterChar: widget.char,
                onComplete: _onTraced,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nobody gets stuck on a letter they cannot trace.
class LetterSkipBar extends StatelessWidget {
  const LetterSkipBar({
    super.key,
    required this.isDark,
    required this.onPressed,
  });

  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            minimumSize: const Size(160, 48),
            foregroundColor: isDark ? Colors.white70 : Colors.black87,
          ),
          child: Text(AppLocalizations.of(context)!.skipForNow),
        ),
      ),
    );
  }
}

/// Find [char] among [options]. A wrong pick can always be retried.
class LetterQuestionStep extends StatefulWidget {
  const LetterQuestionStep({
    super.key,
    required this.char,
    required this.options,
    required this.isDark,
    required this.onRight,
    this.answered = false,
  });

  final String char;
  final List<String> options;
  final bool isDark;
  final VoidCallback onRight;

  /// True when the learner comes back to a question they already solved.
  final bool answered;

  @override
  State<LetterQuestionStep> createState() => _LetterQuestionStepState();
}

class _LetterQuestionStepState extends State<LetterQuestionStep> {
  late final _options = [...widget.options]..shuffle();
  late String? _picked = widget.answered ? widget.char : null;

  void _pick(String option) {
    HapticFeedback.selectionClick();
    setState(() => _picked = option);
    if (option == widget.char) widget.onRight();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = widget.isDark;
    final isRight = _picked == widget.char;
    return LetterStepLayout(
      title: l10n.firstLetterQuestion,
      isDark: isDark,
      children: [
        for (final option in _options)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _OptionButton(
              char: option,
              isDark: isDark,
              // null until this one is tapped.
              isRight: _picked == option ? isRight : null,
              onTap: isRight ? null : () => _pick(option),
            ),
          ),
        Semantics(
          liveRegion: true,
          child: Text(
            _picked == null ? '' : (isRight ? l10n.niceWork : l10n.tryAgain),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: WcagAudit.readableInk(
                isRight ? AppColors.primary : AppColors.error,
                isDark: isDark,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class LetterStepTitle extends StatelessWidget {
  const LetterStepTitle(this.text, {super.key, required this.isDark});

  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Semantics(
        header: true,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            height: 1.25,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : AppColors.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}

/// Centred when it fits, scrollable when it does not (small phones, large
/// text).
class LetterStepLayout extends StatelessWidget {
  const LetterStepLayout({
    super.key,
    required this.title,
    required this.isDark,
    required this.children,
  });

  final String title;
  final bool isDark;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            children: [
              LetterStepTitle(title, isDark: isDark),
              const SizedBox(height: 24),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.char,
    required this.isDark,
    required this.isRight,
    required this.onTap,
  });

  final String char;
  final bool isDark;
  final bool? isRight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mark = switch (isRight) {
      null => null,
      true => AppColors.primary,
      false => AppColors.error,
    };
    final text = isDark ? Colors.white : AppColors.textPrimaryLight;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(76),
        backgroundColor: isDark ? AppColors.quizDarkCard : Colors.white,
        foregroundColor: text,
        disabledForegroundColor: text,
        side: BorderSide(
          color: mark ?? (isDark ? Colors.white24 : Colors.black12),
          width: mark == null ? 1.5 : 3,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            char,
            style: AppTypography.olChiki(
              fontSize: 46,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
          if (isRight != null) ...[
            const SizedBox(width: 12),
            Icon(
              isRight! ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: mark,
            ),
          ],
        ],
      ),
    );
  }
}
