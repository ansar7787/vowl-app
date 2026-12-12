import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Top arcade strip for Mastery Story Builder: CEFR/Tier pills, rolling combo
/// streak counter, Story Title, and [SpeedChallengeTimer].
class StoryRushHeader extends StatelessWidget {
  final int level;
  final EliteMasteryQuest quest;
  final ThemeResult theme;
  final int timerSeconds;
  final GlobalKey<SpeedChallengeTimerState>? timerKey;
  final bool showTimer;
  final int comboStreak;
  final VoidCallback onTimeUp;

  const StoryRushHeader({
    super.key,
    required this.level,
    required this.quest,
    required this.theme,
    required this.timerSeconds,
    required this.timerKey,
    required this.showTimer,
    required this.comboStreak,
    required this.onTimeUp,
  });

  @override
  Widget build(BuildContext context) {
    final cefr = PhasedQuest.getCefrForLevel(level);
    final title = (quest.question != null && quest.question!.trim().isNotEmpty)
        ? quest.question!.trim()
        : 'Build the Story';
    final tier =
        (quest.difficultyTier != null &&
            quest.difficultyTier!.trim().isNotEmpty)
        ? quest.difficultyTier!.trim()
        : 'Story Rush';

    return Container(
      key: const Key('mastery_rush_header'),
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: ElitePhaseHelper.heroCardDecoration(
        context,
        accentColor: theme.primaryColor,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PillBadge(
                label: '$cefr • $tier',
                color: theme.primaryColor,
                textColor: ElitePhaseHelper.accentInk(
                  context,
                  AppColors.indigo400,
                  AppColors.indigo600,
                ),
              ),
              if (comboStreak > 0)
                _PillBadge(
                      key: const Key('mastery_combo_badge'),
                      label: '🔥 ${comboStreak + 1}x STREAK',
                      color: AppColors.amber500,
                      textColor: ElitePhaseHelper.accentInk(
                        context,
                        AppColors.amber400,
                        AppColors.amber600,
                      ),
                    )
                    .animate(key: ValueKey('combo_$comboStreak'))
                    .scale(begin: const Offset(0.85, 0.85), duration: 220.ms),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              color: ElitePhaseHelper.primaryInk(context),
            ),
          ),
          if (quest.instruction.trim().isNotEmpty) ...[
            SizedBox(height: 3.h),
            Text(
              quest.instruction.trim(),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5.sp,
                height: 1.35,
                color: ElitePhaseHelper.secondaryInk(context),
              ),
            ),
          ],
          if (showTimer) ...[
            SizedBox(height: 10.h),
            SpeedChallengeTimer(
              key: timerKey,
              durationSeconds: timerSeconds,
              primaryColor: theme.primaryColor,
              onTimeUp: onTimeUp,
            ),
          ],
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;

  const _PillBadge({
    super.key,
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.sp,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }
}
