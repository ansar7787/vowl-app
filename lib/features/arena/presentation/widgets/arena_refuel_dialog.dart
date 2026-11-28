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
          Navigator.of(ctx).pop(false);
          if (onGoVip != null) {
            onGoVip();
          } else {
            try {
              GoRouter.of(ctx).push(AppRouter.premiumRoute);
            } catch (_) {}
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
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 22.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Coin Icon Badge
              Container(
                width: 48.r,
                height: 48.r,
                decoration: BoxDecoration(
                  color: AppColors.amber500.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    LucideIcons.coins,
                    size: 24.r,
                    color: AppColors.amber500,
                  ),
                ),
              ),
              SizedBox(height: 14.h),

              // 2. Direct, Natural Title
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
                            'Your balance',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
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
                              color: AppColors.amber500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Divider
                    Container(width: 1.w, height: 26.h, color: borderColor),

                    // Required Stake
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Entry fee',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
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
              SizedBox(height: 12.h),

              // 4. Concise, Human Subtitle
              Text(
                isPremium
                    ? 'As a VIP member, add 30 coins right away with no ads.'
                    : 'Watch a short video to get 30 coins.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w500,
                  color: textSecondary,
                  height: 1.35,
                ),
              ),

              SizedBox(height: 20.h),

              // 5. Primary Action Button
              ScaleButton(
                onTap: onWatchAd,
                child: Container(
                  height: 46.h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isPremium
                        ? AppColors.indigo500
                        : AppColors.amber500,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isPremium ? LucideIcons.crown : LucideIcons.video,
                        size: 16.sp,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          isPremium
                              ? 'VIP Instant Refuel (+30 coins)'
                              : 'Watch Video (+30 coins)',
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
                    ],
                  ),
                ),
              ),

              if (!isPremium) ...[
                SizedBox(height: 10.h),
                ScaleButton(
                  onTap: () {
                    if (onGoVip != null) {
                      onGoVip!();
                    } else {
                      Navigator.of(context).pop(false);
                      try {
                        GoRouter.of(context).push(AppRouter.premiumRoute);
                      } catch (_) {}
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.16 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppColors.indigo500.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.crown,
                          size: 14.sp,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo500,
                        ),
                        SizedBox(width: 6.w),
                        Flexible(
                          child: Text(
                            'Go VIP · Ad-Free & Instant Refills',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.indigo400
                                  : AppColors.indigo500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              SizedBox(height: 10.h),

              // 6. Secondary Dismiss Action
              ScaleButton(
                onTap: onCancel,
                child: Container(
                  height: 36.h,
                  alignment: Alignment.center,
                  child: Text(
                    'Cancel',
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
