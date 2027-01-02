import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/providers/local_settings_provider.dart';
import '../../../../shared/utils/localized_content.dart';
import '../../../../shared/widgets/bento_grid.dart';
import '../../../../shared/models/catalog/category_entity.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_colors.dart';

// ═══════════════════════════════════════════════════════════
// BENTO CONTENT GRID — category cards
// ═══════════════════════════════════════════════════════════
class HomeContentGrid extends StatelessWidget {
  final bool isDark;
  final int cols;
  final List<CategoryEntity> categories;

  const HomeContentGrid({
    super.key,
    required this.isDark,
    required this.cols,
    required this.categories,
  });

  static const _categoryGradients = [
    [AppColors.accentPurple, AppColors.accentPurple],
    [AppColors.accentOchre, AppColors.accentOchreDark],
    [AppColors.primary, AppColors.primaryDark],
    [AppColors.accentTerracotta, AppColors.accentTerracottaDark],
    [AppColors.accentPurple, AppColors.accentPurple],
  ];

  Widget _buildCategoryCard(CategoryEntity cat, int catIndex) {
    final grad = _categoryGradients[catIndex % _categoryGradients.length];
    return AnimatedBentoChild(
      index: 6 + catIndex,
      child: _BentoCategoryCard(category: cat, gradientColors: grad),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = 14.0;

    final catCards = List.generate(
      categories.length,
      (i) => _buildCategoryCard(categories[i], i),
    );

    return _buildCategoryRows(catCards, cols, gap);
  }

  Widget _buildCategoryRows(List<Widget> cards, int cols, double gap) {
    final rows = <Widget>[];

    for (var i = 0; i < cards.length; i += cols) {
      final rowItems = cards.skip(i).take(cols).toList();
      // A lone last tile spans the row instead of leaving an empty half.
      rows.add(
        SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < rowItems.length; j++) ...[
                if (j > 0) SizedBox(width: gap),
                Expanded(child: rowItems[j]),
              ],
            ],
          ),
        ),
      );
      if (i + cols < cards.length) {
        rows.add(SizedBox(height: gap));
      }
    }

    return Column(children: rows);
  }
}

// ═══════════════════════════════════════════════════════════
// BENTO CATEGORY CARD — individual learning path tile
// ═══════════════════════════════════════════════════════════
class _BentoCategoryCard extends ConsumerWidget {
  final CategoryEntity category;
  final List<Color> gradientColors;

  const _BentoCategoryCard({
    required this.category,
    required this.gradientColors,
  });

  IconData _getIcon() {
    switch (category.iconName) {
      case 'alphabet':
        return Icons.abc_rounded;
      case 'numbers':
        return Icons.calculate_rounded;
      case 'words':
        return Icons.forum_rounded;
      case 'sentences':
        return Icons.chat_rounded;
      case 'stories':
        return Icons.auto_stories_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scriptMode = ref.watch(effectiveScriptModeProvider);
    final primaryTitle = primaryLocalizedText(
      olChiki: category.titleOlChiki,
      latin: category.titleLatin,
      scriptMode: scriptMode,
    );
    final secondaryTitle = secondaryLocalizedText(
      olChiki: category.titleOlChiki,
      latin: category.titleLatin,
      scriptMode: scriptMode,
    );

    // Keep label, focus and activation on the same accessible control.
    // Excluding the PressableScale subtree also excluded its tap action.
    return PressableScale(
      key: ValueKey('home_category_${category.id}'),
      semanticLabel: [primaryTitle, ?secondaryTitle].join(', '),
      onTap: () {
        final id = category.id;
        final isAlphabet =
            id == 'cat_alphabets' || id == 'cat_letters' || id == 'letters';
        if (isAlphabet) {
          context.push('/letter/standalone/all');
        } else {
          context.push('/lessons/${category.id}');
        }
      },
      child: BentoCell(
        padding: const EdgeInsets.all(18),
        borderRadius: 20,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.webBorder,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.webInk.withValues(alpha: 0.05),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                  spreadRadius: -12,
                ),
              ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: gradientColors[0].withValues(
                      alpha: isDark ? 0.22 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getIcon(),
                    // Lighten in dark mode: deep accents (the purple ABC)
                    // nearly vanished on the dark card.
                    color: isDark
                        ? Color.lerp(gradientColors[0], Colors.white, 0.35)
                        : gradientColors[0],
                    size: 21,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              primaryTitle,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: isDark ? Colors.white : AppColors.webInk,
                fontFamily: primaryLocalizedFontFamily(scriptMode),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (secondaryTitle != null) ...[
              const SizedBox(height: 3),
              Text(
                secondaryTitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'OlChiki',
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.webSlate,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
