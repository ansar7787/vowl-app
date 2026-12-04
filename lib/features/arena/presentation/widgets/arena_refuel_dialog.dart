import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_router.dart';

/// Clean, production-grade modal displayed when a player has insufficient coins
/// to enter a 1v1 Arena Duel. Features structured balance breakdown, human copy,
/// and design consistency across light, dark, and OLED midnight themes.
class ArenaRefuelDialog extends StatelessWidget {
  final int currentCoins;
  final int requiredCoins;
  final bool isPremium;
  final VoidCallback onWatchAd;
  final VoidCallback onCancel;
  final VoidCallback? onGoVip;

  const ArenaRefuelDialog({
    super.key,
    required this.currentCoins,
    this.requiredCoins = 30,
    this.isPremium = false,
    required this.onWatchAd,
    required this.onCancel,
    this.onGoVip,
  });

  static Future<bool?> show({
    required BuildContext context,
    required int currentCoins,
    int requiredCoins = 30,
    bool isPremium = false,
    required VoidCallback onWatchAd,
    VoidCallback? onGoVip,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ArenaRefuelDialog(
        currentCoins: currentCoins,
        requiredCoins: requiredCoins,
        isPremium: isPremium,
        onWatchAd: () {
          Navigator.of(ctx).pop(true);
          onWatchAd();
        },
        onCancel: () => Navigator.of(ctx).pop(false),
        onGoVip: () {
          final router = GoRouter.maybeOf(ctx) ?? GoRouter.maybeOf(context);
          Navigator.of(ctx).pop(false);
          if (onGoVip != null) {
            onGoVip();
          } else {
            router?.push(AppRouter.premiumRoute);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightSurface : Colors.white);
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate600;
    final borderColor = isDark
        ? AppColors.indigo500.withValues(alpha: 0.22)
        : AppColors.slate200;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onCancel();
      },
      child: Dialog(
        backgroundColor: cardBg,
        insetPadding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 24.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
          side: BorderSide(color: borderColor, width: 1.2.r),
        ),
        elevation: 16,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Coin Icon Badge
              Center(
                child: Container(
                  width: 48.r,
                  height: 48.r,
                  decoration: BoxDecoration(
                    color: AppColors.goldSolid.withValues(
                      alpha: isDark ? 0.16 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: AppColors.goldSolid.withValues(alpha: 0.35),
                      width: 1.0,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      LucideIcons.coins,
                      size: 24.r,
                      color: isDark ? AppColors.goldLight : AppColors.goldSolid,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),

              // 2. Direct Title & Concise Explanation
              Text(
                'Not Enough Coins',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              SizedBox(height: 5.h),
              Text(
                isPremium
                    ? 'Add 30 coins right away to enter a 1v1 match.'
                    : 'Watch a short video ad to get 30 coins and play.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w500,
                  color: textSecondary,
                  height: 1.35,
                ),
              ),
              SizedBox(height: 14.h),

              // 3. Structured Balance vs Entry Fee Card
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate900 : AppColors.slate50,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    // User Balance
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Your Balance',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            '$currentCoins coins',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.goldLight
                                  : AppColors.goldInk,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Divider
                    Container(width: 1.w, height: 28.h, color: borderColor),

                    // Required Stake
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Match Entry',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            '$requiredCoins coins',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),

              // 4. Primary Action Button (Solid Indigo, Modern Play Icon, Reward Chip)
              ScaleButton(
                onTap: onWatchAd,
                child: Container(
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isPremium
                            ? LucideIcons.zap
                            : Icons.play_circle_filled_rounded,
                        size: 20.sp,
                        color: Colors.white,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          isPremium ? 'Instant Coin Refill' : 'Watch Video Ad',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 9.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          '+30 coins',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (!isPremium) ...[
                SizedBox(height: 8.h),
                ScaleButton(
                  onTap: () {
                    if (onGoVip != null) {
                      onGoVip!();
                    } else {
                      final router = GoRouter.maybeOf(context);
                      Navigator.of(context).pop(false);
                      router?.push(AppRouter.premiumRoute);
                    }
                  },
                  child: Container(
                    constraints: BoxConstraints(minHeight: 44.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate900 : AppColors.slate50,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.10)
                            : AppColors.slate200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.sparkles,
                          size: 16.sp,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo500,
                        ),
                        SizedBox(width: 9.w),
                        Expanded(
                          child: Text(
                            'Remove Ads with VIP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          'Instant refills',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.indigo400
                                : AppColors.indigo500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              SizedBox(height: 10.h),

              // 5. Secondary Dismiss Action
              ScaleButton(
                onTap: onCancel,
                child: Container(
                  height: 40.h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.slate800.withValues(alpha: 0.65)
                        : AppColors.slate100,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    'Not Now',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
