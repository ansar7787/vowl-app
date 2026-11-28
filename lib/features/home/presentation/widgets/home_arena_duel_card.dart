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

/// Compact 1v1 Arena discovery banner displayed on [HomeScreen].
///
/// Surfaces the user's Arena rank badge, match entry summary, 1-tap `Play 1v1`
/// quick match CTA, and tap-to-open Arena Hub navigation directly in the primary feed.
class HomeArenaDuelCard extends StatelessWidget {
  final UserEntity user;

  const HomeArenaDuelCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = isMidnight
        ? AppColors.indigo500.withValues(alpha: 0.25)
        : (isDark
              ? AppColors.indigo500.withValues(alpha: 0.22)
              : AppColors.indigo500.withValues(alpha: 0.18));
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate600;

    return GestureDetector(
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
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: borderColor, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(
                color: AppColors.indigo500.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.indigo500.withValues(alpha: 0.24),
                ),
              ),
              child: Icon(
                LucideIcons.swords,
                size: 19.r,
                color: isDark ? AppColors.indigo400 : AppColors.indigo500,
              ),
            ),
            SizedBox(width: 11.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6.w,
                    runSpacing: 4.h,
                    children: [
                      Text(
                        context.tr(
                          'arena.home_card_title',
                          fallback: '1v1 Duel Arena',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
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
                    context.tr(
                      'arena.home_card_subtitle',
                      fallback: '7-round live word battle · Win up to 60 coins',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10.w),
            ScaleButton(
              onTap: () => ArenaRoomActions.startQuickMatch(context, user),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.indigo500,
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Text(
                  context.tr('arena.play_cta', fallback: 'Play 1v1'),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
