import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ads/widgets/banner_ad_widget.dart';
import '../../../core/ads/widgets/native_ad_widget.dart';
import '../../../core/languages/providers/target_language_provider.dart';
import '../../../core/motion/motion.dart';
import '../../../core/payments/purchased_categories_provider.dart';
import '../../../core/presentation/layout/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/content_item.dart';
import '../../../shared/providers/content_providers.dart';
import '../../../shared/providers/language_settings_providers.dart';
import '../../../shared/providers/learner_content_providers.dart';
import '../../../shared/providers/local_settings_provider.dart';
import '../../../shared/utils/localized_content.dart';
import '../../../shared/models/catalog/category_entity.dart';
import '../../../shared/widgets/paywall/paywall_bottom_sheet.dart';
import '../../categories/presentation/providers/category_notifier.dart';
import '../domain/lesson_progression.dart';
import 'providers/lesson_notifier.dart';
import 'providers/lesson_progression_provider.dart';
import 'widgets/category_lessons/category_browse_all_card.dart';
import 'widgets/category_lessons/category_empty_state.dart';
import 'widgets/category_lessons/category_hero_header.dart';
import 'widgets/category_lessons/locked_lesson_overlay.dart';
import 'widgets/category_lessons/category_lesson_card.dart';
import 'widgets/category_lessons/category_lessons_timeline.dart';
import '../../../l10n/generated/app_localizations.dart';

class CategoryLessonsScreen extends ConsumerStatefulWidget {
  final String categoryId;

  const CategoryLessonsScreen({super.key, required this.categoryId});

  @override
  ConsumerState<CategoryLessonsScreen> createState() =>
      _CategoryLessonsScreenState();
}

class _CategoryLessonsScreenState extends ConsumerState<CategoryLessonsScreen> {
  Future<void> _onRefresh() async {
    ref.invalidate(categoryNotifierProvider);
    ref.invalidate(
      contentListProvider((ContentKind.lesson, widget.categoryId)),
    );
    ref.invalidate(contentListProvider((ContentKind.lesson, null)));
    ref.invalidate(learnerLessonsProvider);
  }

