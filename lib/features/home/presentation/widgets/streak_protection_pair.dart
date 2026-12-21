import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/streak_booster_confirm_sheet.dart';

/// Symmetric 2-up Swiss Bento tool pair (`[Streak Shield | 24h Double XP]`) (`<= 215` lines).
class StreakProtectionPair extends StatelessWidget {
  final UserEntity user;
  final bool isBusy;
  final VoidCallback onPurchaseStarted;
  final VoidCallback onHaptic;

  const StreakProtectionPair({
    super.key,
    required this.user,
    required this.isBusy,
    required this.onPurchaseStarted,
    required this.onHaptic,
  });

  String _doubleXpRemaining() {
    final exp = user.doubleXPExpiry;
    if (exp == null) return 'Active';
    final diff = exp.difference(DateTime.now());
    if (diff.isNegative) return 'Ready';
    return diff.inHours > 0 ? '${diff.inHours}h ${diff.inMinutes % 60}m left' : '${diff.inMinutes}m left';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final shieldAccent = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final maxShields = UserGameConstants.kMaxStreakShields;
    final shieldMaxed = user.streakFreezes >= maxShields;
    final doubleXpOn = user.isDoubleXPActive;

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    final shieldCard = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap: (isBusy || shieldMaxed)
          ? null
          : () {
              onHaptic();
              showStreakBoosterConfirmSheet(
                context,
                name: context.tr('adventure.streak_shield', fallback: 'Streak Shield'),
                description: context.tr(
                  'streak.shield_subtitle',
                  fallback: 'Automatically saves your streak if you miss 1 day.',
                ),
                cost: UserGameConstants.kStreakShieldCost,
                currentCoins: user.coins,
                onConfirmBuy: () {
                  onPurchaseStarted();
                  context.read<ProgressionBloc>().add(
                    const ProgressionPurchaseStreakFreezeRequested(
                      UserGameConstants.kStreakShieldCost,
                    ),
                  );
                },
              );
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(LucideIcons.shieldCheck, size: 16, color: shieldAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${user.streakFreezes}/$maxShields',
                  textAlign: TextAlign.end,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: shieldMaxed ? emeraldAccent : shieldAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('adventure.streak_shield', fallback: 'Streak Shield'),
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (!shieldMaxed) ...[
                const VowlCoinIcon(size: 13),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  shieldMaxed ? 'Max Equipped' : '${UserGameConstants.kStreakShieldCost}',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: shieldMaxed ? emeraldAccent : tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final doubleXpCard = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      backgroundColor: doubleXpOn ? tokens.brandTint : tokens.bentoCompartment,
      borderColor: doubleXpOn ? amberAccent : tokens.border,
      onTap: (isBusy || doubleXpOn)
          ? null
          : () {
              onHaptic();
              showStreakBoosterConfirmSheet(
                context,
                name: context.tr('adventure.double_xp', fallback: '24h Double XP'),
                description: context.tr(
                  'streak.double_xp_subtitle',
                  fallback: 'Earn 2× XP across every quest and duel for 24 hours.',
                ),
                cost: UserGameConstants.kDoubleXpCost,
                currentCoins: user.coins,
                onConfirmBuy: () {
                  onPurchaseStarted();
                  context.read<ProgressionBloc>().add(
                    const ProgressionActivateDoubleXPRequested(
                      UserGameConstants.kDoubleXpCost,
                    ),
                  );
                },
              );
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(LucideIcons.zap, size: 16, color: amberAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  doubleXpOn ? 'ACTIVE' : '24H',
                  textAlign: TextAlign.end,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: doubleXpOn ? emeraldAccent : amberAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('adventure.double_xp', fallback: 'Double XP'),
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (!doubleXpOn) ...[
                const VowlCoinIcon(size: 13),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  doubleXpOn ? _doubleXpRemaining() : '${UserGameConstants.kDoubleXpCost}',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: doubleXpOn ? emeraldAccent : tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (stackCols) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [shieldCard, const SizedBox(height: 10), doubleXpCard],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: shieldCard),
          const SizedBox(width: 10),
          Expanded(child: doubleXpCard),
        ],
      ),
    );
  }
}
