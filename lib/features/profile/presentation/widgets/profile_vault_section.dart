import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_feature_card.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color4f46e5 = Color(0xFF4F46E5);
}

/// Vault & Rewards section containing Ambassador referral tools, Key/Coin store,
/// and Premium membership perks.
class ProfileVaultSection extends StatelessWidget {
  /// Authenticated user entity.
  final UserEntity user;

  /// Creates a [ProfileVaultSection] for [user].
  const ProfileVaultSection({super.key, required this.user});

  void _triggerSelectionHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  void _triggerSuccessHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppTheme.borderLight);

    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final rawCode = user.referralCode?.trim() ?? '';
    final hasReferralCode = rawCode.isNotEmpty;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Ambassador / Invite Friends Card
          GlassTile(
            borderRadius: BorderRadius.circular(24.r),
            padding: EdgeInsets.all(AppSpacing.card),
            borderColor: borderColor,
            borderWidth: 1.0,
            blur: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  label: context.tr(
                    'profile.ambassador_title',
                    fallback: 'Invite Friends, Earn VIP',
                  ),
                  child: ScaleButton(
                    onTap: () {
                      _triggerSelectionHaptic();
                      context.push(AppRouter.referralRoute);
                    },
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.r),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.indigo600,
                                Color(0xFF4338CA),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14.r),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.indigo500.withValues(
                                  alpha: 0.25,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.card_giftcard_rounded,
                            color: Colors.white,
                            size: 20.r,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'profile.ambassador_program',
                                  fallback: 'INVITE & EARN',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w900,
                                  color: indigoInk,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                context.tr(
                                  'profile.ambassador_title',
                                  fallback: 'Invite Friends, Earn VIP',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w900,
                                  color: tokens.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : AppColors.slate100,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Hub',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppColors.slate200
                                      : AppColors.slate700,
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Icon(
                                isRtl
                                    ? Icons.arrow_back_ios_new_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: 10.r,
                                color: tokens.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 12.h),

                // Mutual Perk Callout Pill
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500.withValues(
                      alpha: isDark ? 0.14 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.indigo500.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 14.r,
                        color: indigoInk,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'You both get +100 '),
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 2.w,
                                    ),
                                    child: Icon(
                                      LucideIcons.coins,
                                      size: 13.r,
                                      color: goldInk,
                                    ),
                                  ),
                                ),
                                const TextSpan(text: ' & 1 Day VIP'),
                              ],
                            ),
                            maxLines: 1,
                            semanticsLabel:
                                'You both get plus 100 coins and 1 Day VIP',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : AppColors.indigo950,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),

                // Dedicated Full-Width Invite Code Box
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'profile.your_referral_code',
                                fallback: 'YOUR INVITE CODE',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w900,
                                color: tokens.textSecondary,
                                letterSpacing: 0.7,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              hasReferralCode
                                  ? rawCode
                                  : context.tr(
                                      'profile.activate_invite_code',
                                      fallback: 'Tap Hub to activate',
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: hasReferralCode ? 17.sp : 14.sp,
                                fontWeight: FontWeight.w900,
                                letterSpacing: hasReferralCode ? 1.5 : 0.2,
                                color: indigoInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: hasReferralCode
                            ? context.tr('profile.copy', fallback: 'Copy')
                            : context.tr(
                                'profile.activate_code_action',
                                fallback: 'Activate code',
                              ),
                        child: ScaleButton(
                          onTap: () {
                            if (!hasReferralCode) {
                              _triggerSelectionHaptic();
                              context.push(AppRouter.referralRoute);
                              return;
                            }
                            try {
                              Clipboard.setData(ClipboardData(text: rawCode));
                            } catch (_) {}
                            _triggerSuccessHaptic();
                            CustomSnackBar.show(
                              context: context,
                              message: context.tr(
                                'profile.code_copied',
                                fallback: 'Invite code copied to clipboard!',
                              ),
                              type: CustomSnackBarType.success,
                            );
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              color: indigoInk.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10.r),
                              border: Border.all(
                                color: indigoInk.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  hasReferralCode
                                      ? Icons.copy_rounded
                                      : Icons.open_in_new_rounded,
                                  color: indigoInk,
                                  size: 14.r,
                                ),
                                SizedBox(width: 5.w),
                                Text(
                                  hasReferralCode
                                      ? context.tr(
                                          'profile.copy',
                                          fallback: 'Copy',
                                        )
                                      : context.tr(
                                          'profile.get_code',
                                          fallback: 'Get Code',
                                        ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w900,
                                    color: indigoInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),

                // Bottom Action Bar: Share Link & Monthly Cup Standing
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Semantics(
                        button: true,
                        label: context.tr(
                          'common.share',
                          fallback: 'Share Link',
                        ),
                        child: ScaleButton(
                          onTap: () async {
                            _triggerSelectionHaptic();
                            if (!hasReferralCode) {
                              context.push(AppRouter.referralRoute);
                              return;
                            }
                            try {
                              await SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      'Practice English with me on Vowl! Use my invite code $rawCode to unlock 100 Bonus Coins and 1 Day of VIP access:\n${AppUrls.invite(rawCode)}',
                                  subject: 'Join me on Vowl!',
                                ),
                              );
                            } catch (_) {}
                          },
                          child: Container(
                            height: 38.h,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.indigo600,
                                  Color(0xFF4338CA),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12.r),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.indigo500.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(width: 8.w),
                                  Icon(
                                    Icons.share_rounded,
                                    color: Colors.white,
                                    size: 14.r,
                                  ),
                                  SizedBox(width: 5.w),
                                  Text(
                                    context.tr(
                                      'common.share',
                                      fallback: 'Share Link',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      flex: 4,
                      child: Semantics(
                        button: true,
                        label: user.totalReferralsCount > 0
                            ? '${user.totalReferralsCount} Joined · Cup'
                            : 'Monthly Cup',
                        child: ScaleButton(
                          onTap: () {
                            _triggerSelectionHaptic();
                            context.push(AppRouter.referralRoute, extra: 1);
                          },
                          child: Container(
                            height: 38.h,
                            padding: EdgeInsets.symmetric(horizontal: 8.w),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : AppColors.slate100,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(color: tokens.border),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.emoji_events_rounded,
                                    color: goldInk,
                                    size: 15.r,
                                  ),
                                  SizedBox(width: 5.w),
                                  Text(
                                    user.totalReferralsCount > 0
                                        ? '${user.totalReferralsCount} Joined • Cup'
                                        : 'Monthly Cup',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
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
          SizedBox(height: 16.h),

          // 2. Coin Store / Golden Keys Banner
          if (user.isPremium)
            ProfileFeatureCard(
              iconContent: Icon(
                LucideIcons.coins,
                color: Colors.white,
                size: 24.r,
                shadows: const [
                  Shadow(
                    color: AppColors.goldShadow,
                    offset: Offset(0, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
              color: AppColors.goldSolid,
              shadowColor: AppColors.amber500,
              title: context.tr('store.title', fallback: 'Coin Store'),
              subtitle: context.tr(
                'store.subtitle',
                fallback: 'Get coin packs to power up your progress!',
              ),
              onTap: () {
                _triggerSelectionHaptic();
                PremiumStoreBottomSheet.show(context: context);
              },
            )
          else
            ProfileFeatureCard(
              iconContent: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.key_rounded,
                    color: AppColors.slate900,
                    size: 20.r,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '${user.keys}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w900,
                      color: AppColors.slate900,
                    ),
                  ),
                ],
              ),
              color: AppColors.amber400,
              shadowColor: AppColors.amber500,
              title: context.tr(
                'profile.golden_keys_title',
                fallback: 'Golden Keys',
              ),
              subtitle: context.tr(
                'profile.golden_keys_subtitle',
                fallback: 'Get more keys to unlock gates instantly!',
              ),
              onTap: () {
                _triggerSelectionHaptic();
                KeyShopBottomSheet.show(context: context);
              },
            ),
          SizedBox(height: 16.h),

          // 3. Premium Active Perks or Upgrade Banner
          if (user.isPremium)
            ProfileFeatureCard(
              iconContent: const Icon(
                Icons.verified_rounded,
                color: Colors.white,
                size: 24,
              ),
              color: const Color(0xFF059669),
              shadowColor: const Color(0xFF047857),
              title: context.tr(
                'profile.premium_active',
                fallback: 'Premium Active',
              ),
              subtitle: context.tr(
                'profile.premium_active_subtitle',
                fallback:
                    'Unlimited lives, double streak protection & VIP perks.',
              ),
              onTap: () {
                _triggerSelectionHaptic();
                context.push(AppRouter.premiumRoute);
              },
            )
          else
            ProfileFeatureCard(
              iconContent: const Icon(
                Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 24,
              ),
              color: AppColors.indigo600,
              shadowColor: _LocalPalette.color4f46e5,
              title: context.tr(
                'profile.upgrade_to_premium',
                fallback: 'UPGRADE TO PREMIUM',
              ),
              subtitle: context.tr(
                'profile.upgrade_to_premium_subtitle',
                fallback:
                    'Unlock all features, remove limits & enjoy VIP gifts.',
              ),
              onTap: () {
                _triggerSelectionHaptic();
                context.push(AppRouter.premiumRoute);
              },
            ),
        ],
      ),
    );
  }
}
