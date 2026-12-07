import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/usecases/add_golden_key.dart';
import 'package:vowl/features/auth/domain/usecases/purchase_golden_key.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Modal bottom sheet allowing users to purchase Golden Keys with coins,
/// watch rewarded ads within daily limits, or jump to the Store / Pro upgrade.
class KeyShopBottomSheet {
  const KeyShopBottomSheet._();

  static void show({
    required BuildContext context,
    Color primaryColor = Colors.amber,
  }) {
    final user = _tryReadAuthBloc(context)?.state.user;
    if (user?.isPremium == true) return;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (sheetContext) {
        return _KeyShopContent(
          parentContext: context,
          primaryColor: primaryColor,
        );
      },
    );
  }

  static AuthBloc? _tryReadAuthBloc(BuildContext context) {
    try {
      return context.read<AuthBloc>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}

class _KeyShopContent extends StatefulWidget {
  final BuildContext parentContext;
  final Color primaryColor;

  const _KeyShopContent({
    required this.parentContext,
    required this.primaryColor,
  });

  @override
  State<_KeyShopContent> createState() => _KeyShopContentState();
}

class _KeyShopContentState extends State<_KeyShopContent> {
  static const int _keyCost = 150;

  int _remainingClaims = RewardLimitService.maxClaimsPerDay;
  bool _isLoadingLimits = true;
  int _outOfAdsShake = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    try {
      final remaining = await RewardLimitService.getRemainingClaims('keys');
      if (!mounted) return;
      setState(() {
        _remainingClaims = remaining;
        _isLoadingLimits = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingLimits = false;
      });
    }
  }

  HapticService? get _haptic =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;

  AuthBloc? _tryReadAuthBloc(BuildContext context) {
    if (di.sl.isRegistered<AuthBloc>()) {
      return di.sl<AuthBloc>();
    }
    try {
      return context.read<AuthBloc>();
    } on ProviderNotFoundException {
      try {
        return widget.parentContext.read<AuthBloc>();
      } on ProviderNotFoundException {
        return null;
      }
    }
  }

  AuthBloc? _tryWatchAuthBloc(BuildContext context) {
    try {
      return context.watch<AuthBloc>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _reloadUserProfile() {
    _tryReadAuthBloc(context)?.add(const AuthReloadUser());
  }

  static Color _resolvePillBackground(Color accent) {
    final hsl = HSLColor.fromColor(accent);
    var current = accent;
    var lightness = hsl.lightness;
    while (_contrastWithWhite(current) < 4.5 && lightness > 0.14) {
      lightness = (lightness - 0.05).clamp(0.14, 1.0);
      current = hsl
          .withSaturation((hsl.saturation + 0.06).clamp(0.0, 1.0))
          .withLightness(lightness)
          .toColor();
    }
    return current;
  }

  static double _contrastWithWhite(Color bg) =>
      1.05 / (bg.computeLuminance() + 0.05);

  Color _resolveReadableAccent(Color accent, {required bool isDark}) {
    if (accent.computeLuminance() > 0.45) {
      return isDark ? AppColors.amber400 : const Color(0xFFB45309);
    }
    return accent;
  }

  Future<void> _onBuyWithCoins(int userCoins) async {
    if (_isProcessing) return;

    if (userCoins < _keyCost) {
      _haptic?.light();
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => ModernGameDialog(
          title: context.tr(
            'store.not_enough_coins_title',
            fallback: 'NOT ENOUGH COINS',
          ),
          description: context.tr(
            'store.not_enough_currency_desc',
            args: [
              '$_keyCost',
              context.tr('store.coins_lower', fallback: 'coins'),
            ],
            fallback: 'You need $_keyCost coins to get a key!',
          ),
          buttonText: context.tr(
            'games.keep_playing',
            fallback: 'KEEP PLAYING',
          ),
          isSuccess: false,
          onButtonPressed: () => Navigator.of(ctx).pop(),
        ),
      );
      return;
    }

    if (!di.sl.isRegistered<PurchaseGoldenKey>()) {
      _showPurchaseFailedDialog();
      return;
    }

    _haptic?.selection();
    setState(() => _isProcessing = true);

    try {
      final result = await di.sl<PurchaseGoldenKey>().call(
        const PurchaseGoldenKeyParams(cost: _keyCost),
      );
      if (!mounted) return;
      setState(() => _isProcessing = false);

      result.fold(
        (_) => _showPurchaseFailedDialog(),
        (_) {
          _reloadUserProfile();
          _haptic?.success();
          if (di.sl.isRegistered<SoundService>()) {
            di.sl<SoundService>().playCoinSparkle();
          }
          _showKeyGrantedDialog(
            title: context.tr('store.got_key_title', fallback: 'GOT A KEY!'),
          );
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showPurchaseFailedDialog();
    }
  }

  void _onWatchAdTap(bool isPremium) {
    if (_isProcessing) return;

    if (_remainingClaims <= 0) {
      _haptic?.light();
      setState(() => _outOfAdsShake++);
      showDialog(
        context: context,
        builder: (ctx) => ModernGameDialog(
          title: context.tr(
            'store.limit_reached_title',
            fallback: 'DAILY LIMIT REACHED',
          ),
          description: context.tr(
            'store.limit_reached_desc',
            fallback:
                'You have claimed all your free keys for today! Come back tomorrow or visit the Premium Store for unlimited access.',
          ),
          buttonText: context.tr('store.got_it', fallback: 'GOT IT'),
          isSuccess: false,
          onButtonPressed: () => Navigator.of(ctx).pop(),
          customIcon: Icon(
            Icons.lock_clock_rounded,
            color: AppColors.amber600,
            size: 48.sp,
          ),
        ),
      );
      return;
    }

    if (!di.sl.isRegistered<AdService>() || !di.sl.isRegistered<AddGoldenKey>()) {
      _showRewardFailedDialog();
      return;
    }

    _haptic?.selection();
    setState(() => _isProcessing = true);
    var rewardEarned = false;

    try {
      di.sl<AdService>().showRewardedAd(
        context: context,
        isPremium: isPremium,
        onUserEarnedReward: (_) {
          rewardEarned = true;
        },
        onDismissed: () async {
          if (!mounted) return;
          if (!rewardEarned) {
            setState(() => _isProcessing = false);
            return;
          }

          try {
            final result = await di.sl<AddGoldenKey>().call(
              const AddGoldenKeyParams(amount: 1),
            );

            if (result.isRight()) {
              await RewardLimitService.incrementClaimCount('keys');
              final nextRemaining = await RewardLimitService.getRemainingClaims(
                'keys',
              );
              if (mounted) {
                _remainingClaims = nextRemaining;
              }
            }

            if (!mounted) return;
            setState(() => _isProcessing = false);

            result.fold(
              (_) => _showRewardFailedDialog(),
              (_) {
                _reloadUserProfile();
                _haptic?.success();
                if (di.sl.isRegistered<SoundService>()) {
                  di.sl<SoundService>().playCoinSparkle();
                }
                _showKeyGrantedDialog(
                  title: context.tr(
                    'store.reward_unlocked_title',
                    fallback: 'REWARD UNLOCKED!',
                  ),
                );
              },
            );
          } catch (_) {
            if (!mounted) return;
            setState(() => _isProcessing = false);
            _showRewardFailedDialog();
          }
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showRewardFailedDialog();
    }
  }

  void _showPurchaseFailedDialog() {
    _haptic?.error();
    showDialog(
      context: context,
      builder: (ctx) => ModernGameDialog(
        title: context.tr(
          'store.purchase_failed_title',
          fallback: 'PURCHASE FAILED',
        ),
        description: context.tr(
          'store.purchase_failed_desc',
          fallback:
              'Something went wrong and your coins were not spent. Please try again.',
        ),
        buttonText: context.tr('common.ok', fallback: 'OK').toUpperCase(),
        isSuccess: false,
        onButtonPressed: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  void _showRewardFailedDialog() {
    _haptic?.error();
    showDialog(
      context: context,
      builder: (ctx) => ModernGameDialog(
        title: context.tr(
          'store.reward_failed_title',
          fallback: 'REWARD FAILED',
        ),
        description: context.tr(
          'store.reward_failed_desc',
          fallback:
              "We couldn't grant your reward. Please contact support if this keeps happening.",
        ),
        buttonText: context.tr('common.ok', fallback: 'OK').toUpperCase(),
        isSuccess: false,
        onButtonPressed: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  void _showKeyGrantedDialog({required String title}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Material(
        type: MaterialType.transparency,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ModernGameDialog(
              title: title,
              description: context.tr(
                'store.got_key_desc',
                fallback: 'You got a Golden Key!',
              ),
              buttonText: context.tr('store.awesome', fallback: 'AWESOME'),
              isSuccess: true,
              onButtonPressed: () {
                Navigator.of(ctx).pop();
                if (mounted && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
            const Positioned.fill(
              child: IgnorePointer(child: GameConfetti()),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final user =
        _tryWatchAuthBloc(context)?.state.user ??
        _tryReadAuthBloc(context)?.state.user;
    final isPremium = user?.isPremium ?? false;
    final userCoins = user?.coins ?? 0;
    final userKeys = user?.keys ?? 0;

    final sheetBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final readableAccent = _resolveReadableAccent(
      widget.primaryColor,
      isDark: isDark,
    );
    final ctaBg = _resolvePillBackground(widget.primaryColor);
    final canAfford = userCoins >= _keyCost;
    final bottomPadding = 24.h + MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: !_isProcessing,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!_isProcessing) Navigator.pop(context);
        },
        child: GestureDetector(
          onTap: () {},
          child: Container(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomPadding),
            decoration: BoxDecoration(
              color: sheetBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
              border: Border(
                top: BorderSide(
                  color: isMidnight
                      ? Colors.white.withValues(alpha: 0.14)
                      : tokens.borderSubtle,
                  width: 1.0,
                ),
              ),
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle + close header
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 40.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.slate700
                              : AppColors.slate300,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: ScaleButton(
                          onTap: _isProcessing
                              ? null
                              : () => Navigator.pop(context),
                          child: Container(
                            width: 34.r,
                            height: 34.r,
                            decoration: BoxDecoration(
                              color: isMidnight
                                  ? AppColors.midnightSurface
                                  : tokens.surfaceVariant,
                              shape: BoxShape.circle,
                              border: Border.all(color: tokens.borderSubtle),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              color: tokens.textSecondary,
                              size: 18.r,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),

                  // Key emblem badge
                  Container(
                    width: 82.r,
                    height: 82.r,
                    decoration: BoxDecoration(
                      color: readableAccent.withValues(
                        alpha: isDark ? 0.16 : 0.10,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: readableAccent.withValues(
                          alpha: isDark ? 0.35 : 0.25,
                        ),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.key_rounded,
                        size: 44.r,
                        color: readableAccent,
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),

                  Text(
                    context.tr(
                      'store.golden_key_title_short',
                      fallback: 'Golden Key',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    context.tr(
                      'store.golden_key_desc_short',
                      fallback: 'Unlocks map gates.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // Compact live balances strip
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10.w,
                    runSpacing: 6.h,
                    children: [
                      _BalancePill(
                        tokens: tokens,
                        isMidnight: isMidnight,
                        leading: VowlCoinIcon(size: 14.r),
                        label: NumberFormat.decimalPattern().format(userCoins),
                      ),
                      _BalancePill(
                        tokens: tokens,
                        isMidnight: isMidnight,
                        leading: Icon(
                          Icons.key_rounded,
                          size: 14.r,
                          color: readableAccent,
                        ),
                        label: '$userKeys',
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),

                  // Primary CTA: Buy Key with Coins (accessible fill + pure Colors.white foreground)
                  ScaleButton(
                    onTap: _isProcessing
                        ? null
                        : () => _onBuyWithCoins(userCoins),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      decoration: BoxDecoration(
                        color: canAfford ? ctaBg : AppColors.slate500,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      alignment: Alignment.center,
                      child: _isProcessing
                          ? VowlButtonSpinner(color: Colors.white, size: 22.r)
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                VowlCoinIcon(color: Colors.white, size: 19.r),
                                SizedBox(width: 8.w),
                                Text(
                                  context.tr(
                                    'store.buy_for_coins',
                                    args: ['$_keyCost'],
                                    fallback: '$_keyCost Coins',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 15.5.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  if (!isPremium) ...[
                    SizedBox(height: 12.h),

                    // Secondary Actions Row: Watch Ad + Store
                    Row(
                      children: [
                        Expanded(
                          child: ScaleButton(
                            onTap: _isProcessing
                                ? null
                                : () => _onWatchAdTap(isPremium),
                            child: ShakeableWrapper(
                              shakeCount: _outOfAdsShake,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  vertical: 12.h,
                                  horizontal: 10.w,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.surfaceVariant,
                                  borderRadius: BorderRadius.circular(14.r),
                                  border: Border.all(
                                    color: tokens.borderSubtle,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _isLoadingLimits
                                          ? Icons.hourglass_empty_rounded
                                          : _remainingClaims <= 0
                                          ? Icons.lock_clock_rounded
                                          : Icons.play_circle_fill_rounded,
                                      color: _remainingClaims <= 0
                                          ? tokens.textTertiary
                                          : tokens.textPrimary,
                                      size: 18.r,
                                    ),
                                    SizedBox(width: 6.w),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _isLoadingLimits
                                              ? context.tr(
                                                  'store.loading_ad',
                                                  fallback: 'Loading Ad...',
                                                )
                                              : _remainingClaims <= 0
                                              ? context.tr(
                                                  'store.out_of_ads_today',
                                                  fallback: 'Out of Ads Today',
                                                )
                                              : context.tr(
                                                  'store.watch_ad_key',
                                                  fallback: 'Watch Ad for Key',
                                                ),
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 13.5.sp,
                                            fontWeight: FontWeight.w700,
                                            color: _remainingClaims <= 0
                                                ? tokens.textTertiary
                                                : tokens.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: ScaleButton(
                            onTap: _isProcessing
                                ? null
                                : () {
                                    Navigator.pop(context);
                                    PremiumStoreBottomSheet.show(
                                      context: widget.parentContext,
                                    );
                                  },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                vertical: 12.h,
                                horizontal: 10.w,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surfaceVariant,
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.storefront_rounded,
                                    color: tokens.textPrimary,
                                    size: 18.r,
                                  ),
                                  SizedBox(width: 6.w),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        context.tr(
                                          'store.get_more_coins_keys',
                                          fallback: 'Store',
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 13.5.sp,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 16.h),

                    // Premium bypass card
                    ScaleButton(
                      onTap: _isProcessing
                          ? null
                          : () {
                              Navigator.pop(context);
                              widget.parentContext.push(AppRouter.premiumRoute);
                            },
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(14.r),
                        decoration: BoxDecoration(
                          color: readableAccent.withValues(
                            alpha: isDark ? 0.12 : 0.08,
                          ),
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(
                            color: readableAccent.withValues(
                              alpha: isDark ? 0.30 : 0.25,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(8.r),
                              decoration: BoxDecoration(
                                color: readableAccent.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.workspace_premium_rounded,
                                color: readableAccent,
                                size: 22.r,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr(
                                      'store.tired_of_keys',
                                      fallback: 'Tired of Keys?',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w800,
                                      color: readableAccent,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    context.tr(
                                      'store.premium_bypass_gates',
                                      fallback:
                                          'Premium users bypass all gates!',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w500,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: readableAccent,
                              size: 22.r,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BalancePill extends StatelessWidget {
  final AppColorTokens tokens;
  final bool isMidnight;
  final Widget leading;
  final String label;

  const _BalancePill({
    required this.tokens,
    required this.isMidnight,
    required this.leading,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: isMidnight ? Colors.black : tokens.surfaceVariant,
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          SizedBox(width: 5.w),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