  void _backToLearningPaths() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _showLockedLessonOverlay({
    required String? blockingLessonTitle,
    required String? blockingLessonId,
    required String lessonId,
  }) {
    try {
      LockedLessonOverlay.show(
        context,
        unlockLessonId: lessonId,
        onUnlocked: () => context.push('/lesson/$lessonId'),
        blockingLessonTitle: blockingLessonTitle,
        onStartBlockingLesson: () {
          if (blockingLessonId != null && blockingLessonId.isNotEmpty) {
            context.push('/lesson/$blockingLessonId');
          }
        },
        isDark: Theme.of(context).brightness == Brightness.dark,
      );
    } catch (_) {
      // The takeover must never fail silently: fall back to a snackbar
      // that clears the floating shell navigation.
      final message = blockingLessonTitle == null
          ? 'Complete the previous lesson first to unlock this lesson.'
          : 'Complete “$blockingLessonTitle” first to unlock this lesson.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              MediaQuery.viewPaddingOf(context).bottom +
                  ResponsiveLayout.floatingNavClearance,
            ),
            showCloseIcon: true,
          ),
        );
    }
  }

  Future<void> _openPaywall(CategoryEntity category, String lessonId) async {
    final result = await PaywallBottomSheet.show(context, category: category);
    if (result != PaywallResult.unlocked || !mounted) return;
    await _onRefresh();
    if (mounted) context.push('/lesson/$lessonId');
  }

  LinearGradient _getGradient(String preset) {
    switch (preset) {
      case 'skyBlue':
        return AppColors.skyBlueGradient;
      case 'peach':
        return AppColors.peachGradient;
      case 'mint':
        return AppColors.mintGradient;
      case 'sunset':
        return AppColors.sunsetGradient;
      case 'purple':
        return AppColors.purpleGradient;
      default:
        return AppColors.heroGradient;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoryNotifierProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final category = categories.when(
      data: (data) => _findCategory(data, widget.categoryId),
      loading: () => null,
      error: (err, stack) => null,
    );

    if (category == null) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0A0E14) : Colors.white,
        appBar: AppBar(leading: BackButton(onPressed: _backToLearningPaths)),
        body: categories.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          categories.hasError
                              ? Icons.cloud_off_rounded
                              : Icons.search_off_rounded,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          categories.hasError
                              ? 'Could not load lessons'
                              : 'Learning path not found',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        TextButton.icon(
                          onPressed: _onRefresh,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(AppLocalizations.of(context)!.retry),
                        ),
                        TextButton(
                          onPressed: _backToLearningPaths,
                          child: Text(
                            AppLocalizations.of(context)!.backToLearningPaths,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      );
    }

    final lessons = ref.watch(lessonsByCategoryProvider(widget.categoryId));
    final completedLessonIds = ref.watch(completedLessonIdsProvider);
    final adUnlockedLessonIds = ref.watch(adUnlockedLessonIdsProvider);
    final ownedCategoryIds =
        ref.watch(purchasedCategoriesProvider).valueOrNull ?? const <String>{};
    final scriptMode = ref.watch(effectiveScriptModeProvider);
    final manifest = ref.watch(activeLanguageManifestProvider);
    ref.watch(effectiveTeachingLanguageProvider);
    final brandGradient = _getGradient(category.gradientPreset);
    final themeColor = brandGradient.colors.first;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0A0E14) : Colors.white,
      bottomNavigationBar: const BannerAdWidget(
        placement: 'category_lessons_bottom',
      ),
      body: BrandedRefreshIndicator(
        onRefresh: _onRefresh,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            CategoryHeroHeader(
              category: category,
              brandGradient: brandGradient,
              scriptMode: scriptMode,
              isDark: isDark,
              manifest: manifest,
            ),
            if (!manifest.offlineLessonsSupported)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : AppColors.studioNoticeInfoLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? Colors.white12
                            : AppColors.brandBlue.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: isDark ? Colors.white70 : AppColors.brandBlue,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.coursePackPreviewNotice(
                              manifest.name,
                              manifest.scriptName,
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.webInk,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: RepaintBoundary(
                  child: NativeAdWidget(
                    placement: 'category_lessons_header_native',
                    accentColor: themeColor,
                    backgroundColor: _adSurface(isDark),
                    cornerRadius: 24,
                  ),
                ),
              ),
            ),
            lessons.when(
              data: (data) {
                final orderedLessons = LessonProgression.orderedActiveLessons(
                  data,
                );
                if (orderedLessons.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: CategoryEmptyState(
                      isDark: isDark,
                      category: category,
                    ),
                  );
                }

                const alphabetCategoryIds = {
                  'cat_alphabets_1778594017948',
                  'cat_alphabets',
                  'cat_letters',
                  'letters',
                };
                const numberCategoryIds = {
                  'cat_numbers_1778594019015',
                  'cat_numbers',
                  'numbers',
                };

                final isAlphabet = alphabetCategoryIds.contains(category.id);
                final isNumber = numberCategoryIds.contains(category.id);
                final hasBrowseAll = isAlphabet || isNumber;
                final totalCount =
                    orderedLessons.length + (hasBrowseAll ? 1 : 0);

                final screenWidth = MediaQuery.sizeOf(context).width;
                final isDesktop = screenWidth >= 1100;
                final hPad = isDesktop
                    ? (screenWidth > 960 ? (screenWidth - 880) / 2 : 40.0)
                    : 16.0;

                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPad, 28, hPad, 140),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      if (hasBrowseAll && index == 0) {
                        final browseLabel = isAlphabet
                            ? (manifest.code == 'sat'
                                  ? 'Ol Chiki'
                                  : manifest.scriptName)
                            : (manifest.code == 'sat' ? 'Lekha' : 'Numbers');
                        final browseScriptLabel = isAlphabet
                            ? (manifest.code == 'sat'
                                  ? 'ᱚᱞ ᱪᱤᱠᱤ'
                                  : (manifest
                                            .scriptMetadata
                                            .nativeScriptName
                                            .isNotEmpty
                                        ? manifest
                                              .scriptMetadata
                                              .nativeScriptName
                                        : manifest.nativeName))
                            : (manifest.code == 'sat' ? 'ᱞᱮᱠᱷᱟ' : '1 2 3');

                        final cardWidget = CategoryBrowseAllCard(
                          label: browseLabel,
                          olChikiLabel: browseScriptLabel,
                          scriptFontFamily: manifest.primaryFontFamily,
                          description: isAlphabet
                              ? 'Explore the complete grid dictionary of all letters'
                              : 'Explore the complete grid dictionary of all numbers',
                          onTap: () {
                            if (isAlphabet) {
                              context.push('/letter/standalone/all');
                            } else {
                              context.push('/number/standalone/all');
                            }
                          },
                          isDark: isDark,
                          gradient: brandGradient,
                          themeColor: themeColor,
                        );

                        return CategoryTimelineItem(
                              card: cardWidget,
                              index: index,
                              isFirst: true,
                              isLast: totalCount == 1,
                              isDark: isDark,
                              isLocked: false,
                              themeColor: themeColor,
                              gradient: brandGradient,
                              stepNodeChild: const Icon(
                                Icons.grid_view_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            )
                            .animate()
                            .fadeIn(delay: 0.ms, duration: 400.ms)
                            .slideY(
                              begin: 0.08,
                              end: 0,
                              curve: MotionTokens.emphasized,
                              duration: 450.ms,
                            );
                      }

                      final lessonIndex = hasBrowseAll ? index - 1 : index;
                      final lesson = orderedLessons[lessonIndex];
                      final progressStatus = LessonProgression.statusFor(
                        orderedLessons: orderedLessons,
                        completedLessonIds: completedLessonIds,
                        lessonId: lesson.id,
                        unlockedLessonIds: adUnlockedLessonIds,
                      );
                      final requiresPurchase = lessonRequiresPurchase(
                        lesson: lesson,
                        category: category,
                        ownedCategoryIds: ownedCategoryIds,
                      );
                      final isLocked =
                          requiresPurchase ||
                          progressStatus == LessonProgressStatus.locked;
                      final isCompleted =
                          progressStatus == LessonProgressStatus.completed;
                      final blockingLesson = LessonProgression.blockingLesson(
                        orderedLessons: orderedLessons,
                        completedLessonIds: completedLessonIds,
                        lessonId: lesson.id,
                        unlockedLessonIds: adUnlockedLessonIds,
                      );

                      final primaryTitle = primaryLocalizedText(
                        olChiki: lesson.titleOlChiki,
                        latin: lesson.titleLatin,
                        scriptMode: scriptMode,
                      );
                      final secondaryTitle = secondaryLocalizedText(
                        olChiki: lesson.titleOlChiki,
                        latin: lesson.titleLatin,
                        scriptMode: scriptMode,
                      );
                      final blockingLessonTitle = blockingLesson == null
                          ? null
                          : primaryLocalizedText(
                              olChiki: blockingLesson.titleOlChiki,
                              latin: blockingLesson.titleLatin,
                              scriptMode: scriptMode,
                            );

                      final cardWidget = CategoryLessonCard(
                        key: Key('lesson-card-${lesson.id}'),
                        lesson: lesson,
                        primaryTitle: primaryTitle,
                        secondaryTitle: secondaryTitle ?? '',
                        scriptFontFamily: manifest.primaryFontFamily,
                        scriptMode: scriptMode,
                        isDark: isDark,
                        index: lessonIndex,
                        gradient: brandGradient,
                        themeColor: themeColor,
                        isLocked: isLocked,
                        isCompleted: isCompleted,
                        onTap: () {
                          if (requiresPurchase) {
                            _openPaywall(category, lesson.id);
                            return;
                          }
                          if (isLocked) {
                            _showLockedLessonOverlay(
                              blockingLessonTitle: blockingLessonTitle,
                              blockingLessonId: blockingLesson?.id,
                              lessonId: lesson.id,
                            );
                            return;
                          }
                          context.push('/lesson/${lesson.id}');
                        },
                      );

                      final timelineItem =
                          CategoryTimelineItem(
                                card: cardWidget,
                                index: index,
                                isFirst: index == 0,
                                isLast: index == totalCount - 1,
                                isDark: isDark,
                                isLocked: isLocked,
                                themeColor: themeColor,
                                gradient: brandGradient,
                                stepNodeChild: isCompleted
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 17,
                                        color: Colors.white,
                                      )
                                    : Text(
                                        '${lessonIndex + 1}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                              )
                              .animate()
                              .fadeIn(delay: (index * 80).ms, duration: 400.ms)
                              .slideY(
                                begin: 0.08,
                                end: 0,
                                curve: MotionTokens.emphasized,
                                duration: 450.ms,
                              );

                      // A lesson-styled ad between every two lessons. Each
                      // loads only as it nears the screen.
                      if (lessonIndex < orderedLessons.length - 1) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            timelineItem,
                            const SizedBox(height: 16),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 48,
                                right: 8,
                              ),
                              child: RepaintBoundary(
                                child: NativeAdWidget(
                                  placement: 'category_lessons_inline',
                                  height: 116,
                                  accentColor: themeColor,
                                  backgroundColor: _adSurface(isDark),
                                  cornerRadius: 24,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }

                      return timelineItem;
                    }, childCount: totalCount),
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, s) => SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 48,
                        color: isDark ? Colors.white38 : Colors.black26,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.of(context)!.couldNotLoadLessons,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppLocalizations.of(context)!.checkConnection,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextButton.icon(
                        onPressed: () {
                          ref.invalidate(
                            contentListProvider((
                              ContentKind.lesson,
                              widget.categoryId,
                            )),
                          );
                          ref.invalidate(
                            contentListProvider((ContentKind.lesson, null)),
                          );
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(AppLocalizations.of(context)!.retry),
                        style: TextButton.styleFrom(
                          foregroundColor: isDark
                              ? AppColors.primary
                              : AppColors.brandTextLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Same surface as the lesson cards, so list ads read as part of the page.
  Color _adSurface(bool isDark) =>
      isDark ? AppColors.darkSurfaceElevated : Colors.white;

  CategoryEntity? _findCategory(List<CategoryEntity> categories, String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }
}
