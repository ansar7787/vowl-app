import 'dart:async';
import 'dart:math' as math;

import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

/// Shared state, persistence, and optimistic vault-claim orchestration for Home's
/// Daily Vault reward.
class HomeVaultState {
  HomeVaultState._();

  /// Notifies Home banner/loop widgets when today's bonus was claimed locally.
  static final ValueNotifier<bool> claimedLocallyNotifier = ValueNotifier(false);
  static String? _claimedForUserId;

  static bool isClaimedLocallyFor(String? userId) {
    if (!claimedLocallyNotifier.value) return false;
    if (userId != null && userId.isNotEmpty) {
      return _claimedForUserId == userId;
    }
    return true;
  }

  /// Records loaded claim state scoped cleanly to [userId].
  static void syncLoadedClaim(String? userId, {required bool isClaimed}) {
    _claimedForUserId = isClaimed ? userId : null;
    claimedLocallyNotifier.value = isClaimed;
  }

  /// Remains `true` while a vault claim request/animation is in flight.
  static final ValueNotifier<bool> isClaimingNotifier = ValueNotifier(false);

  static String todayKey() {
    final nowLocal = DateTime.now().toLocal();
    return '${nowLocal.year}-${nowLocal.month.toString().padLeft(2, '0')}-${nowLocal.day.toString().padLeft(2, '0')}';
  }

  static int rollCoins({required bool isPremium}) {
    final roll = math.Random().nextDouble();
    int totalCoins;
    if (roll < 0.05) {
      totalCoins = math.Random().nextInt(20) + 31;
    } else if (roll < 0.30) {
      totalCoins = math.Random().nextInt(15) + 16;
    } else {
      totalCoins = math.Random().nextInt(11) + 5;
    }
    return isPremium
        ? (totalCoins * 3 + math.Random().nextInt(30))
        : totalCoins;
  }

  static Future<bool> isClaimedLocally(String? userId) async {
    final state = await loadTodayClaimState(userId);
    return state.isClaimed;
  }

