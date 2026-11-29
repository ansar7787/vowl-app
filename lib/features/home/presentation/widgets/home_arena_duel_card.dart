import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/presentation/pages/arena_stats_screen.dart';
import 'package:vowl/features/arena/presentation/utils/arena_room_actions.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Structured 1v1 Duel Arena card displayed directly below the stats shelf on
/// [HomeScreen].
///
/// Surfaces:
/// - Top row: Arena emblem, localized title + player rank badge, live duel
///   summary, and a clear stats-hub chevron (tapping anywhere on the card
///   opens [ArenaStatsScreen]).
/// - Footer strip: coin stakes / match record pills paired with a direct
///   1-tap `Play 1v1` CTA button ([ArenaRoomActions.startQuickMatch]).
class HomeArenaDuelCard extends StatelessWidget {
  final UserEntity user;

  const HomeArenaDuelCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final borderColor = isMidnight
        ? AppColors.indigo500.withValues(alpha: 0.28)
        : (isDark
              ? AppColors.indigo500.withValues(alpha: 0.24)
              : AppColors.indigo500.withValues(alpha: 0.16));
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate600;
    final dividerColor = isMidnight
        ? Colors.white.withValues(alpha: 0.08)
        : (isDark ? Colors.white.withValues(alpha: 0.07) : AppColors.slate100);

    final totalDuels = user.duelWins + user.duelLosses;
    final titleText = context.tr(
      'arena.home_card_title',
      fallback: '1v1 Duel Arena',
    );
    final subtitleText = context.tr(
      'arena.home_card_subtitle',
      fallback: 'Challenge players in 7 fast word rounds',
    );
    final stakesText = context.tr(
      'arena.home_stakes_short',
      fallback: 'Entry 30 · Win 50',
    );
    final playCtaText = context.tr('arena.play_cta', fallback: 'Play 1v1');
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return RepaintBoundary(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (di.sl.isRegistered<HapticService>()) {
              di.sl<HapticService>().selection();
            }
            Navigator.of(
              context,
              rootNavigator: true,
            ).push(ArenaStatsScreen.route(user: user));
          },
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
            decoration: BoxDecoration(
              color: isMidnight
                  ? AppColors.midnightSurface
                  : (isDark ? const Color(0xFF141A29) : Colors.white),
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(color: borderColor, width: 1.0),
              boxShadow: [
                if (!isMidnight)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: '$titleText. $subtitleText',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 40.r,
                        height: 40.r,
                        decoration: BoxDecoration(
                          color: AppColors.indigo500,
                          borderRadius: BorderRadius.circular(13.r),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.indigo500.withValues(alpha: 0.26),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            LucideIcons.swords,
                            size: 18.r,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 7.w,
                              runSpacing: 4.h,
                              children: [
                                Text(
                                  titleText,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: textPrimary,
                                    height: 1.15,
                                  ),
                                ),
                                ArenaRankBadge.fromWins(
                                  duelWins: user.duelWins,
                                  compact: true,
                                  isDark: isDark,
                                ),
                              ],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              subtitleText,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                                color: textSecondary,
                                height: 1.22,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        width: 28.r,
                        height: 28.r,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.indigo500.withValues(
                            alpha: isDark ? 0.14 : 0.08,
                          ),
                        ),
                        child: Icon(
                          isRtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          size: 18.r,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo500,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 9.h),
                Container(height: 1, color: dividerColor),
                SizedBox(height: 9.h),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10.w,
                  runSpacing: 8.h,
                  children: [
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MetaPill(
                          icon: Icons.paid_rounded,
                          iconColor: AppColors.amber500,
                          text: stakesText,
                          textColor: isDark
                              ? AppColors.amber400
                              : AppColors.amber600,
                          backgroundColor: AppColors.amber500.withValues(
                            alpha: isDark ? 0.14 : 0.10,
                          ),
                          borderColor: AppColors.amber500.withValues(
                            alpha: isDark ? 0.28 : 0.22,
                          ),
                        ),
                        if (totalDuels > 0)
                          _MetaPill(
                            text: context.tr(
                              'arena.home_record',
                              args: [
                                '${user.duelWins}',
                                '${user.duelLosses}',
                              ],
                              fallback: '${user.duelWins}W · ${user.duelLosses}L',
                            ),
                            textColor: isDark
                                ? AppColors.emerald400
                                : AppColors.emerald600,
                            backgroundColor: AppColors.emerald500.withValues(
                              alpha: isDark ? 0.14 : 0.10,
                            ),
                            borderColor: AppColors.emerald500.withValues(
                              alpha: isDark ? 0.28 : 0.22,
                            ),
                          ),
                      ],
                    ),
                    Semantics(
                      button: true,
                      label: '$playCtaText. $stakesText',
                      child: ScaleButton(
                        onTap: () =>
                            ArenaRoomActions.startQuickMatch(context, user),
                        scaleDown: 0.96,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 34.h),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 13.w,
                              vertical: 7.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.indigo500,
                              borderRadius: BorderRadius.circular(12.r),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.indigo500.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.swords,
                                  size: 13.5.r,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 6.w),
                                Flexible(
                                  child: Text(
                                    playCtaText,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String text;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;

  const _MetaPill({
    this.icon,
    this.iconColor,
    required this.text,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(9.r),
        border: Border.all(color: borderColor, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5.r, color: iconColor ?? textColor),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: textColor,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
