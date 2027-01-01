import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/ads/widgets/banner_ad_widget.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/languages/providers/target_language_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/providers/providers.dart';
import '../../../shared/utils/media_type_resolver.dart';
import '../../content/presentation/providers/audio_playback_providers.dart';
import '../../practice/data/typing_practice_settings.dart';
import '../../practice/presentation/providers/typing_practice_controller.dart';
import '../../quiz/domain/listening_quiz_generator.dart';
import '../../../shared/models/catalog/category_entity.dart';
import '../../../shared/models/catalog/lesson_entity.dart';
import '../../../shared/widgets/paywall/paywall_bottom_sheet.dart';
import 'lesson_analytics.dart';
import '../../categories/presentation/providers/category_notifier.dart';
import '../domain/lesson_progression.dart';
import '../domain/letter_practice.dart';
import 'providers/lesson_progression_provider.dart';
import 'practice/letter_practice_steps.dart';
import 'widgets/lesson_block_detail/lesson_block_item_view.dart';
import 'widgets/lesson_block_detail/lesson_block_top_nav_bar.dart';
import 'widgets/lesson_block_detail/lesson_next_bar.dart';
import 'widgets/category_lessons/locked_lesson_view.dart';
import 'widgets/category_lessons/purchase_locked_lesson_view.dart';
import 'widgets/lesson_block_widgets.dart';
import 'package:itun/features/lessons/data/learner_lesson_detail_provider.dart';
import 'package:itun/features/lessons/presentation/providers/lesson_notifier.dart';

part 'lesson_block_detail_nav.dart';

/// Orchestrator screen for presenting lesson blocks in a fluid, swipeable flow.
class LessonBlockDetailScreen extends ConsumerStatefulWidget {
  final String lessonId;
  final int initialBlockIndex;

  /// A letter the learner has just practised: start right after it.
  final String? afterLetter;

  const LessonBlockDetailScreen({
    super.key,
    required this.lessonId,
    required this.initialBlockIndex,
    this.afterLetter,
  });

  @override
  ConsumerState<LessonBlockDetailScreen> createState() =>
      _LessonBlockDetailScreenState();
}

