import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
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
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Clean-Slate 2027 Swiss Bento Golden Key unlock sheet (`<= 265` lines).
class KeyShopBottomSheet {
  const KeyShopBottomSheet._();

  static void show({required BuildContext context, Color primaryColor = Colors.amber}) {
    final user = _tryReadAuthBloc(context)?.state.user;
    if (user?.isPremium == true) return;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _KeyShopContent(parentContext: context, primaryColor: primaryColor),
    );
  }

  static AuthBloc? _tryReadAuthBloc(BuildContext context) {
    try { return context.read<AuthBloc>(); } on ProviderNotFoundException { return null; }
  }
}

class _KeyShopContent extends StatefulWidget {
  final BuildContext parentContext;
  final Color primaryColor;

  const _KeyShopContent({required this.parentContext, required this.primaryColor});

  @override
  State<_KeyShopContent> createState() => _KeyShopContentState();
}

class _KeyShopContentState extends State<_KeyShopContent> {
  static const int _keyCost = 150;
  int _remainingAds = RewardLimitService.maxClaimsPerDay;
  bool _loadingLimits = true;
  bool _busy = false;

  HapticService? get _haptic => di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    try {
      final rem = await RewardLimitService.getRemainingClaims('keys');
      if (mounted) setState(() { _remainingAds = rem; _loadingLimits = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingLimits = false);
    }
  }

  AuthBloc? _authBloc(BuildContext context) {
    if (di.sl.isRegistered<AuthBloc>()) return di.sl<AuthBloc>();
    try { return context.read<AuthBloc>(); } on ProviderNotFoundException {
      try { return widget.parentContext.read<AuthBloc>(); } on ProviderNotFoundException { return null; }
    }
  }

