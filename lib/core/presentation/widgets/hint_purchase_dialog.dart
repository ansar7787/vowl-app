import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Shared confirmation dialog for spending Vowl Coins on hints.
///
/// REFACTOR NOTE: this widget replaces two near-identical ~90-line private
/// methods, `_purchaseHint` + `_showSuccessSnackbar`, that were copy-pasted
/// between `adventure_level_screen.dart` and `quest_coins_screen.dart`
/// (duplicate code flagged under the Code Cleanliness / Shared Component
/// Strategy review). The two originals differed only in their title/body
/// copy and in some incidental button styling (one had button padding,
/// shape and entrance animation, the other didn't) - those differences are
/// now parameters, and the small styling gaps were closed by adopting the
/// more complete of the two original treatments for both call sites.
///
/// Suggested location if your project structure differs from this
/// assumption: `lib/core/presentation/widgets/hint_purchase_dialog.dart`
/// (promoted to `core` since 2+ features now use it).
class HintPurchaseDialog {
  const HintPurchaseDialog._();

  /// Shows the insufficient-funds toast and returns `false`, or shows the
  /// confirmation dialog and returns `true`. [onConfirm] is invoked (after
  /// the dialog is dismissed) only if the user confirms; it is the
  /// caller's responsibility to dispatch the relevant Bloc event there,
  /// since that differs per screen.
  static void show({
    required BuildContext context,
    required UserEntity user,
    required int cost,
    required int amount,
    required String Function(int amount) titleBuilder,
    required String Function(int cost, int amount) bodyBuilder,
    required VoidCallback onConfirm,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user.coins < cost) {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      }
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'economy.insufficient_coins',
          fallback: 'Not enough coins',
          args: ['$cost'],
        ),
        type: CustomSnackBarType.error,
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        final tokens = ctx.tokens;
        return Center(
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            constraints: BoxConstraints(maxWidth: 400.w),
            child: VowlTactileCard(
              borderRadius: 28.r,
              lipThickness: 3.0,
              padding: EdgeInsets.all(AppSpacing.cardSpacious),
              backgroundColor: tokens.surface,
              borderColor: tokens.border,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(18.r),
                      decoration: BoxDecoration(
                        color: AppColors.goldSolid.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lightbulb_rounded,
                        color: isDark ? AppColors.goldLight : AppColors.goldSolid,
                        size: 38.r,
                      ),
                    ).animate().scale(delay: 100.ms).fadeIn(),
                    SizedBox(height: 16.h),
                    Text(
                      titleBuilder(amount),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 19.sp,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      bodyBuilder(cost, amount),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        color: tokens.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: 26.h),
                    Row(
                      children: [
                        Expanded(
                          child: VowlTactileCard(
                            onTap: () => Navigator.of(ctx).pop(),
                            borderRadius: 14.r,
                            lipThickness: 2.0,
                            enableShadow: false,
                            padding: EdgeInsets.symmetric(
                              vertical: 13.h,
                              horizontal: 8.w,
                            ),
                            backgroundColor: tokens.surfaceVariant,
                            borderColor: tokens.border,
                            child: Center(
                              child: Text(
                                context
                                    .tr('common.cancel', fallback: 'CANCEL')
                                    .toUpperCase(),
                                softWrap: true,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textSecondary,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: VowlTactileButton(
                            label: context
                                .tr('common.confirm', fallback: 'Confirm')
                                .toUpperCase(),
                            backgroundColor: AppColors.gold,
                            lipColor: AppColors.goldLip,
                            borderRadius: 14.r,
                            expandWidth: true,
                            fontSize: 13.sp,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              onConfirm();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ).animate().scale(duration: 300.ms, curve: Curves.easeOutCubic).fadeIn(),
        );
      },
    );
  }

  /// The "+N hints" confirmation toast shown after a successful purchase.
  /// Both original call sites used byte-identical copy for this.
  static void showSuccessSnackbar(BuildContext context, int amount) {
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'economy.inventory_updated_hints',
        fallback: 'Hints added to your inventory!',
        args: ['$amount'],
      ),
      type: CustomSnackBarType.success,
    );
  }
}
