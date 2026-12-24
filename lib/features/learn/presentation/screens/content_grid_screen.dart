import 'package:flutter/material.dart';
import 'package:itun/core/theme/app_typography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:itun/core/theme/app_colors.dart';
import 'package:itun/shared/models/content_item.dart';
import 'package:itun/shared/providers/content_providers.dart';
import 'package:itun/shared/widgets/state_widgets.dart';
import 'package:itun/core/motion/pressable_scale.dart';
import 'package:itun/features/categories/presentation/providers/category_notifier.dart';
import 'package:itun/features/lessons/data/ol_chiki_strokes.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/shared/models/catalog/category_entity.dart';
import 'package:itun/core/logging/app_logger.dart';
import 'package:itun/core/ads/widgets/banner_ad_widget.dart';
import 'package:itun/core/audio/playback_controller.dart';
import 'package:itun/core/audio/audio_cache_manager.dart';
import 'package:itun/features/content/presentation/providers/audio_playback_providers.dart';

class ContentGridScreen extends ConsumerStatefulWidget {
  final ContentKind kind;
  final String? subcategoryId;

  const ContentGridScreen({super.key, required this.kind, this.subcategoryId});

  @override
  ConsumerState<ContentGridScreen> createState() => _ContentGridScreenState();
}

class _ContentGridScreenState extends ConsumerState<ContentGridScreen>
    with WidgetsBindingObserver {
  // Captured in initState because ref must not be used in dispose.
  late final PlaybackController _playback;

  /// Single audio-precache trigger: fires for already-resolved items and on
  /// every later list update (kept out of `build`).
  ProviderSubscription<AsyncValue<List<ContentItem>>>? _precacheSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _playback = ref.read(playbackControllerProvider);
    _listenForPrecache();
  }

  @override
  void didUpdateWidget(covariant ContentGridScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind ||
        oldWidget.subcategoryId != widget.subcategoryId) {
      _listenForPrecache();
    }
  }

  void _listenForPrecache() {
    _precacheSub?.close();
    _precacheSub = ref.listenManual<AsyncValue<List<ContentItem>>>(
      contentListProvider((widget.kind, widget.subcategoryId)),
      (_, next) {
        final items = next.valueOrNull;
        if (items == null || items.isEmpty) return;
        final audioUrls = items
            .map((i) => i.effectiveAudioUrl)
            .whereType<String>()
            .where((url) => url.isNotEmpty);
        ref.read(audioCacheManagerProvider).precache(audioUrls);
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _precacheSub?.close();
    WidgetsBinding.instance.removeObserver(this);
    _playback.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _playback.stop();
    }
  }

  void _handleTilePlay(ContentItem item) {
    final audio = item.effectiveAudioUrl;
    if (audio == null || audio.isEmpty) {
      // Fail-silently (no logs, no haptics, no-op)
      return;
    }
    try {
      HapticFeedback.lightImpact();
      _playback.playSingle(
        id: audio,
        contentKind: item.kind.name,
        contentId: item.id,
        trackType: 'targetNormal',
        languageCode: 'sat',
      );
    } catch (e) {
      AppLogger.debug('Warning playing audio in grid tile: $e');
    }
  }

  static String? _categoryTitle(
    List<CategoryEntity>? categories,
    String categoryId,
  ) {
    if (categories == null) return null;
    for (final cat in categories) {
      if (cat.id == categoryId) return cat.titleLatin;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(
      contentListProvider((widget.kind, widget.subcategoryId)),
    );

    final subcategoryId = widget.subcategoryId;
    // Only the matching category's title is used: rebuild when it changes,
    // not on every catalog refresh.
    final categoryTitle = subcategoryId == null
        ? null
        : ref.watch(
            categoryNotifierProvider.select(
              (async) => _categoryTitle(async.valueOrNull, subcategoryId),
            ),
          );

    final String defaultTitle = widget.kind == ContentKind.letter
        ? 'Alphabets'
        : 'Numbers';
    final String appBarTitle = categoryTitle != null
        ? '$categoryTitle - $defaultTitle'
        : defaultTitle;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0A0E14) : Colors.white,
      bottomNavigationBar: const BannerAdWidget(
        placement: 'content_grid_bottom',
      ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : Colors.black87,
          ),
          tooltip: 'Go back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(
          appBarTitle,
          style: AppTypography.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        centerTitle: true,
        actions: [
          if (widget.subcategoryId != null)
            IconButton(
              icon: Icon(
                Icons.view_carousel_rounded,
                color: isDark ? Colors.white : Colors.black87,
              ),
              tooltip: 'Study Cards',
              onPressed: () {
                // Grid is the primary view; Study Cards button provides access to the deeper per-block lesson experience.
                // If audio for tiles is missing, users may prefer Study Cards as the default — consider revisiting after content production catches up.
                context.push('/lesson/${widget.subcategoryId}');
              },
            ),
        ],
      ),
      body: listAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return AppEmptyState(
              title: 'No items found',
              description:
                  'We couldn\'t find any ${widget.kind.name}s in this section.',
            );
          }

          final width = MediaQuery.sizeOf(context).width;
          final int crossAxisCount;
          final double childAspectRatio;
          final double maxWidth;

          if (widget.kind == ContentKind.number) {
            if (width >= 600) {
              crossAxisCount = 5;
              childAspectRatio = 1.45;
              maxWidth = 960;
            } else {
              crossAxisCount = 3;
              childAspectRatio = 1.15;
              maxWidth = double.infinity;
            }
          } else if (widget.kind == ContentKind.letter) {
            if (width >= 1000) {
              crossAxisCount = 6;
              childAspectRatio = 1.5;
              maxWidth = 1040;
            } else if (width >= 600) {
              crossAxisCount = 4;
              childAspectRatio = 1.3;
              maxWidth = 860;
            } else {
              crossAxisCount = 3;
              childAspectRatio = 1.15;
              maxWidth = double.infinity;
            }
          } else {
            if (width >= 1000) {
              crossAxisCount = 5;
              childAspectRatio = 1.4;
              maxWidth = 1040;
            } else if (width >= 600) {
              crossAxisCount = 4;
              childAspectRatio = 1.3;
              maxWidth = 860;
            } else {
              crossAxisCount = 3;
              childAspectRatio = 1.15;
              maxWidth = double.infinity;
            }
          }

          final grid = GridView.builder(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: childAspectRatio,
              crossAxisSpacing: 12.0,
              mainAxisSpacing: 12.0,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _ContentGridTile(
                item: item,
                onTap: () => _handleTilePlay(item),
              );
            },
          );

          if (maxWidth.isFinite) {
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: grid,
              ),
            );
          }
          return grid;
        },
        loading: () => const AppLoadingState(type: AppLoadingType.page),
        error: (err, _) => AppErrorState(
          message: err.toString(),
          onRetry: () {
            ref.invalidate(
              contentListProvider((widget.kind, widget.subcategoryId)),
            );
          },
        ),
      ),
    );
  }
}

class _ContentGridTile extends ConsumerWidget {
  final ContentItem item;
  final VoidCallback onTap;

  const _ContentGridTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showTraceIcon = olChikiStrokes.containsKey(item.olChiki);

    final String glyphText = item.olChiki ?? item.title;

    return PressableScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Center Content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    glyphText,
                    style: TextStyle(
                      fontSize: item.olChiki != null ? 36 : 24,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.primaryDark,
                      fontFamily: 'OlChiki',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    style: AppTypography.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            // Top-right conditional tracing icon
            if (showTraceIcon)
              Positioned(
                top: 0,
                right: 0,
                child: Semantics(
                  button: true,
                  label: AppLocalizations.of(
                    context,
                  )!.tracingPracticeGlyph(item.olChiki!),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      // Navigate to practice screen in trace mode
                      context.push(
                        '/practice/${Uri.encodeComponent(item.olChiki!)}/${Uri.encodeComponent(item.title)}?mode=trace',
                      );
                    },
                    child: Container(
                      // Margin widens the touch area around the small icon.
                      margin: const EdgeInsets.fromLTRB(16, 6, 6, 16),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.gesture_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
