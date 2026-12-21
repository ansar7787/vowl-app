import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/bento_level_node_tile.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Groups levels into scannable 5-level Swiss Bento milestone chapters.
class BentoLevelChapterList extends StatelessWidget {
  final int totalLevels;
  final int unlockedLevels;
  final List<int> completedList;
  final Map<String, int> starRatings;
  final bool isPremium;
  final Color accent;
  final ValueChanged<int> onTapLevel;
  final Key? activeChapterKey;

  const BentoLevelChapterList({
    super.key,
    required this.totalLevels,
    required this.unlockedLevels,
    required this.completedList,
    required this.starRatings,
    required this.isPremium,
    required this.accent,
    required this.onTapLevel,
    this.activeChapterKey,
  });

  BentoLevelStatus _resolveStatus(int level, int completedCount) {
    final bool isCompleted =
        completedList.contains(level) || level <= completedCount;
    if (isCompleted) return BentoLevelStatus.completed;
    final bool isNext = level == completedCount + 1;
    if (isNext && (level <= unlockedLevels || isPremium)) {
      return BentoLevelStatus.playable;
    }
    if (isNext && level > unlockedLevels && !isPremium) {
      return BentoLevelStatus.tollGate;
    }
    return BentoLevelStatus.locked;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final completedCount = completedList.length;

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final perRow = MediaQuery.sizeOf(context).width < 340 || scale >= 1.6
        ? 3
        : 5;

    final chapterCount = (totalLevels / 5).ceil();
    final activeLevel = (completedCount + 1).clamp(1, totalLevels > 0 ? totalLevels : 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int c = 0; c < chapterCount; c++) ...[
          if (c > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final start = c * 5 + 1;
              final end = ((c + 1) * 5).clamp(start, totalLevels);
              final isActiveChapter =
                  activeChapterKey != null && activeLevel >= start && activeLevel <= end;
              int chapterStars = 0;
              final maxChapterStars = (end - start + 1) * 3;
              for (int lvl = start; lvl <= end; lvl++) {
                chapterStars += starRatings['$lvl'] ?? 0;
              }
              return VowlBentoCard(
                key: isActiveChapter ? activeChapterKey : null,
                borderRadius: 16,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(
                              'games.chapter_range',
                              args: ['$start', '$end'],
                              fallback: 'Levels $start–$end',
                            ),
                            softWrap: true,
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: tokens.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Icon(Icons.star_rounded, size: 13, color: amberAccent),
                        const SizedBox(width: 3),
                        Text(
                          '$chapterStars/$maxChapterStars',
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (int rowStart = start;
                        rowStart <= end;
                        rowStart += perRow) ...[
                      if (rowStart > start) const SizedBox(height: 8),
                      Row(
                        children: [
                          for (int offset = 0; offset < perRow; offset++) ...[
                            if (offset > 0) const SizedBox(width: 8),
                            if (rowStart + offset <= end)
                              Expanded(
                                child: BentoLevelNodeTile(
                                  levelNumber: rowStart + offset,
                                  earnedStars:
                                      starRatings['${rowStart + offset}'] ?? 0,
                                  status: _resolveStatus(
                                    rowStart + offset,
                                    completedCount,
                                  ),
                                  accent: accent,
                                  onTap: () => onTapLevel(rowStart + offset),
                                ),
                              )
                            else
                              const Spacer(),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
