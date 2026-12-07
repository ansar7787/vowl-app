import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:auto_size_text/auto_size_text.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color60a5fa = Color(0xFF60A5FA);
}

void _triggerSelectionHaptic() {
  try {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  } catch (_) {}
}

/// Bento grid layout presenting key profile statistics like streak, level, and gems.
class ProfileBentoStats extends StatelessWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Creates a [ProfileBentoStats] grid for [user].
  const ProfileBentoStats({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final xpProgress =
        ((user.totalExp % UserGameConstants.kXpPerLevel) /
                UserGameConstants.kXpPerLevel)
            .clamp(0.0, 1.0);

    final violetInk = isDark
        ? const Color(0xFF9366FF)
        : const Color(0xFF6D28D9);
    final crimsonInk = isDark
        ? const Color(0xFFFA6464)
        : const Color(0xFFDC2626);
    final blueInk = isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);

    return Column(
      children: [
        _BentoWideCard(
          title: context.tr(
            'profile.current_level_label',
            fallback: 'CURRENT LEVEL',
          ),
          value: context.tr(
            'profile.level_value',
            fallback: 'Lvl {0}',
            args: ['${user.level}'],
          ),
          subtitle: context.tr(
            'profile.tap_view_rank_details',
            fallback: 'Tap to view rank details',
          ),
          icon: Icons.workspace_premium_rounded,
          color: violetInk,
          onTap: () {
            _triggerSelectionHaptic();
            context.push(AppRouter.levelRoute);
          },
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            Expanded(
              child: _StatPod(
                title: context.tr(
                  'profile.vowl_treasury',
                  fallback: 'Vowl Treasury',
                ),
                value: '${user.coins}',
                iconWidget: VowlCoinIcon.stack(size: 26.r),
                color: isDark ? AppColors.goldLight : AppColors.goldInk,
                onTap: () {
                  _triggerSelectionHaptic();
                  context.push(AppRouter.questCoinsRoute);
                },
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: _StatPod(
                title: context.tr(
                  'profile.daily_streak',
                  fallback: 'Daily Streak',
                ),
                value: context.tr(
                  'profile.streak_days',
                  fallback: '{0} Days',
                  args: ['${user.currentStreak}'],
                ),
                icon: Icons.local_fire_department_rounded,
                color: crimsonInk,
                onTap: () {
                  _triggerSelectionHaptic();
                  context.push(AppRouter.streakRoute);
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        _BentoWideCard(
          title: context.tr(
            'profile.adventure_xp_label',
            fallback: 'ADVENTURE XP',
          ),
          value: context.tr(
            'profile.total_experience',
            fallback: 'Total Experience: {0}',
            args: ['${user.totalExp}'],
          ),
          icon: Icons.auto_awesome_rounded,
          color: blueInk,
          onTap: () {
            _triggerSelectionHaptic();
            context.push(AppRouter.adventureXPRoute);
          },
          bottomContent: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: AutoSizeText(
                      context.tr(
                        'profile.progress_to_level',
                        fallback: 'Progress to Level {0}',
                        args: ['${user.level + 1}'],
                      ),
                      maxLines: 1,
                      minFontSize: 11,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w800,
                        color: tokens.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '${(xpProgress * 100).toInt()}%',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w900,
                      color: blueInk,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              LayoutBuilder(
                builder: (context, trackConstraints) {
                  final trackWidth = trackConstraints.maxWidth;
                  return Stack(
                    children: [
                      Container(
                        height: 10.h,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white10
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      AnimatedContainer(
                        duration: 800.ms,
                        height: 10.h,
                        width: trackWidth * xpProgress,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.blue500,
                              _LocalPalette.color60a5fa,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BentoWideCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final Widget? bottomContent;

  const _BentoWideCard({
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.bottomContent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBorderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppTheme.borderLight);

    return Semantics(
      button: true,
      label: '$title, $value',
      hint: subtitle,
      child: ScaleButton(
        onTap: onTap,
        child: GlassTile(
          borderRadius: BorderRadius.circular(24.r),
          padding: EdgeInsets.all(AppSpacing.card),
          blur: 0,
          showShadow: false,
          glassOpacity: 1.0,
          borderColor: cardBorderColor,
          borderWidth: 1.0,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 28.r),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AutoSizeText(
                          title,
                          maxLines: 1,
                          minFontSize: 11,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                            color: color,
                            letterSpacing: 1.5,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        AutoSizeText(
                          value,
                          maxLines: 1,
                          minFontSize: 14,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w900,
                            color: tokens.textPrimary,
                          ),
                        ),
                        if (subtitle != null) ...[
                          SizedBox(height: 2.h),
                          AutoSizeText(
                            subtitle!,
                            maxLines: 1,
                            minFontSize: 11,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    isRtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: tokens.textSecondary.withValues(alpha: 0.55),
                    size: 28.r,
                  ),
                ],
              ),
              if (bottomContent != null) ...[
                SizedBox(height: 20.h),
                bottomContent!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPod extends StatelessWidget {
  final String title;
  final String value;
  final IconData? icon;
  final Widget? iconWidget;
  final Color color;
  final VoidCallback onTap;

  const _StatPod({
    required this.title,
    required this.value,
    this.icon,
    this.iconWidget,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBorderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppTheme.borderLight);

    return Semantics(
      button: true,
      label: '$title, $value',
      child: ScaleButton(
        onTap: onTap,
        child: GlassTile(
          borderRadius: BorderRadius.circular(24.r),
          padding: EdgeInsets.all(AppSpacing.card),
          blur: 0,
          showShadow: false,
          glassOpacity: 1.0,
          borderColor: cardBorderColor,
          borderWidth: 1.0,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: iconWidget ?? Icon(icon, color: color, size: 24.r),
                ),
                SizedBox(height: 12.h),
                AutoSizeText(
                  value,
                  maxLines: 1,
                  minFontSize: 14,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                AutoSizeText(
                  title,
                  maxLines: 1,
                  minFontSize: 11,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
