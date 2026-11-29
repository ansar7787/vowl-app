import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/arena/presentation/widgets/arena_refuel_dialog.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Reusable utility for handling Arena coin refuels across the app.
///
/// Encapsulates VIP immediate grant vs ad-rewarded coin refills,
/// with consistent messaging, analytics, and AuthBloc synchronization.
class ArenaRefuelHelper {
  ArenaRefuelHelper._();

  static bool _isRefueling = false;

  /// Displays the refuel dialog and wires the ad/VIP claim flow.
  static void showRefuelDialog({
    required BuildContext context,
    required UserEntity user,
    VoidCallback? onRefuelSuccess,
  }) {
    final liveUser = context.read<AuthBloc>().state.user ?? user;
    ArenaRefuelDialog.show(
      context: context,
      currentCoins: liveUser.coins,
      requiredCoins: 30,
      isPremium: liveUser.isPremium,
      onWatchAd: () => refuelCoins(
        context: context,
        user: liveUser,
        onSuccess: onRefuelSuccess,
      ),
    );
  }

  /// Executes coin addition (+30) via VIP bypass or rewarded video ad.
  ///
  /// Credits coins and invokes [onSuccess] only after the ad finishes and is
  /// dismissed, never behind an active full-screen ad overlay. Returns `true`
  /// when coins are credited cleanly.
  static Future<bool> refuelCoins({
    required BuildContext context,
    required UserEntity user,
    VoidCallback? onSuccess,
  }) async {
    if (_isRefueling) return false;
    _isRefueling = true;

    try {
      if (user.isPremium) {
        return await _creditRefuelCoins(
          context: context,
          title: 'VIP Arena Refuel',
          successMessage: '+30 VIP coins added! Ready to play.',
          onSuccess: onSuccess,
        );
      }

      if (!di.sl.isRegistered<AdService>()) return false;
      final adService = di.sl<AdService>();
      final completer = Completer<bool>();
      var rewardEarned = false;

      Future<void> finishAfterDismiss() async {
        if (!rewardEarned) {
          if (!completer.isCompleted) completer.complete(false);
          return;
        }
        final credited = await _creditRefuelCoins(
          context: context,
          title: 'Arena Refuel',
          successMessage: '+30 Coins added! Ready to enter duel.',
          onSuccess: onSuccess,
        );
        if (!completer.isCompleted) completer.complete(credited);
      }

      try {
        await adService.showRewardedAd(
          context: context,
          isPremium: user.isPremium,
          onUserEarnedReward: (_) {
            rewardEarned = true;
          },
          onDismissed: finishAfterDismiss,
        );
      } catch (e) {
        debugPrint('[ArenaRefuelHelper] Rewarded ad error: $e');
        if (!completer.isCompleted) completer.complete(false);
      }

      return await completer.future;
    } finally {
      _isRefueling = false;
    }
  }

  static Future<bool> _creditRefuelCoins({
    required BuildContext context,
    required String title,
    required String successMessage,
    VoidCallback? onSuccess,
  }) async {
    try {
      if (di.sl.isRegistered<UpdateUserCoins>()) {
        final res = await di.sl<UpdateUserCoins>()(
          UpdateUserCoinsParams(
            amountChange: 30,
            title: title,
            isEarned: true,
          ),
        );
        final succeeded = res.fold((_) => false, (_) => true);
        if (!succeeded) {
          if (context.mounted) {
            CustomSnackBar.show(
              context: context,
              message: 'Could not add coins. Please try again.',
              type: CustomSnackBarType.error,
            );
          }
          return false;
        }
      }
      if (!context.mounted) return false;
      try {
        final authBloc = context.read<AuthBloc>();
        authBloc.add(AuthCoinsAwardedOptimistic(amount: 30, titleKey: title));
        authBloc.add(AuthRefreshUser());
      } catch (_) {}
      CustomSnackBar.show(
        context: context,
        message: successMessage,
        type: CustomSnackBarType.success,
      );
      onSuccess?.call();
      return true;
    } catch (e) {
      debugPrint('[ArenaRefuelHelper] Refuel reward error: $e');
      return false;
    }
  }
}
