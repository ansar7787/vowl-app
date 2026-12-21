import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Backend reward/ad coordinator & feedback dialogs for [StarVaultBottomSheet].
class StarVaultActions {
  const StarVaultActions._();

  static ({int totalStars, int gameplayStars, int magicStars}) calculateStars(
    Map<String, int> categoryStars,
  ) {
    int gameplayStars = 0;
    final magicStars = categoryStars['magic_stars'] ?? 0;
    categoryStars.forEach((key, value) {
      if (key != 'magic_stars' && key != 'claimed_chests') gameplayStars += value;
    });
    return (
      totalStars: gameplayStars + magicStars,
      gameplayStars: gameplayStars,
      magicStars: magicStars,
    );
  }

  static void showErrorDialog(
    BuildContext context,
    String titleKey,
    String titleFallback,
    String desc,
  ) {
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => ModernGameDialog(
        title: context.tr(titleKey, fallback: titleFallback),
        description: desc,
        buttonText: context.tr('common.ok', fallback: 'OK'),
        isSuccess: false,
        onButtonPressed: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  static void showSuccessDialog(
    BuildContext context,
    String title,
    String desc,
  ) {
    if (!context.mounted) return;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => Material(
        type: MaterialType.transparency,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ModernGameDialog(
              title: title,
              description: desc,
              buttonText: context.tr('store.collect', fallback: 'COLLECT'),
              isSuccess: true,
              onButtonPressed: () => Navigator.of(ctx).pop(),
            ),
            if (!reduceMotion)
              const Positioned.fill(
                child: IgnorePointer(child: GameConfetti()),
              ),
          ],
        ),
      ),
    );
  }

  static Future<void> claimChest({
    required BuildContext context,
    required String gameType,
    required int tierIndex,
  }) async {
    final haptic = di.sl.isRegistered<HapticService>()
        ? di.sl<HapticService>()
        : null;
    if (!di.sl.isRegistered<UpdateUserRewards>()) {
      showErrorDialog(
        context,
        'store.reward_failed_title',
        'REWARD FAILED',
        'Unable to grant reward right now.',
      );
      return;
    }

    haptic?.selection();
    final coinReward =
        15 + (tierIndex * 5) + math.Random().nextInt(5 + (tierIndex * 2) + 1);

    try {
      final result = await di.sl<UpdateUserRewards>().call(
        UpdateUserRewardsParams(
          gameType: gameType,
          level: 1,
          xpIncrease: 0,
          coinIncrease: coinReward,
          claimChestTier: tierIndex + 1,
          isVaultReward: true,
        ),
      );
      if (!context.mounted) return;
      if (result.isLeft()) {
        showErrorDialog(
          context,
          'store.reward_failed_title',
          'REWARD FAILED',
          'Could not unlock chest. Please try again.',
        );
        return;
      }

      context.read<AuthBloc>().add(const AuthRefreshUser());
      haptic?.success();
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playCoinSparkle();
      }
      final currencyName = context.tr('store.coins', fallback: 'Coins');
      showSuccessDialog(
        context,
        context.tr('store.chest_unlocked_title', fallback: 'CHEST UNLOCKED!'),
        context.tr(
          'store.chest_reward_desc',
          args: ['$coinReward', currencyName],
          fallback: 'You found +$coinReward $currencyName!',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        showErrorDialog(
          context,
          'store.reward_failed_title',
          'REWARD FAILED',
          'Something went wrong. Please try again.',
        );
      }
    }
  }

  static Future<int?> watchAdForStars({
    required BuildContext context,
    required String gameType,
    required bool isPremium,
    required VoidCallback onComplete,
  }) async {
    if (!di.sl.isRegistered<AdService>() ||
        !di.sl.isRegistered<UpdateUserRewards>()) {
      showErrorDialog(
        context,
        'store.reward_failed_title',
        'REWARD FAILED',
        'Ad rewards are unavailable right now.',
      );
      onComplete();
      return null;
    }

    int? updatedClaims;
    var earned = false;
    try {
      di.sl<AdService>().showRewardedAd(
        context: context,
        isPremium: isPremium,
        onUserEarnedReward: (_) => earned = true,
        onDismissed: () async {
          if (!context.mounted) return;
          if (!earned) {
            onComplete();
            return;
          }
          final result = await di.sl<UpdateUserRewards>().call(
            UpdateUserRewardsParams(
              gameType: gameType,
              level: 1,
              xpIncrease: 0,
              coinIncrease: 0,
              addMagicStars: 2,
              isVaultReward: true,
            ),
          );
          if (result.isRight()) {
            await RewardLimitService.incrementClaimCount('stars');
            updatedClaims = await RewardLimitService.getRemainingClaims('stars');
          }
          onComplete();
          if (!context.mounted) return;
          if (result.isLeft()) {
            showErrorDialog(
              context,
              'store.reward_failed_title',
              'REWARD FAILED',
              'Could not credit bonus stars.',
            );
            return;
          }
          context.read<AuthBloc>().add(const AuthRefreshUser());
          showSuccessDialog(
            context,
            context.tr('store.magic_stars_title', fallback: '+2 MAGIC STARS!'),
            context.tr(
              'store.magic_stars_desc',
              fallback: 'Added +2 Stars toward your next Star Vault chest.',
            ),
          );
        },
      );
    } catch (_) {
      onComplete();
    }
    return updatedClaims;
  }
}
