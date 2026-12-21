import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

/// Compact 2x2 Swiss Bento Quick Action Matrix for `/coins-details` (`<= 255` lines).
class CoinQuickMatrix extends StatefulWidget {
  final UserEntity user;
  final VoidCallback onOpenHintPacks;
  final VoidCallback onHaptic;

  const CoinQuickMatrix({
    super.key,
    required this.user,
    required this.onOpenHintPacks,
    required this.onHaptic,
  });

  @override
  State<CoinQuickMatrix> createState() => _CoinQuickMatrixState();
}

class _CoinQuickMatrixState extends State<CoinQuickMatrix> {
  static const int _adCoinsAmount = 20;

  int _coinsRemaining = RewardLimitService.maxClaimsPerDay;
  int _hintsRemaining = RewardLimitService.maxClaimsPerDay;
  bool _loadingAd = false;
  bool _loadingLimits = true;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    try {
      final results = await Future.wait([
        RewardLimitService.getRemainingClaims('coins'),
        RewardLimitService.getRemainingClaims('hints'),
      ]);
      if (!mounted) return;
      setState(() {
        _coinsRemaining = results[0];
        _hintsRemaining = results[1];
        _loadingLimits = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingLimits = false);
    }
  }

  void _watchCoinAd() {
    if (_loadingAd || _loadingLimits || _coinsRemaining <= 0) return;
    if (!di.sl.isRegistered<AdService>()) return;
    widget.onHaptic();
    setState(() => _loadingAd = true);
    var earned = false;
    di.sl<AdService>().showRewardedAd(
      context: context,
      isPremium: widget.user.isPremium,
      onUserEarnedReward: (_) => earned = true,
      onDismissed: () async {
        if (mounted) setState(() => _loadingAd = false);
        if (!earned) return;
        try {
          await RewardLimitService.incrementClaimCount('coins');
          if (mounted) await _loadLimits();
        } catch (_) {}
        if (!mounted) return;
        context.read<EconomyBloc>().add(
          const EconomyAddCoinsRequested(
            _adCoinsAmount,
            title: 'coin_history.ad_reward',
            isEarned: true,
          ),
        );
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'games.coins_reward_earned_snack',
            args: ['$_adCoinsAmount'],
            fallback: 'Reward Earned! +$_adCoinsAmount Vowl Coins',
          ),
          type: CustomSnackBarType.success,
        );
      },
    );
  }

  void _watchHintAd() {
    if (_loadingAd || _loadingLimits || _hintsRemaining <= 0) return;
    if (!di.sl.isRegistered<AdService>()) return;
    widget.onHaptic();
    setState(() => _loadingAd = true);
    var earned = false;
    di.sl<AdService>().showHintRewardedAd(
      context: context,
      isPremium: widget.user.isPremium,
      onHintEarned: () => earned = true,
      onDismissed: () async {
        if (mounted) setState(() => _loadingAd = false);
        if (!earned) return;
        try {
          await RewardLimitService.incrementClaimCount('hints');
          if (mounted) await _loadLimits();
        } catch (_) {}
        if (!mounted) return;
        context.read<EconomyBloc>().add(
          const EconomyPurchaseHintRequested(0, hintAmount: 1),
        );
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'games.hint_earned_snack',
            fallback: 'Hint Earned! +1 Hint',
          ),
          type: CustomSnackBarType.success,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final flameAccent = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);

    final isVip = widget.user.isPremium;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackRows = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    final cells = isVip
        ? <Widget>[
            _QuickActionCell(
              icon: Icons.local_fire_department_rounded,
              accent: flameAccent,
              title: context.tr('economy.maintain_streak', fallback: 'Streak Vault'),
              subtitle: context.tr('economy.earn_up_to_coins', fallback: 'Milestones ›'),
              onTap: () { widget.onHaptic(); context.push(AppRouter.streakRoute); },
            ),
            _QuickActionCell(
              icon: Icons.card_giftcard_rounded,
              accent: emeraldAccent,
              title: context.tr('profile.ambassador_short', fallback: 'Invite +100'),
              subtitle: context.tr('profile.vip_invite_sub', fallback: 'Earn VIP ›'),
              onTap: () { widget.onHaptic(); context.push(AppRouter.referralRoute); },
            ),
            _QuickActionCell(
              icon: Icons.workspace_premium_rounded,
              accent: indigoAccent,
              title: context.tr('adventure.title', fallback: 'Adventure'),
              subtitle: context.tr('economy.perks_short', fallback: 'Perks ›'),
              onTap: () { widget.onHaptic(); context.push(AppRouter.levelRoute); },
            ),
            _QuickActionCell(
              iconWidget: const VowlCoinIcon(size: 16),
              accent: amberAccent,
              title: context.tr('store.title', fallback: 'Coin Store'),
              subtitle: context.tr('economy.buy_short', fallback: 'Packs ›'),
              onTap: () { widget.onHaptic(); PremiumStoreBottomSheet.show(context: context); },
            ),
          ]
        : <Widget>[
            _QuickActionCell(
              icon: Icons.ondemand_video_rounded,
              accent: amberAccent,
              title: '+$_adCoinsAmount Coins Ad',
              subtitle: _loadingLimits ? '...' : '$_coinsRemaining left today',
              enabled: !_loadingAd && !_loadingLimits && _coinsRemaining > 0,
              onTap: _watchCoinAd,
            ),
            _QuickActionCell(
              icon: Icons.lightbulb_rounded,
              accent: indigoAccent,
              title: '+1 Hint Ad',
              subtitle: _loadingLimits ? '...' : '$_hintsRemaining left today',
              enabled: !_loadingAd && !_loadingLimits && _hintsRemaining > 0,
              onTap: _watchHintAd,
            ),
            _QuickActionCell(
              iconWidget: const VowlCoinIcon(size: 16),
              accent: emeraldAccent,
              title: context.tr('economy.hint_store', fallback: 'Hint Packs'),
              subtitle: '200–1,000',
              onTap: () { widget.onHaptic(); widget.onOpenHintPacks(); },
            ),
            _QuickActionCell(
              icon: Icons.local_fire_department_rounded,
              accent: flameAccent,
              title: context.tr('streak_boosters.title', fallback: 'Boosters'),
              subtitle: context.tr('economy.boosters_short', fallback: 'Streak ›'),
              onTap: () { widget.onHaptic(); context.push(AppRouter.streakRoute); },
            ),
          ];

    return VowlBentoCard(
      borderRadius: 16,
      child: stackRows
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < cells.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: tokens.divider),
                  cells[i],
                ],
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: cells[0]), VerticalDivider(width: 1, thickness: 1, color: tokens.divider), Expanded(child: cells[1])])),
                Divider(height: 1, thickness: 1, color: tokens.divider),
                IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: cells[2]), VerticalDivider(width: 1, thickness: 1, color: tokens.divider), Expanded(child: cells[3])])),
              ],
            ),
    );
  }
}

class _QuickActionCell extends StatelessWidget {
  final IconData? icon;
  final Widget? iconWidget;
  final Color accent;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _QuickActionCell({
    this.icon,
    this.iconWidget,
    required this.accent,
    required this.title,
    required this.subtitle,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                iconWidget ?? Icon(icon, size: 17, color: accent),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, softWrap: true, style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
                      const SizedBox(height: 1),
                      Text(subtitle, softWrap: true, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()])),
                    ],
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
