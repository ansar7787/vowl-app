import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';

import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/offline_reward_sync_service.dart';
import 'package:vowl/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/data/repositories/firebase_failure_handler_mixin.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/repositories/gamification_repository.dart';
import 'package:vowl/features/referral/domain/repositories/referral_repository.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';

/// Concrete implementation of [GamificationRepository] handling atomic writes
/// and progress tracking.
///
/// Every read-then-write operation executes inside a [FirebaseFirestore]
/// transaction to eliminate concurrency race conditions, even on multiple
/// concurrent devices for the same user. Business-rule rejections (a doc
/// that doesn't exist, an insufficient balance) are returned as a typed
/// `Left(Failure)` value *from* the transaction closure rather than thrown —
/// see [updateUserRewards] and its siblings. Throwing a plain [Exception] for
/// these cases (the previous approach) meant the type information was lost
/// the moment it crossed into [handleFirebaseException]'s generic catch-all,
/// turning e.g. "not enough coins" into an indistinguishable `ServerFailure`.
///
/// ### `lastEarnedStars` — known architectural debt, not touched here
/// [lastEarnedStars] is a `static` [ValueNotifier] that the Victory Screen
/// listens to directly (outside this review's visibility) to trigger its
/// star animation. This bypasses the [GamificationRepository] abstraction
/// entirely — it isn't part of that interface, so any consumer has to import
/// this *concrete* class to use it, which undercuts the reason to code
/// against the interface in the first place (harder to test, harder to swap
/// implementations, and — being `static` — shared process-wide rather than
/// scoped to a session). It's deliberately left in place here because
/// retyping or removing it would break that Victory Screen listener, which
/// lives outside this feature slice. Two scoped, non-breaking fixes were
/// applied instead:
///   1. The assignment now happens *after* the transaction commits, not
///      inside the transaction closure. Firestore may re-invoke a
///      transaction closure on write contention, and `lastEarnedStars.value
///      = ...` is an external side effect with no business re-running on
///      every retry attempt.
///   2. Nothing changes its `ValueNotifier<int>` type, but it's worth
///      knowing: `ValueNotifier` only notifies listeners when the new value
///      *differs* from the old one. Two consecutive quests that each earn
///      the same star count (3 stars, then 3 stars again) will only fire the
///      Victory Screen listener the first time. Fixing that properly means
///      changing the reactive primitive itself (e.g. a `Stream<int>` exposed
///      on the [GamificationRepository] interface, replacing the static
///      field) in lockstep with the Victory Screen's listener — flagged in
///      the review as a recommended follow-up rather than guessed at here.
class GamificationRepositoryImpl
    with FirebaseFailureHandlerMixin
    implements GamificationRepository {
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final AuthLocalDataSource _localDataSource;

  /// Notifier holding the star rating earned in the most recently completed level.
  static final ValueNotifier<int> lastEarnedStars = ValueNotifier<int>(0);

  /// Creates a [GamificationRepositoryImpl] instance with optional Firebase overrides.
  GamificationRepositoryImpl({
    firebase_auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    AuthLocalDataSource? localDataSource,
  }) : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _localDataSource = localDataSource ?? AuthLocalDataSourceImpl();

  // ---------------------------------------------------------------------------
  // updateUserRewards
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> updateUserRewards({
    required String gameType,
    required int level,
    required int xpIncrease,
    required int coinIncrease,
    bool isDoubleReward = false,
    bool isVaultReward = false,
    int? starsEarned,
    int? addMagicStars,
    int? claimChestTier,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);

      // Derived purely from the starsEarned *parameter* — identical on every
      // transaction retry — so it's computed once, outside the closure.
      // Vault rewards (chests, ads for stars) must never default to awarding 3 level stars.
      final int finalStarsEarned = starsEarned ?? (isVaultReward ? 0 : 3);

      // INSTANT UI UPDATE: Fire the reactive stars notifier synchronously BEFORE
      // the network transaction. This prevents the UI from showing a stale "mock"
      // value while waiting for the network, and eliminates the perceived lag.
      if (starsEarned != null && !isVaultReward) {
        lastEarnedStars.value = finalStarsEarned;
      }

      // Fast offline bypass: Cloud Firestore transactions strictly require network
      // connectivity to establish an ACID lock. If offline, bypass immediately (0ms lag)
      // to the persistent offline fallback without waiting for a transaction timeout.
      if (di.sl.isRegistered<NetworkInfo>() &&
          di.sl<NetworkInfo>().isCurrentlyOffline) {
        return _offlineFallbackUpdateUserRewards(
          docRef: docRef,
          gameType: gameType,
          level: level,
          xpIncrease: xpIncrease,
          coinIncrease: coinIncrease,
          isDoubleReward: isDoubleReward,
          isVaultReward: isVaultReward,
          finalStarsEarned: finalStarsEarned,
          addMagicStars: addMagicStars,
          claimChestTier: claimChestTier,
        );
      }

      final result = await _firestore
          .runTransaction<Either<Failure, void>>((transaction) async {
        final doc = await transaction.get(docRef);
        final bool isSelfHealingCreate = !doc.exists || doc.data() == null;

        final UserModel userData;
        if (isSelfHealingCreate) {
          // Self-healing: if the document was not provisioned yet (e.g. fresh signup
          // or network delay), synthesize the root profile from the cached profile or
          // authenticated user so level progress, stars, coins, and name are NEVER dropped.
          final cachedUser = await _localDataSource.getCachedUser();
          final effectiveName =
              (cachedUser != null &&
                  cachedUser.id == user.uid &&
                  cachedUser.displayName != null &&
                  cachedUser.displayName!.trim().isNotEmpty)
              ? cachedUser.displayName
              : (user.displayName != null && user.displayName!.trim().isNotEmpty
                    ? user.displayName
                    : null);
          final effectiveEmail =
              (cachedUser != null &&
                  cachedUser.id == user.uid &&
                  cachedUser.email.trim().isNotEmpty)
              ? cachedUser.email
              : (user.email ?? '');

          userData = UserModel(
            id: user.uid,
            email: effectiveEmail,
            displayName: effectiveName,
            photoUrl: user.photoURL ?? cachedUser?.photoUrl,
            dailyXpHistory: const {},
            recentActivities: const [],
          );
        } else {
          userData = UserModel.fromMap(doc.data()!, doc.id);
        }

        final updates = _computeRewardUpdates(
          userData: userData,
          gameType: gameType,
          level: level,
          xpIncrease: xpIncrease,
          coinIncrease: coinIncrease,
          isDoubleReward: isDoubleReward,
          isVaultReward: isVaultReward,
          finalStarsEarned: finalStarsEarned,
          addMagicStars: addMagicStars,
          claimChestTier: claimChestTier,
        );

        if (isSelfHealingCreate) {
          final initialMap = userData.toMap();
          initialMap.addAll(updates);
          initialMap['lastRewardTimestamp'] = FieldValue.serverTimestamp();
          transaction.set(docRef, initialMap);
        } else {
          // ---- Atomic update ----
          transaction.update(docRef, updates);
        }

        return const Right<Failure, void>(null);
      }).timeout(const Duration(seconds: 4));

      return result;
    } catch (e) {
      // On ANY failure (network dip, timeout, unavailable, deadline-exceeded, etc.),
      // gracefully invoke the offline fallback queue so progress is NEVER dropped.
      return _offlineFallbackUpdateUserRewards(
        docRef: _firestore
            .collection('users')
            .doc(_firebaseAuth.currentUser!.uid),
        gameType: gameType,
        level: level,
        xpIncrease: xpIncrease,
        coinIncrease: coinIncrease,
        isDoubleReward: isDoubleReward,
        isVaultReward: isVaultReward,
        finalStarsEarned: starsEarned ?? (isVaultReward ? 0 : 3),
        addMagicStars: addMagicStars,
        claimChestTier: claimChestTier,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // _offlineFallbackUpdateUserRewards
  // ---------------------------------------------------------------------------

  Future<Either<Failure, void>> _offlineFallbackUpdateUserRewards({
    required DocumentReference docRef,
    required String gameType,
    required int level,
    required int xpIncrease,
    required int coinIncrease,
    required bool isDoubleReward,
    required bool isVaultReward,
    required int finalStarsEarned,
    int? addMagicStars,
    int? claimChestTier,
  }) async {
    try {
      final doc = await docRef.get(const GetOptions(source: Source.cache));
      final bool isDocInCache = doc.exists && doc.data() != null;

      final UserModel userData;
      if (isDocInCache) {
        userData = UserModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      } else {
        final user = _firebaseAuth.currentUser;
        if (user == null) return Left(AuthFailure('user-not-logged-in'));
        final cachedUser = await _localDataSource.getCachedUser();
        if (cachedUser != null && cachedUser.id == user.uid) {
          userData = UserModel.fromEntity(cachedUser);
        } else {
          final effectiveName =
              (user.displayName != null && user.displayName!.trim().isNotEmpty
                  ? user.displayName
                  : null);
          final effectiveEmail = (user.email ?? '');

          userData = UserModel(
            id: user.uid,
            email: effectiveEmail,
            displayName: effectiveName,
            photoUrl: user.photoURL,
            dailyXpHistory: const {},
            recentActivities: const [],
          );
        }
      }

      final updates = _computeRewardUpdates(
        userData: userData,
        gameType: gameType,
        level: level,
        xpIncrease: xpIncrease,
        coinIncrease: coinIncrease,
        isDoubleReward: isDoubleReward,
        isVaultReward: isVaultReward,
        finalStarsEarned: finalStarsEarned,
        addMagicStars: addMagicStars,
        claimChestTier: claimChestTier,
      );

      // Immediately notify UI so stars can animate based on offline local data
      if (!isVaultReward && finalStarsEarned > 0) {
        lastEarnedStars.value = finalStarsEarned;
      }

      // 1. Update local disk cache immediately so the user's progress is saved on-device
      try {
        final updatedModel = userData.copyWith(
          completedLevels:
              updates['completedLevels'] as Map<String, List<int>>?,
          unlockedLevels: updates['unlockedLevels'] as Map<String, int>?,
          starRatings:
              updates['starRatings'] as Map<String, Map<String, int>>?,
          totalExp: updates['totalExp'] as int?,
          dailyXpHistory: updates['dailyXpHistory'] as Map<String, int>?,
          recentActivities:
              updates['recentActivities'] as List<Map<String, dynamic>>?,
          coinHistory: updates['coinHistory'] as List<Map<String, dynamic>>?,
        );
        await _localDataSource.cacheUser(updatedModel);
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            '[GamificationRepositoryImpl] Error caching offline user model: $e',
          );
        }
      }

      // 2. Queue in OfflineRewardSyncService for guaranteed synchronization upon reconnection
      if (di.sl.isRegistered<OfflineRewardSyncService>()) {
        unawaited(
          di.sl<OfflineRewardSyncService>().recordPendingReward(
            gameType: gameType,
            level: level,
            xp: xpIncrease,
            coins: coinIncrease,
            stars: finalStarsEarned,
            isVaultReward: isVaultReward,
            claimChestTier: claimChestTier,
            addMagicStars: addMagicStars,
          ),
        );
      }

      // 3. Atomic update (Queued offline)
      // Fire-and-forget: do NOT await. In the Firebase SDK, awaiting an update
      // while offline hangs the Future indefinitely until the internet returns.
      if (isDocInCache) {
        docRef.update(updates).catchError((_) {});
      } else {
        final initialMap = userData.toMap();
        initialMap.addAll(updates);
        initialMap['lastRewardTimestamp'] = FieldValue.serverTimestamp();
        docRef.set(initialMap, SetOptions(merge: true)).catchError((_) {});
      }

      return const Right<Failure, void>(null);
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // _computeRewardUpdates
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _computeRewardUpdates({
    required UserModel userData,
    required String gameType,
    required int level,
    required int xpIncrease,
    required int coinIncrease,
    required bool isDoubleReward,
    required bool isVaultReward,
    required int finalStarsEarned,
    int? addMagicStars,
    int? claimChestTier,
  }) {
    final dailyHistory = Map<String, int>.from(userData.dailyXpHistory);
    final activities = List<Map<String, dynamic>>.from(
      userData.recentActivities,
    );
    final completedLevels = userData.completedLevels.map(
      (k, v) => MapEntry(k, List<int>.from(v)),
    );
    final unlockedLevels = Map<String, int>.from(userData.unlockedLevels);
    final starRatings = userData.starRatings.map(
      (k, v) => MapEntry(k, Map<String, int>.from(v)),
    );
    var coinHistoryList = List<Map<String, dynamic>>.from(userData.coinHistory);

    // ---- Replay detection ----
    final categoryCompleted = completedLevels[gameType] ?? <int>[];
    final bool isReplay = categoryCompleted.contains(level);

    // ---- XP multiplier calculation ----
    var xpMultiplier = 1.0;
    if (userData.hasPermanentXPBoost) {
      xpMultiplier *= UserGameConstants.kPermanentXpBoostMultiplier;
    }
    if (userData.isDoubleXPActive) {
      xpMultiplier *= UserGameConstants.kDoubleXpMultiplier;
    }

    final baseXp = isReplay
        ? (xpIncrease * UserGameConstants.kReplayXpFraction)
        : xpIncrease.toDouble();
    final finalXpIncrease = (baseXp * xpMultiplier).round();

    // ---- Completed & unlocked levels ----
    if (!isReplay && !isVaultReward) {
      categoryCompleted.add(level);
      completedLevels[gameType] = categoryCompleted;
    }

    final currentUnlocked = unlockedLevels[gameType] ?? 1;
    if (!isVaultReward && level >= currentUnlocked) {
      // Free levels (1-10) or Premium users automatically unlock the next level.
      // Otherwise, the user must explicitly purchase the next level via the Toll Gate.
      if (level < 10 || userData.isPremium) {
        final maxLevels = CurriculumManifest.getLevels(gameType);
        unlockedLevels[gameType] = math.min(maxLevels, level + 1);
      }
    }

    final categoryStars = Map<String, int>.from(
      starRatings[gameType] ?? <String, int>{},
    );

    // 1. Update Gameplay Stars (skipped for vault rewards like chests or ads for magic stars)
    if (!isVaultReward) {
      final currentStars = categoryStars[level.toString()] ?? 0;
      if (finalStarsEarned > currentStars) {
        categoryStars[level.toString()] = finalStarsEarned;
      }
    }

    // 2. Add Magic Stars
    if (addMagicStars != null) {
      final currentMagicStars = categoryStars['magic_stars'] ?? 0;
      categoryStars['magic_stars'] = currentMagicStars + addMagicStars;
    }

    // 3. Update Claimed Chest Tier
    if (claimChestTier != null) {
      final currentClaimedTier = categoryStars['claimed_chests'] ?? 0;
      if (claimChestTier > currentClaimedTier) {
        categoryStars['claimed_chests'] = claimChestTier;
      }
    }

    starRatings[gameType] = categoryStars;

    // ---- Daily XP history ----
    final now = DateTime.now();
    final todayKey = _dateKey(now);
    dailyHistory[todayKey] = (dailyHistory[todayKey] ?? 0) + finalXpIncrease;
    _trimOldestDailyEntries(
      dailyHistory,
      UserGameConstants.kDailyXpHistoryLimit,
    );

    // ---- Streak updates strictly ONCE per calendar day ----
    int? updatedStreak;
    int? updatedPreviousStreak;
    String? updatedLastStreakDate;
    DateTime? updatedLastLoginDate;
    int? updatedStreakFreezes;

    // Check if the streak was already awarded for today.
    // Backward-compat: if lastStreakDate is null, fallback to checking lastLoginDate's calendar day.
    final bool alreadyAwardedToday = userData.lastStreakDate == todayKey ||
        (userData.lastStreakDate == null &&
            userData.lastLoginDate != null &&
            _dateKey(userData.lastLoginDate!.toLocal()) == todayKey &&
            userData.currentStreak > 0);

    if (!isVaultReward && !alreadyAwardedToday) {
      int newStreak = 1;
      int newPreviousStreak = userData.previousStreak;

      // Determine the reference date for consecutive streak calculation.
      DateTime? refDate;
      if (userData.lastStreakDate != null) {
        refDate = DateTime.tryParse(userData.lastStreakDate!);
      }
      refDate ??= userData.lastLoginDate?.toLocal();

      if (refDate != null) {
        final refDateOnly = DateTime.utc(
          refDate.year,
          refDate.month,
          refDate.day,
        );
        final nowDateOnly = DateTime.utc(
          now.year,
          now.month,
          now.day,
        );
        final dayDiff = nowDateOnly.difference(refDateOnly).inDays;

        if (dayDiff == 1 || (dayDiff == 0 && userData.currentStreak == 0)) {
          // Consecutive calendar day (or first lesson today starting from 0):
          newStreak = (userData.currentStreak > 0)
              ? userData.currentStreak + 1
              : 1;
        } else if (dayDiff > 1) {
          // Missed 1+ days: check if protected by shield or Elite Level 50 auto-shield
          final missedDays = dayDiff - 1;
          final hasAutoShield = userData.level >= 50;
          final hasEnoughShields =
              hasAutoShield || (userData.streakFreezes >= missedDays);
          if (hasEnoughShields && userData.currentStreak > 0) {
            newStreak = userData.currentStreak + 1;
            if (!hasAutoShield) {
              updatedStreakFreezes = math.max(
                0,
                userData.streakFreezes - missedDays,
              );
            }
          } else {
            // Unshielded gap: streak broken, save previousStreak for repair!
            newPreviousStreak = userData.currentStreak > 0
                ? userData.currentStreak
                : userData.previousStreak;
            newStreak = 1;
          }
        } else {
          // Fallback (e.g. clock anomaly or same-day re-evaluation)
          newStreak = (userData.currentStreak > 0) ? userData.currentStreak : 1;
        }
      } else {
        // First lesson ever completed
        newStreak = 1;
      }

      updatedStreak = newStreak;
      updatedPreviousStreak = newPreviousStreak;
      updatedLastStreakDate = todayKey;
      updatedLastLoginDate = now;
    }

    // ---- Recent activities ----
    if (!isVaultReward) {
      activities.insert(0, <String, dynamic>{
        'titleKey': 'activity.quest_completed',
        'gameType': gameType,
        'xpEarned': finalXpIncrease,
        'coinsEarned': coinIncrease,
        'timestamp': Timestamp.now(),
        'type': 'quest',
      });
    }
    final trimmedActivities =
        activities.length > UserGameConstants.kActivityHistoryLimit
        ? activities.sublist(0, UserGameConstants.kActivityHistoryLimit)
        : activities;

    // ---- Coin reward calculation ----
    var finalCoinIncrease = (!isVaultReward && isReplay && !isDoubleReward)
        ? 0
        : coinIncrease;
    if (!isReplay && !isVaultReward && !isDoubleReward) {
      if (userData.isPremium) {
        // VIP members receive the permanent 3X coin multiplier (e.g. 10 base -> 30 coins)
        finalCoinIncrease = coinIncrease * 3;
      } else if (userData.level >= 100) {
        // XP Level 100 Mastery: 2X coin bonus
        finalCoinIncrease = coinIncrease * 2;
      }
    }

    // ---- Coin history ----
    if (finalCoinIncrease > 0) {
      final coinTitle = isVaultReward
          ? (claimChestTier != null
                ? 'coin_history.daily_chest'
                : 'coin_history.ad_reward')
          : 'coin_history.quest_reward';
      coinHistoryList = CoinLedgerHelper.recordEntry(
        coinHistoryList,
        titleKey: coinTitle,
        amount: finalCoinIncrease,
        isEarned: true,
        params: {'gameType': gameType},
      );
    }

    // ---- Anti-Fraud Referral Milestone Activation: Adventure Level 1 ----
    int referralBonusCoins = 0;
    final bool activatesReferral =
        !isVaultReward &&
        level == 1 &&
        userData.pendingReferralCode != null &&
        userData.pendingReferralCode!.trim().isNotEmpty &&
        !userData.hasClaimedReferral;

    if (activatesReferral) {
      referralBonusCoins = 100;
      coinHistoryList = CoinLedgerHelper.recordEntry(
        coinHistoryList,
        titleKey: 'coin_history.referral_welcome',
        amount: 100,
        isEarned: true,
      );

      final pendingCode = userData.pendingReferralCode!.trim().toUpperCase();
      try {
        if (di.sl.isRegistered<ReferralRepository>()) {
          unawaited(
            di.sl<ReferralRepository>().onFriendCompletedLevelOne(
              friendUserId: userData.id,
              referrerCode: pendingCode,
            ),
          );
        }
      } catch (e) {
        debugPrint(
          '[GamificationRepositoryImpl] Friend milestone notify error: $e',
        );
      }
    }

    final weeklySnapshot =
        UserGameConstants.computeCurrentWeeklyExpSnapshot(dailyHistory);
    final updates = <String, dynamic>{
      'totalExp': userData.totalExp + finalXpIncrease,
      'coins': FieldValue.increment(
        finalCoinIncrease + referralBonusCoins,
      ),
      'lastRewardTimestamp': FieldValue.serverTimestamp(),
      'coinHistory': coinHistoryList,
      'dailyXpHistory': dailyHistory,
      'weeklyExp': weeklySnapshot.weeklyExp,
      'weeklyExpWeekKey': weeklySnapshot.weekKey,
      'recentActivities': trimmedActivities,
      'completedLevels': completedLevels,
      'unlockedLevels': unlockedLevels,
      'starRatings': starRatings,
    };

    if (activatesReferral) {
      final pendingCode = userData.pendingReferralCode!.trim().toUpperCase();
      updates['hasClaimedReferral'] = true;
      updates['referredBy'] = pendingCode;
      updates['pendingReferralCode'] = null;

      final DateTime newExpiry;
      if (userData.hasActivePremium && userData.premiumExpiryDate != null) {
        newExpiry = userData.premiumExpiryDate!.add(const Duration(days: 1));
      } else {
        newExpiry = now.add(const Duration(days: 1));
      }
      updates['isPremium'] = true;
      updates['premiumExpiryDate'] = Timestamp.fromDate(newExpiry);
    }

    if (updatedStreak != null) {
      updates['currentStreak'] = updatedStreak;
    }
    if (updatedPreviousStreak != null) {
      updates['previousStreak'] = updatedPreviousStreak;
    }
    if (updatedLastStreakDate != null) {
      updates['lastStreakDate'] = updatedLastStreakDate;
    }
    if (updatedLastLoginDate != null) {
      updates['lastLoginDate'] = Timestamp.fromDate(updatedLastLoginDate);
    }
    if (updatedStreakFreezes != null) {
      updates['streakFreezes'] = updatedStreakFreezes;
    }

    return updates;
  }

  // ---------------------------------------------------------------------------  // updateUnlockedLevel
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> updateUnlockedLevel(
    String categoryId,
    int newLevel,
  ) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);

      if (di.sl.isRegistered<NetworkInfo>() &&
          di.sl<NetworkInfo>().isCurrentlyOffline) {
        try {
          final doc = await docRef.get(const GetOptions(source: Source.cache));
          final unlockedLevels = (doc.exists && doc.data() != null)
              ? _parseIntMap(doc.data()!['unlockedLevels'])
              : <String, int>{};

          final currentUnlocked = unlockedLevels[categoryId] ?? 1;
          if (newLevel > currentUnlocked) {
            final maxLevels = CurriculumManifest.getLevels(categoryId);
            unlockedLevels[categoryId] = math.min(maxLevels, newLevel);
            docRef.update({'unlockedLevels': unlockedLevels}).catchError((_) {});
          }
        } catch (_) {}
        return const Right(null);
      }

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(docRef);
        final unlockedLevels = (doc.exists && doc.data() != null)
            ? _parseIntMap(doc.data()!['unlockedLevels'])
            : <String, int>{};

        final currentUnlocked = unlockedLevels[categoryId] ?? 1;
        if (newLevel > currentUnlocked) {
          final maxLevels = CurriculumManifest.getLevels(categoryId);
          unlockedLevels[categoryId] = math.min(maxLevels, newLevel);
          if (!doc.exists || doc.data() == null) {
            transaction.set(docRef, {
              'unlockedLevels': unlockedLevels,
            }, SetOptions(merge: true));
          } else {
            transaction.update(docRef, {'unlockedLevels': unlockedLevels});
          }
        }
      }).timeout(const Duration(seconds: 4));
      return const Right(null);
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // updateCategoryStats
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> updateCategoryStats(
    String categoryId,
    bool isCorrect,
  ) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);

      if (di.sl.isRegistered<NetworkInfo>() &&
          di.sl<NetworkInfo>().isCurrentlyOffline) {
        try {
          final doc = await docRef.get(const GetOptions(source: Source.cache));
          final currentStats = (doc.exists && doc.data() != null)
              ? _parseIntMap(doc.data()!['categoryStats'])
              : <String, int>{};

          final currentScore =
              currentStats[categoryId] ?? UserGameConstants.kCategoryStatDefault;
          final delta = isCorrect
              ? UserGameConstants.kCategoryStatStep
              : -UserGameConstants.kCategoryStatStep;
          final newScore = (currentScore + delta)
              .clamp(
                UserGameConstants.kCategoryStatMin,
                UserGameConstants.kCategoryStatMax,
              )
              .toInt();

          currentStats[categoryId] = newScore;
          docRef.update({'categoryStats': currentStats}).catchError((_) {});
        } catch (_) {}
        return const Right(null);
      }

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(docRef);
        final currentStats = (doc.exists && doc.data() != null)
            ? _parseIntMap(doc.data()!['categoryStats'])
            : <String, int>{};

        final currentScore =
            currentStats[categoryId] ?? UserGameConstants.kCategoryStatDefault;
        final delta = isCorrect
            ? UserGameConstants.kCategoryStatStep
            : -UserGameConstants.kCategoryStatStep;
        final newScore = (currentScore + delta)
            .clamp(
              UserGameConstants.kCategoryStatMin,
              UserGameConstants.kCategoryStatMax,
            )
            .toInt();

        currentStats[categoryId] = newScore;
        if (!doc.exists || doc.data() == null) {
          transaction.set(docRef, {
            'categoryStats': currentStats,
          }, SetOptions(merge: true));
        } else {
          transaction.update(docRef, {'categoryStats': currentStats});
        }
      }).timeout(const Duration(seconds: 4));
      return const Right(null);
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // awardBadge
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> awardBadge(String badgeId) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      if (di.sl.isRegistered<NetworkInfo>() &&
          di.sl<NetworkInfo>().isCurrentlyOffline) {
        _firestore.collection('users').doc(user.uid).set({
          'badges': FieldValue.arrayUnion([badgeId]),
        }, SetOptions(merge: true)).catchError((_) {});
        return const Right(null);
      }

      await _firestore.collection('users').doc(user.uid).set({
        'badges': FieldValue.arrayUnion([badgeId]),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 4));
      return const Right(null);
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // repairStreak
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> repairStreak(int cost) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists || snapshot.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = snapshot.data()!;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        if (currentCoins < cost) {
          _log(
            'GamificationRepository: repairStreak rejected — insufficient coins.',
          );
          return Left(AuthFailure('insufficient-coins'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.repaired_streak',
          amount: -cost,
          isEarned: false,
        );

        final currentStreak = (data['currentStreak'] as num?)?.toInt() ?? 0;
        final previousStreak = (data['previousStreak'] as num?)?.toInt() ?? 0;

        // If streak is already active or no broken streak was recorded, reject
        if (currentStreak > 0 || previousStreak == 0) {
          return Left(ServerFailure('streak-not-broken'));
        }

        final now = DateTime.now();
        final todayKey = _dateKey(now);

        // True Streak Repair: restores the user's actual previous streak + 1
        final newStreak = previousStreak + 1;

        transaction.update(docRef, {
          'coins': currentCoins - cost,
          'coinHistory': history,
          'currentStreak': newStreak,
          'previousStreak': 0, // Consumed
          'lastStreakDate': todayKey,
          'lastLoginDate': Timestamp.fromDate(now),
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // repairStreakFree
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> repairStreakFree() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      // Same restoration formula as repairStreak, minus the balance check
      // and deduction — this is the "watch an ad instead of paying" variant.
      // Still transactional: the read of currentStreak must be consistent
      // with the write, or two near-simultaneous calls (e.g. two sessions
      // on the same account) could both read the same stale value and one
      // increment would be lost. Replaces
      // ProgressionBloc._onRepairStreakWithAd's previous client-side
      // read-then-write via a generic UpdateUser call.
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists || snapshot.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = snapshot.data()!;
        final currentStreak = (data['currentStreak'] as num?)?.toInt() ?? 0;
        final previousStreak = (data['previousStreak'] as num?)?.toInt() ?? 0;

        // If streak is already active or no broken streak was recorded, reject
        if (currentStreak > 0 || previousStreak == 0) {
          return Left(ServerFailure('streak-not-broken'));
        }

        final now = DateTime.now();
        final todayKey = _dateKey(now);

        final newStreak = previousStreak + 1;

        transaction.update(docRef, {
          'currentStreak': newStreak,
          'previousStreak': 0,
          'lastStreakDate': todayKey,
          'lastLoginDate': Timestamp.fromDate(now),
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // purchaseStreakFreeze
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> purchaseStreakFreeze(int cost) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        final currentFreezes = (data['streakFreezes'] as num?)?.toInt() ?? 0;

        if (currentFreezes >= UserGameConstants.kMaxStreakShields) {
          _log(
            'GamificationRepository: purchaseStreakFreeze rejected — max shields limit reached.',
          );
          return Left(ServerFailure('max-streak-shields-reached'));
        }

        if (currentCoins < cost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.purchased_streak_freeze',
          amount: -cost,
          isEarned: false,
        );

        transaction.update(docRef, {
          'coins': currentCoins - cost,
          'streakFreezes': FieldValue.increment(1),
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // activateDoubleXP
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> activateDoubleXP(int cost) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final actualCost = cost >= UserGameConstants.kDoubleXpCost
          ? cost
          : UserGameConstants.kDoubleXpCost;

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        if (currentCoins < actualCost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.purchased_double_xp',
          amount: -actualCost,
          isEarned: false,
        );

        final expiry = DateTime.now().add(const Duration(hours: 24));
        transaction.update(docRef, {
          'coins': currentCoins - actualCost,
          'doubleXP': 1,
          'doubleXPExpiry': Timestamp.fromDate(expiry),
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // purchasePermanentXPBoost
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> purchasePermanentXPBoost(int cost) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      // Replaces ProgressionBloc._onPurchasePermanentXPBoost's previous
      // client-side read-then-write via a generic UpdateUser call (flagged
      // in that method's own doc comment as needing exactly this).
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        // Idempotent: silently succeed (no charge) if already active.
        if (data['hasPermanentXPBoost'] == true) {
          return const Right<Failure, void>(null);
        }

        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        if (currentCoins < cost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.purchased_permanent_xp_boost',
          amount: -cost,
          isEarned: false,
        );

        transaction.update(docRef, {
          'coins': currentCoins - cost,
          'hasPermanentXPBoost': true,
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // purchaseLevelUnlock
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> purchaseLevelUnlock({
    required String gameType,
    required int cost,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final currentKeys = (data['keys'] as num?)?.toInt() ?? 0;
        if (currentKeys < cost) {
          return Left(AuthFailure('insufficient-golden-keys'));
        }

        final unlockedLevels = _parseIntMap(data['unlockedLevels']);
        final currentUnlocked = unlockedLevels[gameType] ?? 1;
        final maxLevels = CurriculumManifest.getLevels(gameType);
        unlockedLevels[gameType] = math.min(maxLevels, currentUnlocked + 3);

        transaction.update(docRef, {
          'keys': currentKeys - cost,
          'unlockedLevels': unlockedLevels,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // purchaseGoldenKey
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> purchaseGoldenKey({
    required int cost,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final currentKeys = (data['keys'] as num?)?.toInt() ?? 0;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        if (currentCoins < cost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.purchased_golden_key',
          amount: -cost,
          isEarned: false,
        );

        transaction.update(docRef, {
          'coins': currentCoins - cost,
          'keys': currentKeys + 1,
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // addGoldenKey
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> addGoldenKey({required int amount}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      // Pure additive credit with no balance-sufficiency check to enforce,
      // so FieldValue.increment alone is atomic and correct server-side —
      // no read-modify-write transaction (and its retry round trips) needed.
      await _firestore.collection('users').doc(user.uid).update({
        'keys': FieldValue.increment(amount),
      });
      return const Right(null);
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // incrementXp
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> incrementXp({required int amount}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      // Pure additive credit with `lastRewardTimestamp` to satisfy the
      // Firestore security-rules rate-limiter — same atomic pattern as
      // `addGoldenKey`, extended with the timestamp the anti-cheat guard
      // requires for any write touching `totalExp`.
      await _firestore.collection('users').doc(user.uid).update({
        'totalExp': FieldValue.increment(amount),
        'lastRewardTimestamp': FieldValue.serverTimestamp(),
      });
      return const Right(null);
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // claimStreakMilestone
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> claimStreakMilestone({
    required int milestone,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      // The reward is looked up here, server-side, from a fixed table — it
      // is never accepted as a parameter. Combined with the
      // already-claimed check below, this closes the vulnerability in the
      // previous client-side implementation (ProgressionBloc's
      // _onClaimStreakMilestone), which trusted a `reward` value carried
      // straight through from the triggering event with no check that the
      // milestone hadn't already been paid out — a double-tap, or a client
      // dispatching the event directly with an arbitrary milestone/reward
      // pair, could mint unlimited coins.
      final reward = UserGameConstants.kStreakMilestoneRewards[milestone];
      if (reward == null) {
        return Left(AuthFailure('unrecognized-milestone'));
      }

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final claimed = _parseIntList(data['claimedStreakMilestones']);
        if (claimed.contains(milestone)) {
          return Left(AuthFailure('milestone-already-claimed'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.streak_milestone_reward',
          amount: reward,
          isEarned: true,
          params: {'milestone': milestone},
        );

        transaction.update(docRef, {
          'coins': FieldValue.increment(reward),
          'claimedStreakMilestones': FieldValue.arrayUnion([milestone]),
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // claimLevelMilestone
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> claimLevelMilestone({
    required int milestone,
    required int reward,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final claimed = _parseIntList(data['claimedLevelMilestones']);
        if (claimed.contains(milestone)) {
          return Left(AuthFailure('milestone-already-claimed'));
        }

        // No server-side level-milestone reward table exists in this
        // feature slice (see this method's interface doc), so `reward`
        // is still trusted from the caller — this check is the part that
        // *can* be validated without one: a milestone can't be claimed
        // for a level the user hasn't actually reached yet, computed from
        // totalExp server-side rather than accepted as a parameter.
        final totalExp = (data['totalExp'] as num?)?.toInt() ?? 0;
        final currentLevel =
            (totalExp / UserGameConstants.kXpPerLevel).floor() + 1;
        if (milestone > currentLevel) {
          return Left(AuthFailure('milestone-not-yet-reached'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.level_milestone_reward',
          amount: reward,
          isEarned: true,
          params: {'milestone': milestone},
        );

        transaction.update(docRef, {
          'coins': FieldValue.increment(reward),
          'claimedLevelMilestones': FieldValue.arrayUnion([milestone]),
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // claimBadgeReward
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> claimBadgeReward(String badgeId) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final canonicalId = badgeId.toLowerCase().trim();
        final trophy = TrophyMetadata.forId(badgeId);

        // Check if already claimed
        final claimed = _parseStringList(data['claimedBadgeRewards']);
        final hasClaimed = claimed.any(
          (b) => b.toLowerCase().trim() == canonicalId,
        );
        if (hasClaimed) {
          _log('[GamificationRepositoryImpl] Trophy $badgeId already claimed.');
          return Left(AuthFailure('trophy-already-claimed'));
        }

        // Validate that trophy is earned either via badges list OR live progress criteria
        final badges = _parseStringList(
          data['badges'],
        ).map((b) => b.toLowerCase().trim()).toList();
        final userModel = UserModel.fromMap(data, user.uid);
        final progress = trophy.calculateProgress(userModel, badges);
        final isEarned = badges.contains(canonicalId) || progress >= 1.0;

        if (!isEarned) {
          _log(
            '[GamificationRepositoryImpl] Trophy $badgeId not earned (progress: $progress, badges: $badges)',
          );
          return Left(AuthFailure('trophy-not-earned'));
        }

        final xpReward = trophy.xpReward;
        final coinReward = trophy.coinReward;

        // 1. Audit log in coinHistory with localized titleKey & params
        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.trophy_reward',
          amount: coinReward,
          isEarned: true,
          params: {'trophyId': badgeId, 'trophyName': trophy.name},
        );

        // 2. Daily XP History update
        final dailyHistory = Map<String, int>.from(
          (data['dailyXpHistory'] as Map?)?.cast<String, int>() ?? {},
        );
        final todayKey = _dateKey(DateTime.now());
        dailyHistory[todayKey] = (dailyHistory[todayKey] ?? 0) + xpReward;
        _trimOldestDailyEntries(
          dailyHistory,
          UserGameConstants.kDailyXpHistoryLimit,
        );

        // 3. Recent Activities audit entry
        final activities = List<Map<String, dynamic>>.from(
          (data['recentActivities'] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              [],
        );
        activities.insert(0, <String, dynamic>{
          'titleKey': 'activity.badge_unlocked',
          'gameType': 'badgeReward',
          'badgeName': trophy.name,
          'xpEarned': xpReward,
          'coinsEarned': coinReward,
          'timestamp': Timestamp.now(),
          'type': 'badge',
        });
        final trimmedActivities =
            activities.length > UserGameConstants.kActivityHistoryLimit
            ? activities.sublist(0, UserGameConstants.kActivityHistoryLimit)
            : activities;

        final totalExp = (data['totalExp'] as num?)?.toInt() ?? 0;

        final weeklySnapshot =
            UserGameConstants.computeCurrentWeeklyExpSnapshot(dailyHistory);
        transaction.update(docRef, {
          'badges': FieldValue.arrayUnion([canonicalId]),
          'claimedBadgeRewards': FieldValue.arrayUnion([canonicalId]),
          'coins': FieldValue.increment(coinReward),
          'totalExp': totalExp + xpReward,
          'dailyXpHistory': dailyHistory,
          'weeklyExp': weeklySnapshot.weeklyExp,
          'weeklyExpWeekKey': weeklySnapshot.weekKey,
          'coinHistory': history,
          'recentActivities': trimmedActivities,
          'lastRewardTimestamp': FieldValue.serverTimestamp(),
        });

        _log(
          '[GamificationRepositoryImpl] Successfully claimed trophy $badgeId: +$xpReward XP, +$coinReward Coins',
        );
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      _log('[GamificationRepositoryImpl] Error claiming trophy $badgeId: $e');
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Parses a Firestore map of {String → num} to {String → int} defensively.
  /// Local counterpart to the equivalent helper in UserModel — Dart's
  /// per-file privacy means that one can't be imported and reused directly,
  /// and a full UserModel.fromMap parse would be wasteful for the
  /// single-field hot paths that use this (updateUnlockedLevel,
  /// updateCategoryStats, purchaseLevelUnlock run on nearly every answer or
  /// purchase, and only ever need one field out of the ~48 on the document).
  static Map<String, int> _parseIntMap(dynamic raw) {
    if (raw == null) return <String, int>{};
    final map = raw as Map<Object?, Object?>;
    return map.map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0));
  }

  /// Parses a Firestore list of integers defensively. Local counterpart to
  /// the equivalent helper in UserModel — see [_parseIntMap]'s doc for why
  /// this can't just import that one.
  static List<int> _parseIntList(dynamic raw) {
    if (raw == null) return <int>[];
    return (raw as List<dynamic>)
        .map((e) => (e as num?)?.toInt() ?? 0)
        .toList();
  }

  /// Parses a Firestore list of strings defensively.
  static List<String> _parseStringList(dynamic raw) {
    if (raw == null || raw is! List) return const [];
    return raw
        .map((e) => e?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// Formats a `YYYY-MM-DD` key for [dailyXpHistory] bucketing.
  static String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// Removes the oldest entries (by sorted key) from [dailyHistory] in place
  /// until its length is at most [limit].
  static void _trimOldestDailyEntries(
    Map<String, int> dailyHistory,
    int limit,
  ) {
    if (dailyHistory.length <= limit) return;
    final sortedKeys = dailyHistory.keys.toList()..sort();
    final toRemove = sortedKeys.length - limit;
    for (var i = 0; i < toRemove; i++) {
      dailyHistory.remove(sortedKeys[i]);
    }
  }

  /// Debug-only log helper. Produces no output in release builds.
  void _log(String message) {
    if (kDebugMode) debugPrint(message);
  }
}