  void _showResultDialog({required String title, required String desc, required bool success}) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => ModernGameDialog(
        title: title,
        description: desc,
        buttonText: context.tr('store.got_it', fallback: 'Got It'),
        isSuccess: success,
        onButtonPressed: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  Future<void> _buyWithCoins(int userCoins) async {
    if (_busy) return;
    if (userCoins < _keyCost) {
      _haptic?.selection();
      Navigator.pop(context);
      PremiumStoreBottomSheet.show(context: widget.parentContext);
      return;
    }
    if (!di.sl.isRegistered<PurchaseGoldenKey>()) {
      _showResultDialog(title: context.tr('store.purchase_failed_title', fallback: 'Purchase Failed'), desc: context.tr('store.purchase_failed_desc', fallback: 'Please try again.'), success: false);
      return;
    }
    _haptic?.selection();
    setState(() => _busy = true);
    try {
      final res = await di.sl<PurchaseGoldenKey>().call(const PurchaseGoldenKeyParams(cost: _keyCost));
      if (!mounted) return;
      setState(() => _busy = false);
      res.fold(
        (_) => _showResultDialog(title: context.tr('store.purchase_failed_title', fallback: 'Purchase Failed'), desc: context.tr('store.purchase_failed_desc', fallback: 'Could not unlock key.'), success: false),
        (_) {
          _authBloc(context)?.add(const AuthReloadUser());
          _haptic?.success();
          if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().playCoinSparkle();
          _showResultDialog(title: context.tr('store.got_key_title', fallback: 'Golden Key Unlocked!'), desc: context.tr('store.key_added_desc', fallback: '+1 Golden Key added to your inventory.'), success: true);
        },
      );
    } catch (_) {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _watchAd(bool isPremium) {
    if (_busy) return;
    if (_remainingAds <= 0) {
      _haptic?.error();
      _showResultDialog(
        title: context.tr('store.limit_reached_title', fallback: 'Daily Limit Reached'),
        desc: context.tr('store.limit_reached_desc', fallback: 'All free ad keys claimed for today. Use Coins or go Pro!'),
        success: false,
      );
      return;
    }
    if (!di.sl.isRegistered<AdService>() || !di.sl.isRegistered<AddGoldenKey>()) return;
    _haptic?.selection();
    setState(() => _busy = true);
    var earned = false;
    di.sl<AdService>().showRewardedAd(
      context: context,
      isPremium: isPremium,
      onUserEarnedReward: (_) => earned = true,
      onDismissed: () async {
        if (!mounted) return;
        if (!earned) { setState(() => _busy = false); return; }
        final res = await di.sl<AddGoldenKey>().call(const AddGoldenKeyParams(amount: 1));
        if (res.isRight()) {
          await RewardLimitService.incrementClaimCount('keys');
          _remainingAds = await RewardLimitService.getRemainingClaims('keys');
        }
        if (!mounted) return;
        setState(() => _busy = false);
        res.fold(
          (_) => _showResultDialog(title: context.tr('store.reward_failed_title', fallback: 'Reward Unavailable'), desc: context.tr('store.reward_failed_desc', fallback: 'Try again shortly.'), success: false),
          (_) {
            _authBloc(context)?.add(const AuthReloadUser());
            _haptic?.success();
            if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().playCoinSparkle();
            _showResultDialog(title: context.tr('store.reward_unlocked_title', fallback: 'Reward Unlocked!'), desc: context.tr('store.key_added_desc', fallback: '+1 Golden Key added!'), success: true);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final ctaBg = PremiumCheckoutHelper.resolvePillBackground(widget.primaryColor);
    final user = _authBloc(context)?.state.user;
    final coins = user?.coins ?? 0;
    final keys = user?.keys ?? 0;
    final isPremium = user?.isPremium ?? false;
    final canAfford = coins >= _keyCost;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || (MediaQuery.textScalerOf(context).scale(14) / 14) >= 1.5;

    final adButton = VowlBentoButton(
      label: _loadingLimits
          ? context.tr('store.loading_ad', fallback: 'Checking Ads...')
          : (_remainingAds <= 0 ? context.tr('store.out_of_ads_today', fallback: 'Out of Ads Today') : '${context.tr('store.watch_ad_key', fallback: 'Watch Ad +1 Key')} ($_remainingAds)'),
      leadingIcon: _remainingAds <= 0 ? Icons.lock_clock_rounded : Icons.play_circle_fill_rounded,
      backgroundColor: tokens.bentoCompartment,
      foregroundColor: _remainingAds <= 0 ? tokens.textDisabled : tokens.textPrimary,
      borderColor: tokens.border,
      minHeight: 44,
      onTap: _busy ? null : () => _watchAd(isPremium),
    );
    final storeButton = VowlBentoButton(
      label: context.tr('store.get_more_coins_keys', fallback: 'Coin Store'),
      leadingIcon: Icons.storefront_rounded,
      backgroundColor: tokens.bentoCompartment,
      foregroundColor: tokens.textPrimary,
      borderColor: tokens.border,
      minHeight: 44,
      onTap: _busy ? null : () { Navigator.pop(context); PremiumStoreBottomSheet.show(context: widget.parentContext); },
    );

    return PopScope(
      canPop: !_busy,
      child: Container(
        decoration: BoxDecoration(color: tokens.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(20)), border: Border(top: BorderSide(color: tokens.border))),
        padding: EdgeInsets.fromLTRB(16, 10, 16, 20 + MediaQuery.paddingOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: tokens.divider, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(width: 36, height: 36, decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border)), child: Icon(Icons.key_rounded, size: 19, color: amberAccent)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('store.golden_key_title_short', fallback: 'Golden Key'), softWrap: true, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
                        Text(context.tr('store.golden_key_desc_short', fallback: 'Unlocks map toll gates'), softWrap: true, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(9), border: Border.all(color: tokens.border)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const VowlCoinIcon(size: 12),
                        const SizedBox(width: 3),
                        Text(NumberFormat.compact().format(coins), style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary, fontFeatures: const [FontFeature.tabularFigures()])),
                        const SizedBox(width: 6),
                        Icon(Icons.key_rounded, size: 12, color: amberAccent),
                        const SizedBox(width: 2),
                        Text('$keys', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: amberAccent, fontFeatures: const [FontFeature.tabularFigures()])),
                      ],
                    ),
                  ),
                  IconButton(onPressed: _busy ? null : () => Navigator.pop(context), icon: Icon(Icons.close_rounded, size: 20, color: tokens.textSecondary)),
                ],
              ),
              const SizedBox(height: 14),
              VowlBentoButton(
                label: _busy
                    ? '...'
                    : (canAfford
                          ? context.tr('store.buy_for_coins', args: ['$_keyCost'], fallback: 'Unlock 1 Key · $_keyCost Coins')
                          : 'Need ${_keyCost - coins} more Coins · Open Store'),
                leadingIcon: canAfford ? Icons.key_rounded : Icons.storefront_rounded,
                backgroundColor: canAfford ? ctaBg : indigoAccent,
                onTap: _busy ? null : () => _buyWithCoins(coins),
              ),
              if (!isPremium) ...[
                const SizedBox(height: 10),
                if (stackCols) ...[adButton, const SizedBox(height: 8), storeButton] else Row(children: [Expanded(child: adButton), const SizedBox(width: 8), Expanded(child: storeButton)]),
                const SizedBox(height: 10),
                VowlBentoCard(
                  borderRadius: 12,
                  backgroundColor: tokens.brandTint,
                  borderColor: indigoAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: _busy ? null : () { Navigator.pop(context); widget.parentContext.push(AppRouter.premiumRoute); },
                  child: Row(
                    children: [
                      Icon(LucideIcons.shieldCheck, size: 16, color: indigoAccent),
                      const SizedBox(width: 8),
                      Expanded(child: Text(context.tr('store.go_pro_keys_bypass', fallback: 'Vowl Pro · Unlimited Keys & Ad-Free'), softWrap: true, style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary))),
                      Icon(Icons.chevron_right_rounded, size: 18, color: indigoAccent),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
