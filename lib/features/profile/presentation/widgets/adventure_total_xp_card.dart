import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Highlight card displaying cumulative experience points and progress toward the next level.
class AdventureTotalXpCard extends StatelessWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Creates an [AdventureTotalXpCard] for [user].
  const AdventureTotalXpCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final trackBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final totalXP = user.totalExp;
    final currentLevel = user.level;
    final xpPerLevel = UserGameConstants.kXpPerLevel;
    final xpInCurrentLevel = xpPerLevel > 0
        ? (totalXP - ((currentLevel - 1) * xpPerLevel)).clamp(0, xpPerLevel)
        : 0;
    final progressToNext = xpPerLevel > 0
        ? (xpInCurrentLevel / xpPerLevel).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: EdgeInsets.all(AppSpacing.cardSpacious),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(
          color: isMidnight
              ? Colors.white.withValues(alpha: 0.12)
              : tokens.borderSubtle,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.2),
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Icon(
                  Icons.auto_fix_high_rounded,
                  color: isDark ? AppColors.indigo400 : AppColors.indigo500,
                  size: 32.r,
                ),
              ),
              SizedBox(width: 18.r),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'adventure.total_experience',
                        fallback: 'TOTAL EXPERIENCE',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w900,
                        color: isDark
                            ? AppColors.indigo400
                            : AppColors.indigo600,
                        letterSpacing: 2,
                      ),
                    ),
                    SizedBox(height: 2.r),
                    Text(
                      '${NumberFormat('#,###').format(totalXP)} XP',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: 4.r),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _getMotivationalText(context, user),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.slate400
                                  : AppColors.slate600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.insights_rounded,
                          size: 10.r,
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20.r),
          // ── Level progress bar ──
          Row(
            children: [
              Text(
                context.tr(
                  'adventure.level_label',
                  args: ['$currentLevel'],
                  fallback: 'LVL $currentLevel',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w900,
                  color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                ),
              ),
              SizedBox(width: 12.r),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6.r),
                  child: LinearProgressIndicator(
                    value: progressToNext,
                    backgroundColor: trackBg,
                    valueColor: AlwaysStoppedAnimation<Color>(indigoInk),
                    minHeight: 8.r,
                  ),
                ),
              ),
              SizedBox(width: 12.r),
              Text(
                '$xpInCurrentLevel/$xpPerLevel',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Dynamic motivational text based on real user data — avoids
  /// habituation from static encouragement (variable reward psychology).
  String _getMotivationalText(BuildContext context, UserEntity user) {
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todayXp = user.dailyXpHistory[todayKey] ?? 0;

    if (user.isDoubleXPActive) {
      return context.tr(
        'adventure.motivation_double_xp',
        fallback: '2X XP ACTIVE',
      );
    }
    if (todayXp > 0) {
      return context.tr(
        'adventure.motivation_today_xp',
        args: ['$todayXp'],
        fallback: '+$todayXp XP TODAY',
      );
    }
    if (user.currentStreak >= 7) {
      return context.tr(
        'adventure.motivation_streak',
        args: ['${user.currentStreak}'],
        fallback: '${user.currentStreak}-DAY STREAK',
      );
    }
    if (user.totalExp >= 10000) {
      return context.tr(
        'adventure.motivation_legendary',
        fallback: 'LEGENDARY EXPLORER',
      );
    }
    if (user.totalExp >= 5000) {
      return context.tr(
        'adventure.motivation_rising',
        fallback: 'RISING ADVENTURER',
      );
    }
    if (user.totalExp >= 1000) {
      return context.tr(
        'adventure.motivation_momentum',
        fallback: 'BUILDING MOMENTUM',
      );
    }
    return context.tr(
      'adventure.motivation_begin',
      fallback: 'YOUR JOURNEY BEGINS',
    );
  }
}
