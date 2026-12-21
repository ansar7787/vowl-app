import 'package:flutter/material.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/report_continue_quest_row.dart';

/// Hairline active-quests resume ledger & newcomer launch card for `/progress-dashboard`.
class ReportContinueLearningSection extends StatelessWidget {
  final UserEntity user;
  const ReportContinueLearningSection({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final activeGames = _resolveActiveGames(user, isDark: isDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('report.continue_learning', fallback: 'CONTINUE LEARNING'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (activeGames.isNotEmpty)
                Text(
                  '${activeGames.length} Recent',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (activeGames.isEmpty)
          ReportNewcomerStarterCard(user: user, indigoAccent: indigoAccent)
        else
          VowlBentoCard(
            padding: EdgeInsets.zero,
            borderRadius: 18,
            child: Column(
              children: [
                for (int i = 0; i < activeGames.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: tokens.border),
                  ReportContinueQuestRow(game: activeGames[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }

  List<ReportActiveQuestItem> _resolveActiveGames(UserEntity user, {required bool isDark}) {
    final items = <ReportActiveQuestItem>[];
    for (final subtype in GameSubtype.values) {
      final total = CurriculumManifest.getLevels(subtype.name);
      final rawCompleted = user.completedLevels[subtype.name]?.length ?? 0;
      final completed = total > 0 ? rawCompleted.clamp(0, total) : rawCompleted;
      if (completed <= 0) continue;

      final mastered = total > 0 && completed >= total;
      final currentLevel = mastered ? total : completed + 1;
      final theme = LevelThemeHelper.getTheme(subtype.name, isDark: isDark);
      final accent = CategoryColors.accessibleAccent(
        LevelThemeHelper.getCategoryBaseColor(subtype.category.name),
        isDark: isDark,
      );
      items.add(
        ReportActiveQuestItem(
          gameName: subtype.name,
          categorySerialized: subtype.category.serializedName,
          title: theme.title,
          icon: theme.icon,
          accent: accent,
          completedCount: completed,
          totalLevels: total > 0 ? total : completed,
          currentLevel: currentLevel,
          isMastered: mastered,
        ),
      );
    }

    final recentTypes = <String>[];
    for (final activity in user.recentActivities) {
      if (activity['type'] == 'quest') {
        final name = activity['gameType'] as String?;
        if (name != null && !recentTypes.contains(name)) recentTypes.add(name);
      }
    }

    items.sort((a, b) {
      final aIdx = recentTypes.indexOf(a.gameName);
      final bIdx = recentTypes.indexOf(b.gameName);
      if (aIdx != -1 && bIdx != -1) return aIdx.compareTo(bIdx);
      if (aIdx != -1) return -1;
      if (bIdx != -1) return 1;
      return b.completedCount.compareTo(a.completedCount);
    });
    return items.take(4).toList();
  }
}
