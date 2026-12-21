import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

/// Pure XP engine telemetry card showing cumulative XP, stacked multipliers, and today/week/level split.
class AdventureTotalXpCard extends StatelessWidget {
  final UserEntity user;
  const AdventureTotalXpCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final now = DateTime.now();
    final todayXp = user.dailyXpHistory[DateFormat('yyyy-MM-dd').format(now)] ?? 0;
    final startOfWeek = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    int weekXp = 0;
    for (int i = 0; i < 7; i++) {
      final d = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + i);
      weekXp += user.dailyXpHistory[DateFormat('yyyy-MM-dd').format(d)] ?? 0;
    }

    final multLabel = _resolveMultiplierLabel(user);
    final multColor = (user.hasPermanentXPBoost && user.isDoubleXPActive)
        ? emeraldAccent
        : (user.isDoubleXPActive
              ? indigoAccent
              : (user.hasPermanentXPBoost ? goldAccent : tokens.textSecondary));
    final hasBoost = user.isDoubleXPActive || user.hasPermanentXPBoost;
    final multBg = hasBoost ? multColor.withValues(alpha: isDark ? 0.18 : 0.10) : tokens.bentoCompartment;
    final nf = NumberFormat.decimalPattern();

    return VowlBentoCard(
      padding: EdgeInsets.zero,
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: indigoAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: indigoAccent.withValues(alpha: 0.28)),
                  ),
                  child: Icon(LucideIcons.zap, color: indigoAccent, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            context.tr('adventure.total_experience', fallback: 'EXPERIENCE ENGINE'),
                            softWrap: true,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textSecondary,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: multBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: hasBoost ? multColor.withValues(alpha: 0.30) : tokens.border,
                              ),
                            ),
                            child: Text(
                              multLabel,
                              softWrap: true,
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: multColor,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${nf.format(user.totalExp)} XP',
                        softWrap: true,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                          letterSpacing: -0.4,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          Container(
            color: tokens.bentoCompartment,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _MetricCell(
                      label: context.tr('adventure.today_upper', fallback: 'TODAY'),
                      value: '+${nf.format(todayXp)}',
                      valueColor: todayXp > 0 ? emeraldAccent : tokens.textPrimary,
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                  Expanded(
                    child: _MetricCell(
                      label: context.tr('adventure.week_upper', fallback: 'THIS WEEK'),
                      value: '+${nf.format(weekXp)}',
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                  Expanded(
                    child: InkWell(
                      onTap: () => GoRouter.maybeOf(context)?.push(AppRouter.levelRoute),
                      child: _MetricCell(
                        label: context.tr('adventure.level_upper', fallback: 'LEVEL'),
                        value: 'Lvl ${user.level}',
                        sub: ProfileRankHelper.resolveRankTitle(context, user.level),
                        trailingIcon: isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                        accent: indigoAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _resolveMultiplierLabel(UserEntity user) {
    final rem = _remainingLabel(user.doubleXPExpiry);
    if (user.hasPermanentXPBoost && user.isDoubleXPActive) {
      return rem != null ? '2.2x Stacked · $rem' : '2.2x Stacked';
    }
    if (user.isDoubleXPActive) return rem != null ? '2.0x Active · $rem' : '2.0x Active';
    if (user.hasPermanentXPBoost) return '${UserGameConstants.kPermanentXpBoostMultiplier}x Scroll';
    return '1.0x Base';
  }

  String? _remainingLabel(DateTime? expiry) {
    if (expiry == null) return null;
    final diff = expiry.difference(DateTime.now());
    if (diff.isNegative) return null;
    if (diff.inHours >= 1) return '${diff.inHours}h left';
    return '${diff.inMinutes.clamp(1, 59)}m left';
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;
  final IconData? trailingIcon;
  final Color? accent;

  const _MetricCell({
    required this.label,
    required this.value,
    this.sub,
    this.valueColor,
    this.trailingIcon,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accent ?? tokens.textSecondary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              if (trailingIcon != null) Icon(trailingIcon, size: 15, color: accent),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: valueColor ?? tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (sub != null) ...[
            const SizedBox(height: 1),
            Text(
              sub!,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700, color: accent ?? tokens.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
