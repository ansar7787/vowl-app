import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_helpers.dart';

/// Active quest progress item model for [ReportContinueLearningSection].
class ReportActiveQuestItem {
  final String gameName;
  final String categorySerialized;
  final String title;
  final IconData icon;
  final Color accent;
  final int completedCount;
  final int totalLevels;
  final int currentLevel;
  final bool isMastered;

  const ReportActiveQuestItem({
    required this.gameName,
    required this.categorySerialized,
    required this.title,
    required this.icon,
    required this.accent,
    required this.completedCount,
    required this.totalLevels,
    required this.currentLevel,
    required this.isMastered,
  });
}

/// Hairline row inside [ReportContinueLearningSection].
class ReportContinueQuestRow extends StatelessWidget {
  final ReportActiveQuestItem game;
  const ReportContinueQuestRow({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final fraction = game.totalLevels > 0 ? (game.completedCount / game.totalLevels).clamp(0.0, 1.0) : 0.0;
    final pct = (fraction * 100).round();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
          GoRouter.maybeOf(context)?.push(
            '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(game.categorySerialized)}&gameType=${Uri.encodeQueryComponent(game.gameName)}',
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: game.accent.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: game.accent.withValues(alpha: 0.25)),
                ),
                child: Icon(game.icon, size: 19, color: game.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                    ),
                    const SizedBox(height: 5),
                    VowlProgressBar(
                      progress: fraction,
                      height: 5,
                      activeColor: game.accent,
                      semanticsLabel: '${game.title} $pct%',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      game.isMastered
                          ? '${context.tr('category_games.mastered', fallback: 'Mastered')} · 100%'
                          : context.tr(
                              'report.level_progress',
                              fallback: 'Level ${game.currentLevel} · $pct% complete',
                              args: [game.currentLevel.toString(), pct.toString()],
                            ),
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: game.accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: game.accent.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(LucideIcons.play, size: 15, color: game.accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Starter CTA Bento card shown when a learner has zero completed levels yet.
class ReportNewcomerStarterCard extends StatelessWidget {
  final UserEntity user;
  final Color indigoAccent;

  const ReportNewcomerStarterCard({super.key, required this.user, required this.indigoAccent});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final target = ResumeTargetResolver.resolvePrimary(user);
    final starterName = target.subtype != null
        ? LevelThemeHelper.getTheme(target.subtype!.name, isDark: context.isDark).title
        : context.tr('report.first_quest', fallback: 'Vocabulary Starter');

    return VowlBentoCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: indigoAccent.withValues(alpha: context.isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(LucideIcons.compass, size: 19, color: indigoAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      starterName,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                    ),
                    Text(
                      context.tr('report.no_games_yet', fallback: 'Start your first quest to build pillar stats.'),
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          VowlBentoButton(
            label: context.tr('report.start_first_lesson', fallback: 'Start Lesson 1'),
            backgroundColor: indigoAccent,
            onTap: () => ContinueLearningHelpers.launchPrimaryTarget(
              context,
              user: user,
              target: target,
              shouldPlayStreakFlame: false,
            ),
          ),
        ],
      ),
    );
  }
}
