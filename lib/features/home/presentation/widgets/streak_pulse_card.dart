import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/domain/utils/streak_domain_helper.dart';

/// Unified Clean Swiss Bento Habit Pulse + 28-Day (4x7) Consistency Matrix (`<= 255` lines).
class StreakPulseCard extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const StreakPulseCard({super.key, required this.user, required this.onHaptic});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final flameAccent = isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final streak = user.currentStreak;
    final securedToday = user.hasCompletedDailyGoal;
    final statusColor = securedToday ? emeraldAccent : (streak > 0 ? flameAccent : tokens.textSecondary);
    final matrix = StreakDomainHelper.build28DayMatrix(user);
    final locale = Localizations.localeOf(context).toString();
    final weekStart = matrix.days.take(7).toList(growable: false);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compact = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    final statusPillText = securedToday
        ? context.tr('streak.secured_today', fallback: 'Secured Today')
        : (streak > 0
              ? StreakDomainHelper.timeUntilMidnightLabel()
              : context.tr('streak.start_today_tag', fallback: 'Start Today'));

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    StreakDomainHelper.statusTitle(context, streak),
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: statusColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$streak ${streak == 1 ? 'Day' : 'Days'}',
                    softWrap: true,
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      height: 1.05,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: securedToday ? emeraldAccent : tokens.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      securedToday ? Icons.check_circle_rounded : Icons.schedule_rounded,
                      size: 14,
                      color: statusColor,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        statusPillText,
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!securedToday) ...[
            const SizedBox(height: 10),
            VowlBentoButton(
              label: streak > 0
                  ? context.tr('streak.extend_today_cta', fallback: 'Complete 1 Quest to Extend')
                  : context.tr('streak.start_quest_cta', fallback: 'Start Day 1 Quest'),
              backgroundColor: streak > 0 ? flameAccent : indigoAccent,
              trailingIcon: Icons.play_arrow_rounded,
              minHeight: 42,
              onTap: () { onHaptic(); context.go(AppRouter.gamesRoute); },
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.tr('streak.heatmap_28d', fallback: '28-Day Consistency'),
                      style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (user.level >= 50)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: emeraldAccent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              context.tr('streak.protected_badge', fallback: 'Lv.50 Safe'),
                              style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: Colors.white),
                            ),
                          ),
                        Text(
                          '${matrix.activeDaysPast28}/28d',
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: emeraldAccent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final d in weekStart)
                      Expanded(
                        child: Text(
                          DateFormat('E', locale).format(d).characters.first.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textDisabled),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (int w = 0; w < 4; w++) ...[
                  if (w > 0) const SizedBox(height: 5),
                  Row(
                    children: [
                      for (int col = 0; col < 7; col++) ...[
                        if (col > 0) const SizedBox(width: 5),
                        Expanded(
                          child: _DayCell(
                            day: matrix.days[w * 7 + col],
                            isActive: matrix.activeKeys.contains(
                              StreakDomainHelper.dateKey(matrix.days[w * 7 + col]),
                            ),
                            isToday:
                                StreakDomainHelper.dateKey(matrix.days[w * 7 + col]) ==
                                matrix.todayKey,
                            isFuture: matrix.days[w * 7 + col].isAfter(DateTime.now()),
                            activeColor: flameAccent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          const SizedBox(height: 8),
          if (compact)
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text('Shields ${user.streakFreezes}/${UserGameConstants.kMaxStreakShields}', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textSecondary)),
                Text(user.isDoubleXPActive ? '2x XP On' : '2x XP Off', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: user.isDoubleXPActive ? amberAccent : tokens.textSecondary)),
                Text(securedToday ? 'Today Done' : 'Today Due', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: statusColor)),
              ],
            )
          else
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(child: Text('Shields ${user.streakFreezes}/${UserGameConstants.kMaxStreakShields}', textAlign: TextAlign.center, style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]))),
                  VerticalDivider(width: 1, thickness: 1, color: tokens.divider),
                  Expanded(child: Text(user.isDoubleXPActive ? '2x XP Active' : '2x XP Off', textAlign: TextAlign.center, style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: user.isDoubleXPActive ? amberAccent : tokens.textSecondary))),
                  VerticalDivider(width: 1, thickness: 1, color: tokens.divider),
                  Expanded(child: Text(securedToday ? 'Today Done' : 'Today Due', textAlign: TextAlign.center, style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: statusColor))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool isActive;
  final bool isToday;
  final bool isFuture;
  final Color activeColor;

  const _DayCell({
    required this.day,
    required this.isActive,
    required this.isToday,
    required this.isFuture,
    required this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = isActive ? activeColor : (isFuture ? Colors.transparent : tokens.surface);
    final borderColor = isToday ? tokens.textPrimary : (isActive ? activeColor : tokens.border);

    return Semantics(
      label: '${day.month}/${day.day} ${isActive ? 'active' : 'inactive'}',
      child: Container(
        height: 22,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: borderColor, width: isToday ? 1.5 : 1.0),
        ),
        alignment: Alignment.center,
        child: isActive
            ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
            : Text(
                '${day.day}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
                  color: isFuture ? tokens.textDisabled : tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
      ),
    );
  }
}
