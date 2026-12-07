import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

/// Floating quick-action HUD strip positioned directly beneath the Hero Passport.
///
/// Features a balanced 4-pod layout:
/// 1. **Coins Pod**: Displays user coins; taps directly into the dedicated Coins Screen (`/coins-details`).
/// 2. **Keys / Premium Store Pod**: For standard users, displays keys and opens `KeyShopBottomSheet`;
///    for premium users, keys are hidden and replaced with `Icons.storefront_rounded` opening `PremiumStoreBottomSheet`.
/// 3. **Daily Streak Pod**: Displays active streak; taps into the Streak Screen (`/streak`).
/// 4. **VIP / Daily Reward**: 1-tap claim pill when available, or instant VIP status / upgrade navigation.
class ProfileQuickActionHud extends StatefulWidget {
  /// Authenticated user entity.
  final UserEntity user;

  /// Creates a [ProfileQuickActionHud] for [user].
  const ProfileQuickActionHud({super.key, required this.user});

  @override
  State<ProfileQuickActionHud> createState() => _ProfileQuickActionHudState();
}

class _ProfileQuickActionHudState extends State<ProfileQuickActionHud> {
  bool _awaitingVipClaim = false;

  EconomyBloc? _maybeReadEconomyBloc(BuildContext context) {
    try {
      return context.read<EconomyBloc>();
    } catch (_) {
      return null;
    }
  }

  void _triggerSelectionHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  void _triggerLightHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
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

