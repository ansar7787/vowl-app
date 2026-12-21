import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

/// Symmetric 2x2 Swiss Hairline Economy & Habit Matrix on `/profile` (`<= 245` lines).
///
/// Replaces cramped 4-column tactile pills so labels & numbers never crowd at `320dp`.
class ProfileHudMatrix extends StatefulWidget {
  final UserEntity user;

  const ProfileHudMatrix({super.key, required this.user});

  @override
  State<ProfileHudMatrix> createState() => _ProfileHudMatrixState();
}

class _ProfileHudMatrixState extends State<ProfileHudMatrix> {
  bool _awaitingVipClaim = false;

  EconomyBloc? _maybeEconomyBloc(BuildContext context) {
    try {
      return context.read<EconomyBloc>();
    } catch (_) {
      return null;
    }
  }

  void _haptic({bool success = false, bool error = false}) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      final h = di.sl<HapticService>();
      if (success) {
        h.success();
      } else if (error) {
        h.error();
      } else {
        h.selection();
      }
    } catch (_) {}
  }

  void _onVipTap(BuildContext context, EconomyBloc? economyBloc) {
    final user = widget.user;
    if (user.isVipGiftAvailable) {
      if (economyBloc == null || _awaitingVipClaim) return;
      _haptic();
      setState(() => _awaitingVipClaim = true);
      economyBloc.add(const EconomyClaimVipGiftRequested());
      return;
    }
    if (!user.isPremium) {
      _haptic();
      context.push(AppRouter.premiumRoute);
      return;
    }
    _haptic();
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'profile.vip_gift_already_claimed',
        fallback: 'Daily VIP reward claimed! Come back tomorrow.',
      ),
      type: CustomSnackBarType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final user = widget.user;
    final economyBloc = _maybeEconomyBloc(context);
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final flameAccent = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final isBusy =
        _awaitingVipClaim || (economyBloc?.state.isLoading ?? false);
    final vipLabel = user.isVipGiftAvailable
        ? context.tr('profile.vip_daily_gift', fallback: 'Daily Gift')
        : (user.isPremium
              ? context.tr('store.vip_active', fallback: 'VIP Active')
              : context.tr('profile.go_vip', fallback: 'Go VIP'));
    final vipValue = user.isVipGiftAvailable
        ? (isBusy ? '...' : '+100')
        : (user.isPremium ? 'PRO' : 'Upgrade');

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackRows = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    final cells = <Widget>[
      _MatrixCell(
        iconWidget: const VowlCoinIcon(size: 16),
        label: context.tr('profile.coins_label', fallback: 'Coins'),
        value: CategoryGamesLogic.formatNumber(user.coins),
        accent: amberAccent,
        onTap: () { _haptic(); context.push(AppRouter.questCoinsRoute); },
      ),
      _MatrixCell(
        icon: Icons.local_fire_department_rounded,
        label: context.tr('profile.streak_label', fallback: 'Streak'),
        value: '${user.currentStreak}d',
        accent: flameAccent,
        onTap: () { _haptic(); context.push(AppRouter.streakRoute); },
      ),
      _MatrixCell(
        icon: user.isPremium ? Icons.storefront_rounded : Icons.vpn_key_rounded,
        label: user.isPremium
            ? context.tr('profile.store', fallback: 'Coin Store')
            : context.tr('profile.golden_keys_title', fallback: 'Golden Keys'),
        value: user.isPremium ? context.tr('profile.store_open', fallback: 'Open') : '${user.keys}',
        accent: amberAccent,
        onTap: () {
          _haptic();
          user.isPremium
              ? PremiumStoreBottomSheet.show(context: context)
              : KeyShopBottomSheet.show(context: context);
        },
      ),
      _MatrixCell(
        icon: user.isVipGiftAvailable ? Icons.card_giftcard_rounded : Icons.verified_rounded,
        label: vipLabel,
        value: vipValue,
        accent: user.isVipGiftAvailable ? emeraldAccent : (user.isPremium ? amberAccent : indigoAccent),
        highlightBg: user.isVipGiftAvailable ? tokens.brandTint : null,
        onTap: isBusy ? null : () => _onVipTap(context, economyBloc),
      ),
    ];

    final matrixCard = VowlBentoCard(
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
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cells[0]),
                      VerticalDivider(width: 1, thickness: 1, color: tokens.divider),
                      Expanded(child: cells[1]),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: tokens.divider),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cells[2]),
                      VerticalDivider(width: 1, thickness: 1, color: tokens.divider),
                      Expanded(child: cells[3]),
                    ],
                  ),
                ),
              ],
            ),
    );

    if (economyBloc == null) return matrixCard;

    return BlocListener<EconomyBloc, EconomyState>(
      bloc: economyBloc,
      listenWhen: (prev, curr) =>
          _awaitingVipClaim &&
          !curr.isLoading &&
          (curr.message != null || prev.isLoading),
      listener: (context, state) {
        if (!_awaitingVipClaim) return;
        setState(() => _awaitingVipClaim = false);
        final err = state.message;
        if (err != null && err.isNotEmpty) {
          _haptic(error: true);
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              err,
              fallback: 'Could not claim VIP bonus right now.',
            ),
            type: CustomSnackBarType.error,
          );
          return;
        }
        _haptic(success: true);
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
      },
      child: matrixCard,
    );
  }
}

class _MatrixCell extends StatelessWidget {
  final IconData? icon;
  final Widget? iconWidget;
  final String label;
  final String value;
  final Color accent;
  final Color? highlightBg;
  final VoidCallback? onTap;

  const _MatrixCell({
    this.icon,
    this.iconWidget,
    required this.label,
    required this.value,
    required this.accent,
    this.highlightBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: highlightBg ?? Colors.transparent,
      child: InkWell(
        onTap: onTap,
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
                      Text(label, softWrap: true, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 1),
                      Text(
                        value,
                        softWrap: true,
                        style: textTheme.titleSmall?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 16, color: tokens.textDisabled),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
