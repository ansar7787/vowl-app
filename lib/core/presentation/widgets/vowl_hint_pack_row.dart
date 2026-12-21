import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_hint_store_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Matte Playful-Crisp row item inside [VowlHintStoreCard].
class VowlHintPackRow extends StatelessWidget {
  final VowlHintPack pack;
  final int userCoins;
  final VoidCallback onTap;

  const VowlHintPackRow({
    super.key,
    required this.pack,
    required this.userCoins,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final canAfford = userCoins >= pack.cost;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final emeraldInk = isDark ? AppColors.emerald400 : const Color(0xFF047857);
    final deficit = pack.cost - userCoins;

    return VowlTactileCard(
      onTap: onTap,
      padding: EdgeInsets.all(14.r),
      borderRadius: 16.r,
      lipThickness: 2.0,
      enableShadow: false,
      backgroundColor: canAfford ? tokens.surface : tokens.surfaceVariant,
      borderColor: canAfford
          ? AppColors.goldSolid.withValues(alpha: isDark ? 0.35 : 0.40)
          : tokens.border,
      child: Row(
        children: [
          Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              color: canAfford
                  ? AppColors.goldSolid.withValues(alpha: isDark ? 0.16 : 0.12)
                  : tokens.border.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              pack.icon,
              size: 20.r,
              color: canAfford ? goldInk : tokens.textTertiary,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8.w,
                  runSpacing: 4.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      pack.name,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w800,
                        color: canAfford
                            ? tokens.textPrimary
                            : tokens.textSecondary,
                      ),
                    ),
                    if (pack.isBest)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF047857),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          context.tr(
                            'economy.best_value',
                            fallback: 'BEST VALUE',
                          ),
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  pack.subtitle,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w600,
                    color: pack.isBest ? emeraldInk : tokens.textSecondary,
                  ),
                ),
                if (!canAfford) ...[
                  SizedBox(height: 2.h),
                  Text(
                    context.tr(
                      'economy.need_x_more',
                      fallback: 'Need $deficit more',
                      args: [NumberFormat.decimalPattern().format(deficit)],
                    ),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: tokens.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: canAfford ? const Color(0xFFB45309) : tokens.surface,
              borderRadius: BorderRadius.circular(11.r),
              border: canAfford ? null : Border.all(color: tokens.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VowlCoinIcon(
                  size: 13.r,
                  color: canAfford ? Colors.white : tokens.textTertiary,
                ),
                SizedBox(width: 4.w),
                Text(
                  NumberFormat.decimalPattern().format(pack.cost),
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w900,
                    color: canAfford ? Colors.white : tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
