import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/data/repositories/firebase_failure_handler_mixin.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/repositories/shop_repository.dart';

/// Concrete implementation of [ShopRepository] managing virtual currency
/// balances, daily reward claims, hint packs, and accessory management.
///
/// All write operations that involve balance checks or duplicate-claim guards
/// run inside Firestore transactions, eliminating double-spend and double-claim
/// race conditions.
class ShopRepositoryImpl
    with FirebaseFailureHandlerMixin
    implements ShopRepository {
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  /// Creates a [ShopRepositoryImpl] instance with optional Firebase overrides.
  ShopRepositoryImpl({
    firebase_auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  }) : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // updateUserCoins
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> updateUserCoins(
    int amountChange, {
    String? title,
    bool? isEarned,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);

      // Always use a transaction to keep the coin history log consistent with
      // the balance change — even when no title is provided.
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = doc.data()!;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;

        // Only a spend (negative delta) can ever overdraw the balance;
        // earning coins is always safe to apply unconditionally. This check
        // did not exist before — any caller passing a negative amountChange
        // larger than the current balance could silently push coins below
        // zero, since FieldValue.increment has no floor of its own.
        if (amountChange < 0 && currentCoins + amountChange < 0) {
          _log(
            'ShopRepository: updateUserCoins rejected — insufficient balance for ${user.uid}.',
          );
          return Left(AuthFailure('insufficient-coins'));
        }

        final updates = <String, dynamic>{
          'coins': FieldValue.increment(amountChange),
        };

        if (amountChange > 0) {
          updates['lastRewardTimestamp'] = FieldValue.serverTimestamp();
        }

        if (title != null) {
          final history = CoinLedgerHelper.recordEntry(
            CoinLedgerHelper.parseMapList(data['coinHistory']),
            titleKey: title,
            amount: amountChange,
            isEarned: isEarned ?? (amountChange > 0),
          );
          updates['coinHistory'] = history;
        }

        transaction.update(docRef, updates);
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // claimDailyGift
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> claimDailyGift() async {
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

        final userData = UserModel.fromMap(doc.data()!, doc.id);
        final now = DateTime.now();
        final lastGift = userData.lastDailyRewardDate;
        if (lastGift != null) {
          final isSameDay = _isSameCalendarDay(lastGift, now);
          final isFuture = lastGift.isAfter(
            now.add(const Duration(minutes: 5)),
          );
          if (isSameDay || isFuture) {
            return Left(AuthFailure('daily-gift-already-claimed'));
          }
        }

        // Reward scales with the day of month to provide variety.
        final reward =
            UserGameConstants.kDailyGiftBaseReward +
            (now.day % 5) * UserGameConstants.kDailyGiftCycleIncrement;

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(doc.data()!['coinHistory']),
          titleKey: 'coin_history.daily_gift',
          amount: reward,
          isEarned: true,
        );

        transaction.update(docRef, {
          'coins': FieldValue.increment(reward),
          'coinHistory': history,
          'lastDailyRewardDate': Timestamp.now(),
          'lastRewardTimestamp': FieldValue.serverTimestamp(),
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // claimDailyChest
  // ---------------------------------------------------------------------------

  /// Claims the daily chest reward of [amount] coins.
  ///
  /// Duplicate-claim guard: reads [lastDailyRewardDate] inside the transaction
  /// and rejects if the chest was already claimed today. Shares the same date
  /// field as [claimDailyGift] — the two rewards are mutually exclusive within
  /// the same calendar day by design.
  @override
  Future<Either<Failure, void>> claimDailyChest(int amount) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      _log(
        'ShopRepository: Daily Chest claim initiated for ${user.uid} (amount: $amount)',
      );

      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists || doc.data() == null) {
          return Left(ServerFailure('user-data-not-found'));
        }

        // Guard: reject if chest was already claimed today. Parsed through
        // UserModel.fromMap (same as claimDailyGift) rather than a direct
        // `as Timestamp` cast — the raw cast would throw if this field was
        // ever anything else (an ISO string from a migration, for example),
        // where UserModel's parser already handles that defensively.
        final userData = UserModel.fromMap(doc.data()!, doc.id);
        final lastClaim = userData.lastDailyRewardDate;
        if (lastClaim != null) {
          final now = DateTime.now();
          final isSameDay = _isSameCalendarDay(lastClaim, now);
          final isFuture = lastClaim.isAfter(
            now.add(const Duration(minutes: 5)),
          );
          if (isSameDay || isFuture) {
            return Left(AuthFailure('daily-chest-already-claimed'));
          }
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(doc.data()!['coinHistory']),
          titleKey: 'coin_history.daily_chest',
          amount: amount,
          isEarned: true,
        );

        transaction.update(docRef, {
          'coins': FieldValue.increment(amount),
          'coinHistory': history,
          'lastDailyRewardDate': Timestamp.now(),
          'lastRewardTimestamp': FieldValue.serverTimestamp(),
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      _log('ShopRepository: Daily Chest ERROR: $e');
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // useHint
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> useHint() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);

      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = snapshot.data();
        final isPremium = (data?['isPremium'] as bool?) ?? false;
        final hintCount = (data?['hintCount'] as num?)?.toInt() ?? 0;
        if (isPremium) {
          // Premium subscribers enjoy unlimited hint access without consuming their stored hint tokens.
          return const Right<Failure, void>(null);
        } else if (hintCount > 0) {
          transaction.update(docRef, {'hintCount': FieldValue.increment(-1)});
          return const Right<Failure, void>(null);
        } else {
          _log('ShopRepository: useHint failed — no hints available.');
          return Left(AuthFailure('no-hints-available'));
        }
      });
    } catch (e) {
      _log('ShopRepository: useHint ERROR: $e');
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // purchaseHint
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, void>> purchaseHint(int cost, int hintAmount) async {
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
        final coins = (data['coins'] as num?)?.toInt() ?? 0;
        if (coins < cost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final history = CoinLedgerHelper.recordEntry(
          CoinLedgerHelper.parseMapList(data['coinHistory']),
          titleKey: 'coin_history.purchased_hint_pack',
          amount: -cost,
          isEarned: false,
        );

        transaction.update(docRef, {
          'coins': FieldValue.increment(-cost),
          'hintCount': FieldValue.increment(hintAmount),
          'coinHistory': history,
        });
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // buyVowlMascot
  // ---------------------------------------------------------------------------

  /// Replaces ProfileBloc._onBuyVowlMascot's previous client-side
  /// read-then-write via a generic UpdateUser call.
  @override
  Future<Either<Failure, void>> buyVowlMascot({
    required String mascotId,
    required int cost,
  }) async {
    try {
      if (!VowlAssets.mascotMap.containsKey(mascotId)) {
        return Left(ServerFailure('invalid-mascot'));
      }
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = snapshot.data()!;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        final owned = List<String>.from(
          data['vowlOwnedMascots'] as List? ?? [],
        );

        final alreadyOwned = owned.contains(mascotId);
        final canonicalCost = VowlAssets.mascotPrices[mascotId] ?? cost;
        if (!alreadyOwned && currentCoins < canonicalCost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final updates = <String, dynamic>{'vowlMascot': mascotId};
        if (data['buddyNicknames'] == null && data['buddyNickname'] is String) {
          final legacyNick = (data['buddyNickname'] as String).trim();
          if (legacyNick.isNotEmpty) {
            final prevKey = VowlAssets.resolveMascotKey(
              data['vowlMascot'] as String?,
            );
            updates['buddyNicknames'] = {prevKey: legacyNick};
            updates['buddyNickname'] = null;
          }
        }
        if (!alreadyOwned) {
          updates['coins'] = currentCoins - canonicalCost;
          updates['vowlOwnedMascots'] = FieldValue.arrayUnion([mascotId]);
          updates['coinHistory'] = CoinLedgerHelper.recordEntry(
            CoinLedgerHelper.parseMapList(data['coinHistory']),
            titleKey: 'coin_history.purchased_mascot',
            amount: -canonicalCost,
            isEarned: false,
          );
        }

        transaction.update(docRef, updates);
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // buyVowlAccessory
  // ---------------------------------------------------------------------------

  /// Replaces ProfileBloc._onBuyVowlAccessory's previous client-side
  /// read-then-write via a generic UpdateUser call (flagged in that
  /// method's own doc comment as needing exactly this).
  @override
  Future<Either<Failure, void>> buyVowlAccessory({
    required String accessoryId,
    required int cost,
  }) async {
    try {
      if (!VowlAssets.hasAccessory(accessoryId)) {
        return Left(ServerFailure('invalid-accessory'));
      }
      final user = _firebaseAuth.currentUser;
      if (user == null) return Left(AuthFailure('user-not-logged-in'));

      final docRef = _firestore.collection('users').doc(user.uid);
      return await _firestore.runTransaction<Either<Failure, void>>((
        transaction,
      ) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) {
          return Left(ServerFailure('user-data-not-found'));
        }

        final data = snapshot.data()!;
        final currentCoins = (data['coins'] as num?)?.toInt() ?? 0;
        final owned = List<String>.from(
          data['vowlOwnedAccessories'] as List? ?? [],
        );

        final alreadyOwned = owned.contains(accessoryId);
        final canonicalCost = VowlAssets.accessoryPrices[accessoryId] ?? cost;
        if (!alreadyOwned && currentCoins < canonicalCost) {
          return Left(AuthFailure('insufficient-coins'));
        }

        final slot = VowlAssets.getAccessorySlot(accessoryId);
        final equippedMap = <String, String>{};
        final rawEquipped = data['vowlEquippedAccessories'];
        if (rawEquipped is Map) {
          for (final entry in rawEquipped.entries) {
            if (entry.key != null && entry.value != null) {
              equippedMap[entry.key.toString()] = entry.value.toString();
            }
          }
        } else {
          final legacy = data['vowlEquippedAccessory'] as String?;
          if (VowlAssets.hasAccessory(legacy)) {
            equippedMap[VowlAssets.getAccessorySlot(legacy!).name] = legacy;
          }
        }
        equippedMap[slot.name] = accessoryId;

        final updates = <String, dynamic>{
          'vowlEquippedAccessory': accessoryId,
          'vowlEquippedAccessories': equippedMap,
        };
        if (!alreadyOwned) {
          updates['coins'] = currentCoins - canonicalCost;
          updates['vowlOwnedAccessories'] = FieldValue.arrayUnion([
            accessoryId,
          ]);
          updates['coinHistory'] = CoinLedgerHelper.recordEntry(
            CoinLedgerHelper.parseMapList(data['coinHistory']),
            titleKey: 'coin_history.purchased_accessory',
            amount: -canonicalCost,
            isEarned: false,
          );
        }

        transaction.update(docRef, updates);
        return const Right<Failure, void>(null);
      });
    } catch (e) {
      return Left(handleFirebaseException(e));
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// True if [a] and [b] fall on the same calendar day (year/month/day) in
  /// local time. Normalizes both instances with `.toLocal()` to prevent
  /// time-zone skew between UTC timestamps and device local time around midnight.
  static bool _isSameCalendarDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  void _log(String message) {
    if (kDebugMode) debugPrint(message);
  }
}