  /// Loads today's local Daily Bonus claim status and exact awarded coins (`0` Firestore reads).
  static Future<({bool isClaimed, int? coins})> loadTodayClaimState(
    String? userId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = todayKey();
      final hasUser = userId != null && userId.isNotEmpty;
      final dateKey = hasUser
          ? 'last_daily_mystery_claimed_date_$userId'
          : 'last_daily_mystery_claimed_date';
      final isClaimed = prefs.getString(dateKey) == todayStr;
      if (!isClaimed) return (isClaimed: false, coins: null);
      final coinsDateKey = hasUser
          ? 'last_daily_mystery_claimed_coins_date_$userId'
          : 'last_daily_mystery_claimed_coins_date';
      final coinsKey = hasUser
          ? 'last_daily_mystery_claimed_coins_$userId'
          : 'last_daily_mystery_claimed_coins';
      final coins = prefs.getString(coinsDateKey) == todayStr
          ? prefs.getInt(coinsKey)
          : null;
      return (isClaimed: true, coins: coins);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('HomeVaultState: local check failed: $e');
      }
      return (isClaimed: false, coins: null);
    }
  }

  /// Reads today's claimed Daily Bonus coin amount from [user.coinHistory] if available.
  static int? resolveCoinsFromHistory(UserEntity user, {String? todayStr}) {
    final targetDay = todayStr ?? todayKey();
    for (final entry in user.coinHistory) {
      if (entry['titleKey'] != 'coin_history.daily_chest') continue;
      final rawDate = entry['date']?.toString();
      final parsed = rawDate != null ? DateTime.tryParse(rawDate)?.toLocal() : null;
      if (parsed == null) continue;
      final entryKey =
          '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
      if (entryKey != targetDay) continue;
      final amount = (entry['amount'] as num?)?.toInt();
      if (amount != null && amount > 0) return amount;
    }
    return null;
  }

  static Future<void> persistClaimDate(String? userId, {int? coins}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = todayKey();
      if (userId != null && userId.isNotEmpty) {
        await prefs.setString(
          'last_daily_mystery_claimed_date_$userId',
          todayStr,
        );
        if (coins != null && coins > 0) {
          await prefs.setString(
            'last_daily_mystery_claimed_coins_date_$userId',
            todayStr,
          );
          await prefs.setInt(
            'last_daily_mystery_claimed_coins_$userId',
            coins,
          );
        }
      } else {
        await prefs.setString('last_daily_mystery_claimed_date', todayStr);
        if (coins != null && coins > 0) {
          await prefs.setString('last_daily_mystery_claimed_coins_date', todayStr);
          await prefs.setInt('last_daily_mystery_claimed_coins', coins);
        }
      }
    } catch (_) {}
  }

  /// Executes optimistic Daily Vault claim with offline gate and rollback.
  /// Captures dependencies before awaits to satisfy `use_build_context_synchronously`.
  static Future<int?> claimDailyVault({
    required BuildContext context,
    BuildContext? originContext,
    required UserEntity user,
    required bool isUnlocked,
    required bool Function() isMounted,
    required void Function({required Offset originOffset, required int coins})
    onCoinBurst,
  }) async {
    final lockedMsg = context.tr(
      'home.chest_locked_subtitle',
      fallback: 'Finish 1 lesson or Daily Words to unlock.',
    );
    final offlineMsg = context.tr(
      'common.network_offline_banner',
      fallback: 'No internet connection. Check your network and try again.',
    );
    final failedMsg = context.tr(
      'common.network_offline_banner',
      fallback: 'Could not claim Daily Vault right now. Try again.',
    );

    void showBanner(String msg, CustomSnackBarType type) {
      if (!context.mounted) return;
      CustomSnackBar.show(context: context, message: msg, type: type);
    }

    if (!isUnlocked) {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
      showBanner(lockedMsg, CustomSnackBarType.info);
      return null;
    }

    final authBloc = context.read<AuthBloc>();
    final economyBloc = context.read<EconomyBloc>();
    final anchorContext = (originContext != null && originContext.mounted)
        ? originContext
        : context;
    final renderBox = anchorContext.findRenderObject() as RenderBox?;
    final viewport = MediaQuery.sizeOf(context);
    final origin = (renderBox != null && renderBox.hasSize && renderBox.attached)
        ? renderBox.localToGlobal(renderBox.size.center(Offset.zero))
        : Offset(viewport.width * 0.5, viewport.height * 0.35);

    if (di.sl.isRegistered<NetworkInfo>()) {
      final isOnline = await di.sl<NetworkInfo>().hasRealConnection;
      if (!isOnline) {
        if (isMounted()) showBanner(offlineMsg, CustomSnackBarType.warning);
        return null;
      }
    }
    if (!isMounted()) return null;

    isClaimingNotifier.value = true;
    final totalCoins = rollCoins(isPremium: user.isPremium);
    onCoinBurst(originOffset: origin, coins: totalCoins);
    authBloc.add(
      AuthCoinsAwardedOptimistic(
        amount: totalCoins,
        titleKey: 'coin_history.daily_chest',
      ),
    );

    final completer = Completer<Either<Failure, void>>();
    economyBloc.add(
      EconomyClaimDailyChestRequested(totalCoins, completer: completer),
    );

    final result = await completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => Left(ServerFailure('timeout')),
    );

    isClaimingNotifier.value = false;
    if (!isMounted()) return null;

    if (result.isRight()) {
      await persistClaimDate(user.id, coins: totalCoins);
      _claimedForUserId = user.id;
      claimedLocallyNotifier.value = true;
      return totalCoins;
    }

    authBloc.add(AuthCoinsRollback(totalCoins));
    showBanner(failedMsg, CustomSnackBarType.warning);
    return null;
  }

  /// Resets session claim notifiers cleanly (e.g., on logout or account switch).
  /// Pass [notify] = `false` when resetting inside `didUpdateWidget()` so
  /// sibling listeners never receive notifications during an active build pass.
  static void reset({bool notify = true}) {
    _claimedForUserId = null;
    if (notify) {
      claimedLocallyNotifier.value = false;
      isClaimingNotifier.value = false;
    }
  }
}