class _LessonBlockDetailScreenState
    extends ConsumerState<LessonBlockDetailScreen> {
  late PageController _pageController;
  late final FocusNode _focusNode;
  int _currentIndex = 0;
  bool _isAudioPlaying = false;
  String? _playingId;
  final Set<int> _dismissedQuizBlockIndices = {};
  bool _hasAutoPlayedInitial = false;
  bool _startTracked = false;
  bool _startPageChosen = false;

  /// Letters traced (or skipped) and letters answered in this visit.
  final Set<String> _tracedLetters = {};
  final Set<String> _answeredLetters = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialBlockIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _goToNext(int totalBlocks) {
    if (_currentIndex < totalBlocks - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToPrevious() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _finishTracing(String char) => setState(() => _tracedLetters.add(char));

  void _markAnswered(String char) => setState(() => _answeredLetters.add(char));

  void _playBlockAudioAtIndex(int index) {
    final hydrated = ref
        .read(learnerLessonDetailProvider(widget.lessonId))
        .valueOrNull;
    final lessons = ref.read(learnerLessonsProvider).valueOrNull ?? [];
    final listedLesson = lessons
        .where((l) => l.id == widget.lessonId)
        .firstOrNull;
    final lesson = hydrated ?? listedLesson;
    final pages = LetterPractice.addTo(lesson?.blocks ?? const []);
    if (index >= 0 && index < pages.length) {
      final block = pages[index];
      final audioUrl = block.audioUrl;
      if (audioUrl != null && audioUrl.isNotEmpty) {
        _playAudio(
          audioUrl,
          '${block.textOlChiki ?? block.textLatin ?? block.type}_$index',
        );
      }
    }
  }

  void _onPageChanged(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
      _isAudioPlaying = false;
      _playingId = null;
    });

    _playBlockAudioAtIndex(index);
  }

  void _playAudio(String url, String id) async {
    HapticFeedback.mediumImpact();
    setState(() {
      _isAudioPlaying = true;
      _playingId = id;
    });

    final activeLanguageCode = ref.read(targetLanguageCodeProvider);
    await ref
        .read(playbackControllerProvider)
        .playSingle(
          id: url,
          contentKind: 'lesson',
          contentId: id,
          trackType: 'targetNormal',
          languageCode: activeLanguageCode,
        );

    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted && _playingId == id) {
      setState(() {
        _isAudioPlaying = false;
      });
    }
  }

  Color _parseThemeColor(String? hexString, Color defaultColor) {
    if (hexString == null || hexString.isEmpty) return defaultColor;
    try {
      final cleanHex = hexString.replaceFirst('#', '').trim();
      if (cleanHex.length == 6) {
        return Color(int.parse('0xFF$cleanHex'));
      } else if (cleanHex.length == 8) {
        return Color(int.parse('0x$cleanHex'));
      }
    } catch (_) {
      // Malformed theme hex — fall back to the default palette.
    }
    return defaultColor;
  }

  String? _blockVisualMediaUrl(LessonBlockEntity block) {
    final data = block.data;
    final isVideo =
        block.type == 'video' || (data?['mediaType'] as String?) == 'video';
    final candidates = [
      if (isVideo) block.audioUrl,
      data?['heroMediaUrl'],
      data?['mediaUrl'],
      data?['videoUrl'],
      data?['animationUrl'],
      data?['htmlUrl'],
      data?['imageUrl'],
      block.imageUrl,
      if (!isVideo) block.audioUrl,
    ];

    for (final candidate in candidates) {
      if (candidate is String && candidate.trim().isNotEmpty) {
        final value = candidate.trim();
        if (MediaTypeResolver.isRenderableHero(value)) return value;
      }
    }
    return null;
  }

  Future<void> _openPaywall(CategoryEntity category) async {
    final result = await PaywallBottomSheet.show(context, category: category);
    if (result == PaywallResult.unlocked && mounted) {
      ref.invalidate(learnerLessonDetailProvider(widget.lessonId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessonsAsync = ref.watch(learnerLessonsProvider);
    final completedLessonIds = ref.watch(completedLessonIdsProvider);
    final adUnlockedLessonIds = ref.watch(adUnlockedLessonIdsProvider);
    ref.watch(activeLanguageManifestProvider);
    ref.watch(effectiveTeachingLanguageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return lessonsAsync.when(
      loading: () => Scaffold(
        backgroundColor: isDark ? AppColors.quizDarkBackground : Colors.white,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        backgroundColor: isDark ? AppColors.quizDarkBackground : Colors.white,
        body: DetailLoadErrorBlock(
          title: 'Could not load lesson details',
          isDark: isDark,
          onBack: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      data: (lessons) {
        final listedLesson = lessons
            .where((l) => l.id == widget.lessonId)
            .firstOrNull;
        if (listedLesson == null) {
          return Scaffold(
            backgroundColor: isDark
                ? AppColors.quizDarkBackground
                : Colors.white,
            body: DetailLoadErrorBlock(
              title: 'Lesson not found',
              isDark: isDark,
              onBack: () => context.canPop() ? context.pop() : context.go('/'),
            ),
          );
        }

        // Paid category the learner does not own: offer the paywall instead
        // of loading a body the Worker withholds. Free categories skip this.
        final category = ref.watch(
          categoryNotifierProvider.select(
            (async) => async.valueOrNull
                ?.where((c) => c.id == listedLesson.categoryId)
                .firstOrNull,
          ),
        );
        final ownedCategoryIds =
            ref.watch(purchasedCategoriesProvider).valueOrNull ??
            const <String>{};
        if (category != null &&
            lessonRequiresPurchase(
              lesson: listedLesson,
              category: category,
              ownedCategoryIds: ownedCategoryIds,
            )) {
          return PurchaseLockedLessonView(
            isDark: isDark,
            category: category,
            onUnlock: () => _openPaywall(category),
            onBack: () => context.canPop()
                ? context.pop()
                : context.go('/lessons/${listedLesson.categoryId}'),
          );
        }

        // Always watch learnerLessonDetailProvider to retrieve the authoritative
        // latest content from the backend (admin panel edits, fresh audio, updated Ol Chiki).
        final lessonDetailAsync = ref.watch(
          learnerLessonDetailProvider(widget.lessonId),
        );
        final hydratedLesson = lessonDetailAsync.valueOrNull;

        // If fresh data is not yet available and there are no fallback blocks,
        // show loading or error state.
        if (hydratedLesson == null && listedLesson.blocks.isEmpty) {
          return Scaffold(
            backgroundColor: isDark
                ? AppColors.quizDarkBackground
                : Colors.white,
            body: lessonDetailAsync.hasError
                ? DetailLoadErrorBlock(
                    title: 'Could not load lesson details',
                    isDark: isDark,
                    onBack: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/lessons/${listedLesson.categoryId}');
                      }
                    },
                  )
                : const Center(child: CircularProgressIndicator()),
          );
        }
        final lesson = hydratedLesson ?? listedLesson;

        // The category list derives lock state from the category-scoped
        // query. This screen must use that same source: the scoped and
        // unscoped learner queries refresh independently (separate cache
        // entries), so mixing them shows a lesson as unlocked in the list
        // and locked in the detail, naming a blocker the learner cannot
        // reach. The unscoped list below is only a fallback for when the
        // scoped query is still loading, failed, or lacks this lesson.
        final scopedLessons = ref
            .watch(lessonsByCategoryProvider(lesson.categoryId))
            .valueOrNull;
        final scopedOrdered = scopedLessons == null
            ? null
            : LessonProgression.orderedActiveLessons(scopedLessons);
        final scopedHasLesson =
            scopedOrdered != null &&
            scopedOrdered.any((candidate) => candidate.id == lesson.id);
        final categoryLessons = scopedHasLesson
            ? scopedOrdered
            : LessonProgression.orderedActiveLessons(
                lessons.where(
                  (candidate) => candidate.categoryId == lesson.categoryId,
                ),
              );
        final progressStatus = LessonProgression.statusFor(
          orderedLessons: categoryLessons,
          completedLessonIds: completedLessonIds,
          lessonId: lesson.id,
          unlockedLessonIds: adUnlockedLessonIds,
        );
        if (progressStatus == LessonProgressStatus.locked) {
          final blocker = LessonProgression.blockingLesson(
            orderedLessons: categoryLessons,
            completedLessonIds: completedLessonIds,
            lessonId: lesson.id,
            unlockedLessonIds: adUnlockedLessonIds,
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                ref.read(lastOpenedLessonIdProvider)?.trim() ==
                    widget.lessonId) {
              if (blocker != null) {
                updateLastOpenedLesson(ref, blocker.id);
              } else {
                clearLastOpenedLesson(ref);
              }
            }
          });
          return LockedLessonView(
            isDark: isDark,
            blockingLessonTitle: blocker?.titleLatin,
            blockingLessonId: blocker?.id,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/lessons/${lesson.categoryId}');
              }
            },
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            updateLastOpenedLesson(ref, lesson.id);
          }
        });
        if (!_startTracked) {
          _startTracked = true;
          trackLessonStarted(ref, lesson, completedLessonIds);
        }

        final rawBlocks = LetterPractice.addTo(lesson.blocks);
        _chooseStartPage(rawBlocks);
        final hasAuthoredQuiz = rawBlocks.any((b) => b.type == 'quiz');
        final injectListeningQuiz =
            !hasAuthoredQuiz &&
            ref.watch(
              featureFlagsProvider.select((f) => f.audioQuizzesEnabled),
            ) &&
            ListeningQuizGenerator.canGenerate(lesson);
        final contentBlocks = hasAuthoredQuiz
            ? rawBlocks
            : [
                ...rawBlocks,
                if (injectListeningQuiz)
                  LessonBlockEntity(
                    type: 'quiz',
                    textOlChiki: '',
                    textLatin: '',
                    data: {'quizId': 'listening_quiz_${lesson.id}'},
                  ),
                LessonBlockEntity(
                  type: 'quiz',
                  textOlChiki: '',
                  textLatin: '',
                  data: {'quizId': 'dynamic_quiz_${lesson.id}'},
                ),
              ];

        if (contentBlocks.isEmpty) {
          return Scaffold(
            backgroundColor: isDark
                ? AppColors.quizDarkBackground
                : Colors.white,
            body: DetailLoadErrorBlock(
              title: 'No content blocks in this lesson',
              isDark: isDark,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/lessons/${lesson.categoryId}');
                }
              },
            ),
          );
        }

        final safeIndex = _currentIndex.clamp(0, contentBlocks.length - 1);
        final currentBlock = contentBlocks[safeIndex];

        final isTest =
            !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
        if (!isTest && !_hasAutoPlayedInitial && contentBlocks.isNotEmpty) {
          _hasAutoPlayedInitial = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _playBlockAudioAtIndex(safeIndex);
            }
          });
        }
        final rawThemeColor = currentBlock.data?['themeColor'] as String?;
        final blockThemeColor = _parseThemeColor(
          rawThemeColor,
          AppColors.primary,
        );

        final bgGradient = isDark
            ? LinearGradient(
                colors: [
                  AppColors.translatorDarkBg,
                  blockThemeColor.withValues(alpha: 0.08),
                  AppColors.translatorDarkMid,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : LinearGradient(
                colors: [
                  blockThemeColor.withValues(alpha: 0.05),
                  AppColors.translatorLightBg,
                  Colors.white,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              );

        final shortcuts = <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _goToNext(contentBlocks.length),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              _goToNext(contentBlocks.length),
          const SingleActivator(LogicalKeyboardKey.pageDown): () =>
              _goToNext(contentBlocks.length),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _goToPrevious,
          const SingleActivator(LogicalKeyboardKey.arrowUp): _goToPrevious,
          const SingleActivator(LogicalKeyboardKey.pageUp): _goToPrevious,
          const SingleActivator(LogicalKeyboardKey.space): () =>
              _playBlockAudioAtIndex(safeIndex),
          const SingleActivator(LogicalKeyboardKey.enter): () =>
              _goToNext(contentBlocks.length),
        };

        return CallbackShortcuts(
          bindings: shortcuts,
          child: Focus(
            focusNode: _focusNode,
            autofocus: true,
            child: Scaffold(
              bottomNavigationBar: _buildBottomBar(
                contentBlocks,
                safeIndex,
                isDark,
                lesson,
              ),
              body: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(gradient: bgGradient),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: _onPageChanged,
                        itemCount: contentBlocks.length,
                        // A finger that traces must not turn the page.
                        physics:
                            _isTracing(currentBlock) ||
                                _isTypingActive(
                                  _typingArgs(currentBlock, safeIndex),
                                )
                            ? const NeverScrollableScrollPhysics()
                            : const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final block = contentBlocks[index];
                          if (block.type == LetterPractice.blockType) {
                            return _buildLetterPractice(block, index, isDark);
                          }
                          final pageRawColor =
                              block.data?['themeColor'] as String?;
                          final pageThemeColor = _parseThemeColor(
                            pageRawColor,
                            AppColors.primary,
                          );
                          return LessonBlockItemView(
                            block: block,
                            index: index,
                            accentColor: pageThemeColor,
                            isDark: isDark,
                            lesson: lesson,
                            isDismissedQuiz: _dismissedQuizBlockIndices
                                .contains(index),
                            isAudioPlaying: _isAudioPlaying,
                            playingId: _playingId,
                            onPlayAudio: _playAudio,
                            onDismissQuiz: () {
                              setState(
                                () => _dismissedQuizBlockIndices.add(index),
                              );
                              if (index < contentBlocks.length - 1) {
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              }
                            },
                            visualMediaUrl: _blockVisualMediaUrl(block),
                          );
                        },
                      ),
                    ),
                    ..._buildSideArrows(safeIndex, contentBlocks.length),
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 8,
                      left: 0,
                      right: 0,
                      child: _buildTopNav(
                        currentBlock,
                        safeIndex,
                        contentBlocks.length,
                        blockThemeColor,
                        isDark,
                        lesson,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