  void _triggerErrorHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().error();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppTheme.borderLight);
    final isVipReady = user.isVipGiftAvailable;

    final amberInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final amberGraphic = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final flameInk = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);
    final economyBloc = _maybeReadEconomyBloc(context);

    final hudContent = Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Row(
        children: [
          // 1. Coins Pod -> Navigates to Official Coins Screen
          Expanded(
            child: _buildHudPod(
              context: context,
              borderColor: borderColor,
              onTap: () {
                _triggerSelectionHaptic();
                context.push(AppRouter.questCoinsRoute);
              },
              iconWidget: VowlCoinIcon(size: 17.r),
              label: '${user.coins}',
              labelColor: tokens.textPrimary,
              semanticsLabel: 'Coins: ${user.coins}',
            ),
          ),
          SizedBox(width: 6.w),

          // 2. Keys Pod (Standard) / Premium Store Pod (Premium)
          Expanded(
            child: user.isPremium
                ? _buildHudPod(
                    context: context,
                    borderColor: borderColor,
                    onTap: () {
                      _triggerSelectionHaptic();
                      PremiumStoreBottomSheet.show(
                        context: context,
                      );
                    },
                    icon: Icons.storefront_rounded,
                    iconColor: amberGraphic,
                    label: context.tr('profile.store', fallback: 'Store'),
                    labelColor: amberInk,
                    semanticsLabel: context.tr(
                      'profile.premium_store',
                      fallback: 'Premium Store',
                    ),
                  )
                : _buildHudPod(
                    context: context,
                    borderColor: borderColor,
                    onTap: () {
                      _triggerSelectionHaptic();
                      KeyShopBottomSheet.show(
                        context: context,
                      );
                    },
                    icon: Icons.key_rounded,
                    iconColor: amberGraphic,
                    label: '${user.keys}',
                    labelColor: amberInk,
                    semanticsLabel: 'Keys: ${user.keys}',
                  ),
          ),
          SizedBox(width: 6.w),

          // 3. Daily Streak Pod -> Navigates to Streak Screen
          Expanded(
            child: _buildHudPod(
              context: context,
              borderColor: borderColor,
              onTap: () {
                _triggerSelectionHaptic();
                context.push(AppRouter.streakRoute);
              },
              icon: Icons.local_fire_department_rounded,
              iconColor: flameInk,
              label: '${user.currentStreak}d',
              labelColor: tokens.textPrimary,
              semanticsLabel: 'Streak: ${user.currentStreak} days',
            ),
          ),
          SizedBox(width: 6.w),

          // 4. VIP / Daily Gift Action Pill
          Expanded(
            child: _buildVipPod(
              context: context,
              borderColor: borderColor,
              isVipReady: isVipReady,
              economyBloc: economyBloc,
            ),
          ),
        ],
      ),
    );

    if (economyBloc == null) {
      return hudContent;
    }

    return BlocListener<EconomyBloc, EconomyState>(
      bloc: economyBloc,
      listenWhen: (prev, curr) =>
          _awaitingVipClaim &&
          !curr.isLoading &&
          (curr.message != null || prev.isLoading),
      listener: (context, economyState) {
        if (!_awaitingVipClaim) return;
        _awaitingVipClaim = false;
        final errorMsg = economyState.message;
        if (errorMsg != null && errorMsg.isNotEmpty) {
          _triggerErrorHaptic();
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              errorMsg,
              fallback: 'Could not claim VIP bonus right now. Please try again.',
            ),
            type: CustomSnackBarType.error,
          );
        } else {
          _triggerSuccessHaptic();
          try {
            if (di.sl.isRegistered<SoundService>()) {
              di.sl<SoundService>().playCoinTally(count: 6);
            }
          } catch (_) {}
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'profile.vip_gift_claimed',
              fallback: 'Claimed +100 VIP bonus coins!',
            ),
            type: CustomSnackBarType.success,
          );
        }
        if (mounted) setState(() {});
      },
      child: hudContent,
    );
  }

  Widget _buildHudPod({
    required BuildContext context,
    required Color borderColor,
    required VoidCallback onTap,
    IconData? icon,
    Widget? iconWidget,
    Color? iconColor,
    required String label,
    required Color labelColor,
    required String semanticsLabel,
  }) {
    assert(icon != null || iconWidget != null);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final podBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.midnightNavy
              : Colors.black.withValues(alpha: 0.035));

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: ScaleButton(
        onTap: onTap,
        child: Container(
          height: 42.h,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 6.w),
          decoration: BoxDecoration(
            color: podBg,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              iconWidget ?? Icon(icon, color: iconColor, size: 16.r),
              SizedBox(width: 4.5.w),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w900,
                      color: labelColor,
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

  Widget _buildVipPod({
    required BuildContext context,
    required Color borderColor,
    required bool isVipReady,
    required EconomyBloc? economyBloc,
  }) {
    final user = widget.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final podBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.midnightNavy
              : Colors.black.withValues(alpha: 0.035));
    final amberInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final amberGraphic = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;

    if (isVipReady) {
      final isBusy = _awaitingVipClaim || (economyBloc?.state.isLoading ?? false);
      final shouldAnimate = !isBusy && !VowlMotion.shouldReduceMotion(context);
      final containerWidget = Container(
        height: 42.h,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 6.w),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.goldGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.gold.withValues(alpha: 0.45),
            width: 1.0,
          ),
        ),
        child: isBusy
            ? SizedBox(
                width: 16.r,
                height: 16.r,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.sparkles,
                    color: Colors.white,
                    size: 14.r,
                    shadows: const [
                      Shadow(
                        color: AppColors.goldShadow,
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                  SizedBox(width: 3.5.w),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '+100',
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                              color: AppColors.goldShadow,
                              offset: Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      );

      return Semantics(
        button: true,
        label: 'Claim Daily VIP Reward +100 Coins',
        child: ScaleButton(
          onTap: isBusy
              ? null
              : () {
                  if (economyBloc == null) return;
                  _triggerLightHaptic();
                  setState(() => _awaitingVipClaim = true);
                  economyBloc.add(const EconomyClaimVipGiftRequested());
                },
          child: shouldAnimate
              ? containerWidget
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(
                      begin: const Offset(1.0, 1.0),
                      end: const Offset(1.03, 1.03),
                      duration: 800.ms,
                    )
              : containerWidget,
        ),
      );
    }

    return Semantics(
      button: true,
      label: user.isPremium ? 'VIP Active' : 'Upgrade to VIP',
      child: ScaleButton(
        onTap: () {
          if (!user.isPremium) {
            _triggerSelectionHaptic();
            context.push(AppRouter.premiumRoute);
          } else {
            _triggerLightHaptic();
            CustomSnackBar.show(
              context: context,
              message: context.tr(
                'profile.vip_gift_already_claimed',
                fallback: 'Daily VIP reward claimed! Come back tomorrow.',
              ),
              type: CustomSnackBarType.info,
            );
          }
        },
        child: Container(
          height: 42.h,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 6.w),
          decoration: BoxDecoration(
            color: (user.isPremium && !isDark) ? AppColors.amber100 : podBg,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: (user.isPremium && !isDark)
                  ? AppColors.amber400
                  : borderColor,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                user.isPremium
                    ? Icons.verified_rounded
                    : Icons.workspace_premium_rounded,
                color: user.isPremium ? amberGraphic : indigoInk,
                size: 15.r,
              ),
              SizedBox(width: 4.w),
              Flexible(
                child: AutoSizeText(
                  user.isPremium
                      ? 'VIP'
                      : context.tr('profile.upgrade_short', fallback: 'VIP'),
                  maxLines: 1,
                  minFontSize: 11,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: user.isPremium ? amberInk : indigoInk,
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
