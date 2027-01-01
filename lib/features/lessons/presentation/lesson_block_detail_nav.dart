part of 'lesson_block_detail_screen.dart';

/// Extracted navigation and scrolling physics helpers for [_LessonBlockDetailScreenState].
extension _LessonBlockDetailNav on _LessonBlockDetailScreenState {
  /// The typing practice this block offers, or null when it has none.
  TypingPracticeArgs? _typingArgs(LessonBlockEntity block, int safeIndex) {
    final typingEnabled = ref.watch(
      typingPracticeSettingsProvider.select((s) => s.enabled),
    );
    final target = block.textOlChiki;
    if (!typingEnabled ||
        (block.type != 'word' && block.type != 'sentence') ||
        target == null ||
        !target.runes.any((r) => r >= 0x1C50 && r <= 0x1C7F)) {
      return null;
    }
    return TypingPracticeArgs(
      itemKey: '${widget.lessonId}_${target}_$safeIndex',
      target: target,
      latin: block.textLatin ?? '',
      meaning: (block.data?['pronunciation'] as String?) ?? '',
      contentType: block.type,
    );
  }

  // Only the idle/active flag matters here; per-keystroke typing
  // updates must not rebuild the whole lesson screen.
  bool _isTypingActive(TypingPracticeArgs? args) =>
      args != null &&
      ref.watch(
        typingPracticeControllerProvider(
          args,
        ).select((s) => s.phase != TypingPhase.idle),
      );

  /// Runs once, before the pages are first shown.
  void _chooseStartPage(List<LessonBlockEntity> pages) {
    if (_startPageChosen) return;
    _startPageChosen = true;
    final letter = widget.afterLetter;
    if (letter == null) return;
    _currentIndex = LetterPractice.pageAfter(letter, pages);
    _pageController.dispose();
    _pageController = PageController(initialPage: _currentIndex);
  }

  bool _isTracing(LessonBlockEntity block) =>
      block.type == LetterPractice.blockType &&
      !_tracedLetters.contains(block.textOlChiki);

  Widget _buildLetterPractice(LessonBlockEntity block, int index, bool isDark) {
    final char = block.textOlChiki!;
    final audioUrl = block.audioUrl ?? '';
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 84),
      child: _isTracing(block)
          ? LetterTraceStep(
              char: char,
              isDark: isDark,
              onTraced: () => _finishTracing(char),
            )
          : LetterQuestionStep(
              char: char,
              options: (block.data!['options'] as List).cast<String>(),
              isDark: isDark,
              answered: _answeredLetters.contains(char),
              onRight: () {
                _markAnswered(char);
                if (audioUrl.isNotEmpty) _playAudio(audioUrl, '${char}_$index');
              },
            ),
    );
  }

  /// Next, above the banner ad. Quiz steps bring their own buttons, and
  /// typing practice needs the space for the keyboard.
  Widget _buildBottomBar(
    List<LessonBlockEntity> blocks,
    int safeIndex,
    bool isDark,
    LessonEntity lesson,
  ) {
    final block = blocks[safeIndex];
    final isLast = safeIndex == blocks.length - 1;
    // No ad beside a tracing board: a finger slipping onto it is a false click.
    if (block.type == LetterPractice.blockType) {
      if (_isTracing(block)) {
        return LetterSkipBar(
          isDark: isDark,
          onPressed: () => _finishTracing(block.textOlChiki!),
        );
      }
      if (!_answeredLetters.contains(block.textOlChiki)) {
        return const SizedBox.shrink();
      }
      return LessonNextBar(
        label: AppLocalizations.of(context)!.nextButton,
        isDark: isDark,
        onPressed: () => _goToNext(blocks.length),
      );
    }
    final ownsButtons =
        block.type == 'quiz' &&
        (isLast || !_dismissedQuizBlockIndices.contains(safeIndex));
    final l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!ownsButtons && !_isTypingActive(_typingArgs(block, safeIndex)))
          LessonNextBar(
            label: isLast ? l10n.finishReviewing : l10n.nextButton,
            isDark: isDark,
            onPressed: () {
              if (!isLast) {
                _goToNext(blocks.length);
              } else if (context.canPop()) {
                context.pop();
              } else {
                context.go('/lessons/${lesson.categoryId}');
              }
            },
          ),
        const BannerAdWidget(placement: 'lesson_block_bottom'),
      ],
    );
  }

  /// Side arrows need spare width: on a phone-sized window they sat on top
  /// of the lesson text.
  List<Widget> _buildSideArrows(int safeIndex, int totalSteps) {
    if (MediaQuery.sizeOf(context).width < 1100) return const [];
    return [
      if (safeIndex > 0)
        Positioned(
          left: 24,
          top: 0,
          bottom: 0,
          child: Center(
            child: IconButton.filledTonal(
              tooltip: 'Previous block (Left arrow)',
              onPressed: _goToPrevious,
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
          ),
        ),
      if (safeIndex < totalSteps - 1)
        Positioned(
          right: 24,
          top: 0,
          bottom: 0,
          child: Center(
            child: IconButton.filledTonal(
              tooltip: 'Next block (Right arrow / Enter)',
              onPressed: () => _goToNext(totalSteps),
              icon: const Icon(Icons.arrow_forward_ios_rounded),
            ),
          ),
        ),
    ];
  }

  Widget _buildTopNav(
    LessonBlockEntity currentBlock,
    int safeIndex,
    int totalSteps,
    Color blockThemeColor,
    bool isDark,
    LessonEntity lesson,
  ) {
    final typingArgs = _typingArgs(currentBlock, safeIndex);
    final isTypingActive = _isTypingActive(typingArgs);

    return LessonBlockTopNavBar(
      totalSteps: totalSteps,
      currentStep: safeIndex,
      accentColor: blockThemeColor,
      isDark: isDark,
      fallbackLocation: '/lessons/${lesson.categoryId}',
      hasAudio:
          currentBlock.audioUrl != null &&
          currentBlock.audioUrl!.isNotEmpty &&
          !isTypingActive,
      onAudioPressed: () => _playAudio(
        currentBlock.audioUrl!,
        '${currentBlock.textOlChiki ?? currentBlock.textLatin ?? currentBlock.type}_$safeIndex',
      ),
      audioKey: ValueKey<String>('audio_${lesson.id}_$safeIndex'),
      backIcon: isTypingActive ? Icons.close_rounded : null,
      onBackPressed: isTypingActive
          ? () => ref
                .read(typingPracticeControllerProvider(typingArgs!).notifier)
                .tryAgain()
          : null,
    );
  }
}
