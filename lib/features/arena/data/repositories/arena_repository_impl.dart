import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/features/arena/data/services/arena_curriculum_engine.dart';
import 'package:vowl/features/arena/data/utils/arena_ai_difficulty_engine.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

class _ActiveQueueSearch {
  final String userId;
  final String roomCode;
  final Completer<ArenaDuelSession?> completer;
  StreamSubscription? subscription;
  bool isCanceled = false;

  _ActiveQueueSearch({
    required this.userId,
    required this.roomCode,
    required this.completer,
  });
}

class MatchmakingCanceledException implements Exception {
  final String message;
  const MatchmakingCanceledException([
    this.message = 'Matchmaking cancelled by user',
  ]);

  @override
  String toString() => message;
}

class _CachedMatchHistory {
  final List<ArenaMatchRecord> records;
  final int coveredLimit;
  final DateTime fetchedAt;
  final bool hasRemoteSync;

  const _CachedMatchHistory({
    required this.records,
    required this.coveredLimit,
    required this.fetchedAt,
    required this.hasRemoteSync,
  });
}

class ArenaRepositoryImpl implements ArenaRepository {
  final FirebaseFirestore _firestore;
  final Random _secureRandom;
  final SharedPreferences? _preferences;
  int _sessionConsecutiveWins = 0;
  final Map<String, _ActiveQueueSearch> _activeSearches = {};
  final Map<String, _CachedMatchHistory> _historyCache = {};
  final Map<String, int> _knownRemoteHistoryCount = {};
  final Map<String, int> _writesSincePrune = {};
  final Set<String> _usersWithPendingQueueTicket = {};

  static const Duration _kNetworkTimeout = Duration(seconds: 10);
  static const Duration _kHistoryCacheTtl = Duration(minutes: 5);
  static const int _kMaxRoomCodeAttempts = 5;
  static const int _kStakeCoins = 30;
  static const int _kWinnerPayout = 50;
  static const int _kLoserPayout = 10;
  static const int _kMaxMatchHistoryCount = 50;
  static const int _kPruneQueryLimit = 65;
  static const int _kPruneIntervalWrites = 10;
  static const String _kLocalHistoryKeyPrefix = 'arena_match_history_v1_';
  static const String _kKnownCountKeyPrefix = 'arena_history_count_v1_';
  static const String _kWritesSincePruneKeyPrefix =
      'arena_history_writes_prune_v1_';
  static const String _kQueueTicketFlagPrefix = 'arena_queue_pending_v1_';

  ArenaRepositoryImpl([
    FirebaseFirestore? firestore,
    Random? secureRandom,
    SharedPreferences? preferences,
  ]) : _firestore = firestore ?? FirebaseFirestore.instance,
       _secureRandom = secureRandom ?? Random.secure(),
       _preferences = preferences;

  Future<SharedPreferences?> _getLocalPreferences() async {
    if (_preferences != null) return _preferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] SharedPreferences unavailable: $e');
      return null;
    }
  }

  Map<String, dynamic> _encodeRecordForLocalJson(ArenaMatchRecord record) {
    final map = Map<String, dynamic>.from(record.toMap());
    map['id'] = record.id;
    map['timestamp'] = record.timestamp.toUtc().toIso8601String();
    return map;
  }

  Future<List<ArenaMatchRecord>> _loadLocalMatchHistory(String userId) async {
    if (userId.isEmpty) return const [];
    final prefs = await _getLocalPreferences();
    if (prefs == null) return const [];
    try {
      final raw = prefs.getString('$_kLocalHistoryKeyPrefix$userId');
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final records = <ArenaMatchRecord>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          records.add(ArenaMatchRecord.fromMap(item));
        } else if (item is Map) {
          records.add(
            ArenaMatchRecord.fromMap(
              item.map((k, v) => MapEntry(k.toString(), v)),
            ),
          );
        }
      }
      records.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return records.take(_kMaxMatchHistoryCount).toList();
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] _loadLocalMatchHistory error: $e');
      return const [];
    }
  }

  Future<void> _saveLocalMatchHistory({
    required String userId,
    required List<ArenaMatchRecord> records,
  }) async {
    if (userId.isEmpty) return;
    final prefs = await _getLocalPreferences();
    if (prefs == null) return;
    try {
      final trimmed = records.take(_kMaxMatchHistoryCount).toList();
      final payload = jsonEncode(
        trimmed.map(_encodeRecordForLocalJson).toList(),
      );
      await prefs.setString('$_kLocalHistoryKeyPrefix$userId', payload);
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] _saveLocalMatchHistory error: $e');
    }
  }

  Future<void> _upsertLocalMatchRecord({
    required String userId,
    required ArenaMatchRecord record,
  }) async {
    final existing = await _loadLocalMatchHistory(userId);
    final merged = <ArenaMatchRecord>[
      record,
      ...existing.where((r) => r.id != record.id),
    ];
    merged.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    await _saveLocalMatchHistory(userId: userId, records: merged);
  }

  String _generateRoomCode([String prefix = 'VOWL-DUEL']) {
    final code = _secureRandom.nextInt(900000) + 100000;
    return '$prefix-$code';
  }

  int _virtualWinsForAiTier(ArenaAiDifficultyTier tier) {
    switch (tier) {
      case ArenaAiDifficultyTier.easy:
        return 2;
      case ArenaAiDifficultyTier.medium:
        return 8;
      case ArenaAiDifficultyTier.hard:
        return 20;
    }
  }

  Future<void> _setPendingQueueFlag(String userId, bool hasPending) async {
    if (userId.isEmpty) return;
    if (hasPending) {
      _usersWithPendingQueueTicket.add(userId);
    } else {
      _usersWithPendingQueueTicket.remove(userId);
    }
    final prefs = await _getLocalPreferences();
    if (prefs == null) return;
    try {
      await prefs.setBool('$_kQueueTicketFlagPrefix$userId', hasPending);
    } catch (_) {}
  }

  Future<bool> _hasPendingQueueTicket(String userId) async {
    if (_usersWithPendingQueueTicket.contains(userId)) return true;
    final prefs = await _getLocalPreferences();
    if (prefs == null) return false;
    try {
      return prefs.getBool('$_kQueueTicketFlagPrefix$userId') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _cleanupStaleQueueIfNeeded(String userId) async {
    final activeSearch = _activeSearches.remove(userId);
    if (activeSearch != null) {
      activeSearch.isCanceled = true;
      try {
        await activeSearch.subscription?.cancel();
      } catch (_) {}
      if (!activeSearch.completer.isCompleted) {
        activeSearch.completer.complete(null);
      }
    }
    final shouldDeleteRemote =
        activeSearch != null || await _hasPendingQueueTicket(userId);
    if (!shouldDeleteRemote) return;
    try {
      await _firestore
          .collection('arena_queue')
          .doc(userId)
          .delete()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    await _setPendingQueueFlag(userId, false);
  }

  @override
  Future<void> cancelMatchmaking({required String userId}) async {
    final search = _activeSearches.remove(userId);
    if (search != null) {
      search.isCanceled = true;
      try {
        await search.subscription?.cancel();
      } catch (_) {}
      if (!search.completer.isCompleted) {
        search.completer.complete(null);
      }
    }
    try {
      await _firestore
          .collection('arena_queue')
          .doc(userId)
          .delete()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    await _setPendingQueueFlag(userId, false);
  }

  @override
  Future<ArenaDuelSession> quickMatch({required UserEntity currentUser}) async {
    // 0. Ensure any stale or orphaned queue state for this user is purged (0 writes if clean)
    await _cleanupStaleQueueIfNeeded(currentUser.id);

    // 1. Deduct entry stake (30 coins)
    await _deductEntryStake(currentUser.id);

    try {
      final seed = DateTime.now().millisecondsSinceEpoch;
      final challenges = await ArenaCurriculumEngine.generateHybridPentathlon(
        seed: seed,
      );

      try {
        final queueRef = _firestore.collection('arena_queue');

        // A. Check if a human challenger is already waiting in queue
        final activeQueue = await queueRef
            .where('userId', isNotEqualTo: currentUser.id)
            .limit(1)
            .get()
            .timeout(const Duration(seconds: 2));

        if (activeQueue.docs.isNotEmpty) {
          final oppDoc = activeQueue.docs.first;
          final oppData = oppDoc.data();
          final createdAt = (oppData['createdAt'] as Timestamp?)?.toDate();
          final isStale =
              createdAt != null &&
              DateTime.now().difference(createdAt).inSeconds > 15;

          if (isStale) {
            await queueRef.doc(oppDoc.id).delete();
          } else {
            final oppId = oppData['userId'] as String;
            final oppName = oppData['displayName'] as String? ?? 'Challenger';
            final oppPhoto = oppData['photoUrl'] as String?;
            final oppWins = (oppData['duelWins'] as num?)?.toInt() ?? 0;
            final roomCode =
                oppData['roomCode'] as String? ?? _generateRoomCode();

            bool claimed = false;
            try {
              await _firestore.runTransaction((tx) async {
                final freshSnap = await tx.get(queueRef.doc(oppDoc.id));
                if (freshSnap.exists) {
                  tx.delete(queueRef.doc(oppDoc.id));
                  claimed = true;
                }
              }).timeout(const Duration(seconds: 3));
            } catch (_) {
              claimed = false;
            }

            if (claimed) {
              final session = ArenaDuelSession(
                roomCode: roomCode,
                hostId: oppId,
                hostName: oppName,
                hostPhotoUrl: oppPhoto,
                guestId: currentUser.id,
                guestName: currentUser.safeDisplayName,
                guestPhotoUrl: currentUser.photoUrl,
                hostDuelWins: oppWins,
                guestDuelWins: currentUser.duelWins,
                stake: _kStakeCoins,
                pot: _kStakeCoins * 2,
                status: 'in_progress',
                challenges: challenges,
                createdAt: DateTime.now(),
              );

              await _firestore
                  .collection('arena_rooms')
                  .doc(roomCode)
                  .set({
                    'roomCode': roomCode,
                    'hostId': oppId,
                    'hostName': oppName,
                    'hostPhotoUrl': oppPhoto,
                    'hostDuelWins': oppWins,
                    'guestId': currentUser.id,
                    'guestName': currentUser.safeDisplayName,
                    'guestPhotoUrl': currentUser.photoUrl,
                    'guestDuelWins': currentUser.duelWins,
                    'stake': _kStakeCoins,
                    'pot': _kStakeCoins * 2,
                    'status': 'in_progress',
                    'hostScore': 0,
                    'guestScore': 0,
                    'hostCorrectCount': 0,
                    'guestCorrectCount': 0,
                    'hostTotalTimeMs': 0,
                    'guestTotalTimeMs': 0,
                    'challenges': challenges.map((c) => c.toMap()).toList(),
                    'createdAt': FieldValue.serverTimestamp(),
                  })
                  .timeout(_kNetworkTimeout);

              return session;
            }
          }
        }

        // B. No human waiting: register ticket and listen for real opponent
        final myRoomCode = _generateRoomCode();
        final myTicketRef = queueRef.doc(currentUser.id);
        final completer = Completer<ArenaDuelSession?>();

        final search = _ActiveQueueSearch(
          userId: currentUser.id,
          roomCode: myRoomCode,
          completer: completer,
        );
        _activeSearches[currentUser.id] = search;

        await myTicketRef.set({
          'userId': currentUser.id,
          'displayName': currentUser.safeDisplayName,
          'photoUrl': currentUser.photoUrl,
          'duelWins': currentUser.duelWins,
          'roomCode': myRoomCode,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await _setPendingQueueFlag(currentUser.id, true);

        if (search.isCanceled) {
          await myTicketRef.delete().catchError((_) {});
          await _setPendingQueueFlag(currentUser.id, false);
          _activeSearches.remove(currentUser.id);
          throw const MatchmakingCanceledException();
        }

        final sub = _firestore
            .collection('arena_rooms')
            .doc(myRoomCode)
            .snapshots()
            .listen((snap) {
              if (search.isCanceled) return;
              if (snap.exists && snap.data()?['guestId'] != null) {
                if (!completer.isCompleted) {
                  completer.complete(_mapSession(myRoomCode, snap.data()!));
                }
              }
            });
        search.subscription = sub;

        ArenaDuelSession? liveMatched;
        try {
          liveMatched = await completer.future.timeout(
            const Duration(seconds: 8),
          );
        } catch (_) {
          // 8-second timeout or cancelled early
        } finally {
          await sub.cancel();
          _activeSearches.remove(currentUser.id);
          try {
            await myTicketRef.delete();
          } catch (_) {}
          await _setPendingQueueFlag(currentUser.id, false);
        }

        if (search.isCanceled) {
          throw const MatchmakingCanceledException();
        }

        if (liveMatched != null) {
          return liveMatched;
        }
      } catch (e) {
        if (e is MatchmakingCanceledException) rethrow;
        // Fall through to calibrated Computer/AI opponent
      }

      final active = _activeSearches[currentUser.id];
      if (active != null && active.isCanceled) {
        throw const MatchmakingCanceledException();
      }

      // 3. Fallback: calibrated Computer/AI opponent via 3-Pillar SBMM
      final aiOpponent = ArenaAiOpponent.forPlayer(
        currentUser,
        consecutiveWins: _sessionConsecutiveWins,
      );
      final roomCode = _generateRoomCode('VOWL-AI');

      return ArenaDuelSession(
        roomCode: roomCode,
        hostId: currentUser.id,
        hostName: currentUser.safeDisplayName,
        hostPhotoUrl: currentUser.photoUrl,
        guestId: aiOpponent.id,
        guestName: aiOpponent.displayName,
        guestPhotoUrl: null,
        hostDuelWins: currentUser.duelWins,
        guestDuelWins: _virtualWinsForAiTier(aiOpponent.tier),
        stake: _kStakeCoins,
        pot: _kStakeCoins * 2,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: aiOpponent.accuracy,
        challenges: challenges,
        createdAt: DateTime.now(),
      );
    } on MatchmakingCanceledException {
      rethrow;
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Future<ArenaDuelSession> challengeRivalDirectly({
    required UserEntity currentUser,
    required UserEntity rival,
    required int rivalRank,
  }) async {
    await _deductEntryStake(currentUser.id);

    try {
      final seed = DateTime.now().millisecondsSinceEpoch;
      final challenges = await ArenaCurriculumEngine.generateHybridPentathlon(
        seed: seed,
      );
      final accuracy = (0.95 - (rivalRank * 0.015)).clamp(0.65, 0.95);

      final roomCode = _generateRoomCode('VOWL-RIVAL');
      return ArenaDuelSession(
        roomCode: roomCode,
        hostId: currentUser.id,
        hostName: currentUser.safeDisplayName,
        hostPhotoUrl: currentUser.photoUrl,
        guestId: rival.id,
        guestName: rival.safeDisplayName,
        guestPhotoUrl: rival.photoUrl,
        hostDuelWins: currentUser.duelWins,
        guestDuelWins: rival.duelWins,
        stake: _kStakeCoins,
        pot: _kStakeCoins * 2,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: accuracy,
        challenges: challenges,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Future<ArenaDuelSession> rematchGhostAi({
    required UserEntity currentUser,
    required String previousGuestId,
    required String previousGuestName,
    String? previousGuestPhotoUrl,
    required double previousAccuracy,
    int previousOpponentDuelWins = 0,
  }) async {
    await _deductEntryStake(currentUser.id);

    try {
      final seed = DateTime.now().millisecondsSinceEpoch;
      final challenges = await ArenaCurriculumEngine.generateHybridPentathlon(
        seed: seed,
      );
      final prefix = previousGuestId.startsWith('computer_')
          ? 'VOWL-AI'
          : 'VOWL-RIVAL';
      final roomCode = _generateRoomCode(prefix);

      return ArenaDuelSession(
        roomCode: roomCode,
        hostId: currentUser.id,
        hostName: currentUser.safeDisplayName,
        hostPhotoUrl: currentUser.photoUrl,
        guestId: previousGuestId,
        guestName: previousGuestName,
        guestPhotoUrl: previousGuestPhotoUrl,
        hostDuelWins: currentUser.duelWins,
        guestDuelWins: previousOpponentDuelWins,
        stake: _kStakeCoins,
        pot: _kStakeCoins * 2,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: previousAccuracy,
        challenges: challenges,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Future<ArenaDuelSession> createRoomCode({
    required UserEntity currentUser,
  }) async {
    await _deductEntryStake(currentUser.id);

    try {
      final seed = DateTime.now().millisecondsSinceEpoch;
      final challenges = await ArenaCurriculumEngine.generateHybridPentathlon(
        seed: seed,
      );
      final challengeMaps = challenges.map((c) => c.toMap()).toList();

      String? allocatedRoomCode;
      for (var attempt = 0; attempt < _kMaxRoomCodeAttempts; attempt++) {
        final candidate = _generateRoomCode();
        final docRef = _firestore.collection('arena_rooms').doc(candidate);

        final created = await _firestore
            .runTransaction<bool>((tx) async {
              final existing = await tx.get(docRef);
              if (existing.exists) {
                return false;
              }
              tx.set(docRef, {
                'roomCode': candidate,
                'hostId': currentUser.id,
                'hostName': currentUser.safeDisplayName,
                'hostPhotoUrl': currentUser.photoUrl,
                'hostDuelWins': currentUser.duelWins,
                'stake': _kStakeCoins,
                'pot': _kStakeCoins * 2,
                'status': 'waiting',
                'hostScore': 0,
                'guestScore': 0,
                'hostCorrectCount': 0,
                'guestCorrectCount': 0,
                'hostTotalTimeMs': 0,
                'guestTotalTimeMs': 0,
                'challenges': challengeMaps,
                'createdAt': FieldValue.serverTimestamp(),
              });
              return true;
            })
            .timeout(_kNetworkTimeout);

        if (created) {
          allocatedRoomCode = candidate;
          break;
        }
      }

      if (allocatedRoomCode == null) {
        throw Exception(
          'Could not generate a unique room code. Please try again.',
        );
      }

      return ArenaDuelSession(
        roomCode: allocatedRoomCode,
        hostId: currentUser.id,
        hostName: currentUser.safeDisplayName,
        hostPhotoUrl: currentUser.photoUrl,
        hostDuelWins: currentUser.duelWins,
        stake: _kStakeCoins,
        pot: _kStakeCoins * 2,
        status: 'waiting',
        challenges: challenges,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Future<ArenaDuelSession> joinRoom({
    required String roomCode,
    required UserEntity currentUser,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    final docRef = _firestore.collection('arena_rooms').doc(cleanCode);
    final snapshot = await docRef.get().timeout(_kNetworkTimeout);

    if (!snapshot.exists || snapshot.data() == null) {
      throw Exception('Duel room $cleanCode not found.');
    }

    final data = snapshot.data()!;
    final hostId = data['hostId'] as String;

    if (hostId == currentUser.id) {
      return _mapSession(cleanCode, data);
    }

    if (data['status'] != 'waiting') {
      throw Exception('This duel room is no longer accepting challengers.');
    }

    if (data['guestId'] != null && data['guestId'] != currentUser.id) {
      throw Exception('This duel room is already full.');
    }

    await _deductEntryStake(currentUser.id);

    try {
      Map<String, dynamic>? joinedRoomData;
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists || snap.data() == null) {
          throw Exception('Duel room $cleanCode not found.');
        }
        final roomData = snap.data()!;
        if (roomData['status'] != 'waiting' ||
            (roomData['guestId'] != null &&
                roomData['guestId'] != currentUser.id)) {
          throw Exception('This duel room is already full.');
        }
        final guestUpdates = {
          'guestId': currentUser.id,
          'guestName': currentUser.safeDisplayName,
          'guestPhotoUrl': currentUser.photoUrl,
          'guestDuelWins': currentUser.duelWins,
          'status': 'in_progress',
        };
        tx.update(docRef, guestUpdates);
        joinedRoomData = {...roomData, ...guestUpdates};
      }).timeout(_kNetworkTimeout);

      return _mapSession(cleanCode, joinedRoomData!);
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Stream<ArenaDuelSession> listenToRoom(String roomCode) {
    return _firestore
        .collection('arena_rooms')
        .doc(roomCode.trim().toUpperCase())
        .snapshots()
        .where((snap) => snap.exists && snap.data() != null)
        .map((snap) => _mapSession(snap.id, snap.data()!));
  }

  @override
  Future<void> submitScore({
    required String roomCode,
    required String userId,
    required int score,
    required bool isHost,
    int correctCount = 0,
    int totalTimeMs = 0,
    bool finished = false,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    if (cleanCode.startsWith('VOWL-AI-') ||
        cleanCode.startsWith('VOWL-RIVAL-')) {
      return;
    }

    try {
      final docRef = _firestore.collection('arena_rooms').doc(cleanCode);
      await docRef.update({
        isHost ? 'hostScore' : 'guestScore': score,
        isHost ? 'hostCorrectCount' : 'guestCorrectCount': correctCount,
        isHost ? 'hostTotalTimeMs' : 'guestTotalTimeMs': totalTimeMs,
        if (finished) (isHost ? 'hostFinished' : 'guestFinished'): true,
        'lastHeartbeat': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Silently catch for ghost/offline matches
    }
  }

  @override
  Future<void> updateTypingProgress({
    required String roomCode,
    required String userId,
    required int charactersTyped,
    int roundIndex = 0,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    if (cleanCode.startsWith('VOWL-AI-') ||
        cleanCode.startsWith('VOWL-RIVAL-') ||
        userId.isEmpty) {
      return;
    }
    try {
      await _firestore
          .collection('arena_rooms')
          .doc(cleanCode)
          .collection('liveProgress')
          .doc(userId)
          .set({
            'charactersTyped': charactersTyped,
            'roundIndex': roundIndex,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }

  @override
  Stream<int> listenToRivalTypingProgress({
    required String roomCode,
    required String rivalId,
    int? roundIndex,
  }) {
    final cleanCode = roomCode.trim().toUpperCase();
    if (cleanCode.startsWith('VOWL-AI-') ||
        cleanCode.startsWith('VOWL-RIVAL-') ||
        rivalId.isEmpty) {
      return const Stream.empty();
    }
    return _firestore
        .collection('arena_rooms')
        .doc(cleanCode)
        .collection('liveProgress')
        .doc(rivalId)
        .snapshots()
        .map((snap) {
          if (!snap.exists || snap.data() == null) return 0;
          final data = snap.data()!;
          if (roundIndex != null) {
            final docRound = (data['roundIndex'] as num?)?.toInt();
            if (docRound != roundIndex) return 0;
          }
          return (data['charactersTyped'] as num?)?.toInt() ?? 0;
        });
  }

  DocumentReference<Map<String, dynamic>> _rematchDocRef(String roomCode) {
    return _firestore
        .collection('arena_rooms')
        .doc(roomCode.trim().toUpperCase())
        .collection('rematch')
        .doc('request');
  }

  @override
  Future<void> sendRematchRequest({
    required String roomCode,
    required String requesterId,
    required String requesterName,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    final rematchRef = _rematchDocRef(cleanCode);
    final origRoomRef = _firestore.collection('arena_rooms').doc(cleanCode);

    // Pre-generate hybrid challenges outside transaction cleanly
    final seed = DateTime.now().millisecondsSinceEpoch;
    final challenges = await ArenaCurriculumEngine.generateHybridPentathlon(
      seed: seed,
    );
    final challengeMaps = challenges.map((c) => c.toMap()).toList();
    final candidateNewRoomCode = _generateRoomCode();

    await _firestore.runTransaction((tx) async {
      final existing = await tx.get(rematchRef);
      if (existing.exists && existing.data() != null) {
        final data = existing.data()!;
        final status = data['status'] as String?;
        final existingRequesterId = data['requesterId'] as String?;

        // Mutual simultaneous tap race condition → auto-accept!
        if (status == 'pending' &&
            existingRequesterId != null &&
            existingRequesterId != requesterId) {
          final origSnap = await tx.get(origRoomRef);
          if (origSnap.exists && origSnap.data() != null) {
            final orig = origSnap.data()!;
            final newRoomRef =
                _firestore.collection('arena_rooms').doc(candidateNewRoomCode);
            tx.set(newRoomRef, {
              'roomCode': candidateNewRoomCode,
              'rematchFromRoomCode': cleanCode,
              'hostId': orig['hostId'],
              'hostName': orig['hostName'],
              'hostPhotoUrl': orig['hostPhotoUrl'],
              'hostDuelWins': orig['hostDuelWins'] ?? 0,
              'guestId': orig['guestId'],
              'guestName': orig['guestName'],
              'guestPhotoUrl': orig['guestPhotoUrl'],
              'guestDuelWins': orig['guestDuelWins'] ?? 0,
              'stake': _kStakeCoins,
              'pot': _kStakeCoins * 2,
              'status': 'in_progress',
              'hostScore': 0,
              'guestScore': 0,
              'hostCorrectCount': 0,
              'guestCorrectCount': 0,
              'hostTotalTimeMs': 0,
              'guestTotalTimeMs': 0,
              'hostFinished': false,
              'guestFinished': false,
              'challenges': challengeMaps,
              'createdAt': FieldValue.serverTimestamp(),
            });
            tx.update(rematchRef, {
              'status': 'accepted',
              'newRoomCode': candidateNewRoomCode,
              'acceptedBy': requesterId,
            });
            return;
          }
        }
      }

      tx.set(rematchRef, {
        'requesterId': requesterId,
        'requesterName': requesterName,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }).timeout(_kNetworkTimeout);
  }

  @override
  Stream<Map<String, dynamic>> listenToRematchRequest({
    required String roomCode,
  }) {
    final cleanCode = roomCode.trim().toUpperCase();
    if (cleanCode.startsWith('VOWL-AI-') ||
        cleanCode.startsWith('VOWL-RIVAL-')) {
      return const Stream.empty();
    }
    return _rematchDocRef(cleanCode)
        .snapshots()
        .where((snap) => snap.exists && snap.data() != null)
        .map((snap) => snap.data()!);
  }

  @override
  Future<ArenaDuelSession> acceptRematch({
    required String originalRoomCode,
    required UserEntity currentUser,
  }) async {
    final cleanOrigCode = originalRoomCode.trim().toUpperCase();
    final origSnap = await _firestore
        .collection('arena_rooms')
        .doc(cleanOrigCode)
        .get()
        .timeout(_kNetworkTimeout);
    if (!origSnap.exists || origSnap.data() == null) {
      throw Exception('Original duel room not found.');
    }

    await _deductEntryStake(currentUser.id);

    try {
      final orig = origSnap.data()!;
      final seed = DateTime.now().millisecondsSinceEpoch;
      final challenges = await ArenaCurriculumEngine.generateHybridPentathlon(
        seed: seed,
      );
      final challengeMaps = challenges.map((c) => c.toMap()).toList();
      final newRoomCode = _generateRoomCode();

      final newRoomRef = _firestore.collection('arena_rooms').doc(newRoomCode);
      final rematchRef = _rematchDocRef(cleanOrigCode);

      String? existingAcceptedCode;
      late Map<String, dynamic> createdRoomData;
      await _firestore.runTransaction((tx) async {
        final rematchSnap = await tx.get(rematchRef);
        final existingNewCode =
            rematchSnap.data()?['newRoomCode'] as String?;
        if (rematchSnap.exists &&
            rematchSnap.data()?['status'] == 'accepted' &&
            existingNewCode != null &&
            existingNewCode.isNotEmpty) {
          // Room already auto-created via simultaneous accept
          existingAcceptedCode = existingNewCode;
          return;
        }

        createdRoomData = {
          'roomCode': newRoomCode,
          'rematchFromRoomCode': cleanOrigCode,
          'hostId': orig['hostId'],
          'hostName': orig['hostName'],
          'hostPhotoUrl': orig['hostPhotoUrl'],
          'hostDuelWins': orig['hostDuelWins'] ?? 0,
          'guestId': orig['guestId'],
          'guestName': orig['guestName'],
          'guestPhotoUrl': orig['guestPhotoUrl'],
          'guestDuelWins': orig['guestDuelWins'] ?? 0,
          'stake': _kStakeCoins,
          'pot': _kStakeCoins * 2,
          'status': 'in_progress',
          'hostScore': 0,
          'guestScore': 0,
          'hostCorrectCount': 0,
          'guestCorrectCount': 0,
          'hostTotalTimeMs': 0,
          'guestTotalTimeMs': 0,
          'hostFinished': false,
          'guestFinished': false,
          'challenges': challengeMaps,
          'createdAt': FieldValue.serverTimestamp(),
        };
        tx.set(newRoomRef, createdRoomData);

        tx.set(rematchRef, {
          'status': 'accepted',
          'newRoomCode': newRoomCode,
          'acceptedBy': currentUser.id,
        }, SetOptions(merge: true));
      }).timeout(_kNetworkTimeout);

      if (existingAcceptedCode != null) {
        final createdRoomSnap = await _firestore
            .collection('arena_rooms')
            .doc(existingAcceptedCode!)
            .get()
            .timeout(_kNetworkTimeout);
        return _mapSession(existingAcceptedCode!, createdRoomSnap.data()!);
      }

      return _mapSession(
        newRoomCode,
        {...createdRoomData, 'createdAt': Timestamp.now()},
      );
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Future<ArenaDuelSession> enterAcceptedRematch({
    required String newRoomCode,
    required UserEntity currentUser,
  }) async {
    final cleanCode = newRoomCode.trim().toUpperCase();
    await _deductEntryStake(currentUser.id);
    try {
      final snap = await _firestore
          .collection('arena_rooms')
          .doc(cleanCode)
          .get()
          .timeout(_kNetworkTimeout);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Rematch room $cleanCode not found.');
      }
      return _mapSession(cleanCode, snap.data()!);
    } catch (e) {
      await _refundEntryStake(currentUser.id);
      rethrow;
    }
  }

  @override
  Future<void> declineRematch({required String roomCode}) async {
    try {
      await _rematchDocRef(roomCode).set({
        'status': 'declined',
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<int?> _getKnownRemoteCount(String userId) async {
    if (_knownRemoteHistoryCount.containsKey(userId)) {
      return _knownRemoteHistoryCount[userId];
    }
    final prefs = await _getLocalPreferences();
    if (prefs == null) return null;
    try {
      final stored = prefs.getInt('$_kKnownCountKeyPrefix$userId');
      if (stored != null) {
        _knownRemoteHistoryCount[userId] = stored;
      }
      return stored;
    } catch (_) {
      return null;
    }
  }

  Future<void> _setKnownRemoteCount(String userId, int count) async {
    _knownRemoteHistoryCount[userId] = count;
    final prefs = await _getLocalPreferences();
    if (prefs == null) return;
    try {
      await prefs.setInt('$_kKnownCountKeyPrefix$userId', count);
    } catch (_) {}
  }

  Future<int> _getWritesSincePrune(String userId) async {
    if (_writesSincePrune.containsKey(userId)) {
      return _writesSincePrune[userId]!;
    }
    final prefs = await _getLocalPreferences();
    if (prefs == null) return 0;
    try {
      final stored = prefs.getInt('$_kWritesSincePruneKeyPrefix$userId') ?? 0;
      _writesSincePrune[userId] = stored;
      return stored;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _setWritesSincePrune(String userId, int writes) async {
    _writesSincePrune[userId] = writes;
    final prefs = await _getLocalPreferences();
    if (prefs == null) return;
    try {
      await prefs.setInt('$_kWritesSincePruneKeyPrefix$userId', writes);
    } catch (_) {}
  }

  void _updateMemoryCacheOnWrite(String userId, ArenaMatchRecord record) {
    final existing = _historyCache[userId];
    if (existing == null || !existing.hasRemoteSync) return;
    final updated = <ArenaMatchRecord>[
      record,
      ...existing.records.where((r) => r.id != record.id),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _historyCache[userId] = _CachedMatchHistory(
      records: updated.take(_kMaxMatchHistoryCount).toList(),
      coveredLimit: existing.coveredLimit,
      fetchedAt: existing.fetchedAt,
      hasRemoteSync: true,
    );
  }

  @override
  Future<void> writeMatchHistory({
    required String userId,
    required ArenaMatchRecord record,
  }) async {
    if (userId.isEmpty) return;
    await _upsertLocalMatchRecord(userId: userId, record: record);
    _updateMemoryCacheOnWrite(userId, record);
    try {
      final historyColl = _firestore
          .collection('users')
          .doc(userId)
          .collection('arena_match_history');
      final newDocRef = historyColl.doc(record.id);

      final knownCount = await _getKnownRemoteCount(userId);
      final writesSincePrune = await _getWritesSincePrune(userId);

      // Amortize 50-doc overflow pruning to avoid reading the entire history on
      // every duel: skip reads entirely while known count < 50, and once >= 50
      // prune only every _kPruneIntervalWrites (10 matches) with a bounded limit.
      final bool shouldCheckPrune =
          knownCount == null ||
          (knownCount >= _kMaxMatchHistoryCount &&
              writesSincePrune >= _kPruneIntervalWrites);

      if (!shouldCheckPrune) {
        await newDocRef.set(record.toMap()).timeout(_kNetworkTimeout);
        if (knownCount < _kMaxMatchHistoryCount) {
          await _setKnownRemoteCount(userId, knownCount + 1);
          await _setWritesSincePrune(userId, 0);
        } else {
          await _setWritesSincePrune(userId, writesSincePrune + 1);
        }
        return;
      }

      List<QueryDocumentSnapshot<Map<String, dynamic>>> existingDocs = const [];
      bool listSucceeded = false;
      try {
        final existingSnap = await historyColl
            .orderBy('timestamp', descending: true)
            .limit(_kPruneQueryLimit)
            .get()
            .timeout(_kNetworkTimeout);
        existingDocs = existingSnap.docs;
        listSucceeded = true;
      } catch (e) {
        debugPrint('[ArenaRepositoryImpl] writeMatchHistory list error: $e');
      }

      final batch = _firestore.batch();
      batch.set(newDocRef, record.toMap());

      if (existingDocs.length >= _kMaxMatchHistoryCount) {
        final overflowDocs = existingDocs.skip(_kMaxMatchHistoryCount - 1);
        for (final doc in overflowDocs) {
          if (doc.id != record.id) {
            batch.delete(doc.reference);
          }
        }
      }

      await batch.commit().timeout(_kNetworkTimeout);

      if (listSucceeded) {
        final alreadyExisted = existingDocs.any((d) => d.id == record.id);
        final nextCount = existingDocs.length >= _kMaxMatchHistoryCount
            ? _kMaxMatchHistoryCount
            : (alreadyExisted ? existingDocs.length : existingDocs.length + 1);
        await _setKnownRemoteCount(userId, nextCount);
        await _setWritesSincePrune(userId, 0);
      }
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] writeMatchHistory error: $e');
    }
  }

  @override
  Future<List<ArenaMatchRecord>> getMatchHistory({
    required String userId,
    int limit = 50,
  }) async {
    if (userId.isEmpty) return const [];
    final safeLimit = limit.clamp(1, _kMaxMatchHistoryCount);
    final cached = _historyCache[userId];
    if (cached != null &&
        cached.hasRemoteSync &&
        DateTime.now().difference(cached.fetchedAt) < _kHistoryCacheTtl &&
        cached.coveredLimit >= safeLimit) {
      return cached.records.take(safeLimit).toList();
    }

    final localRecords = await _loadLocalMatchHistory(userId);
    try {
      final snap = await _firestore
          .collection('users')
          .doc(userId)
          .collection('arena_match_history')
          .orderBy('timestamp', descending: true)
          .limit(safeLimit)
          .get()
          .timeout(_kNetworkTimeout);
      final remoteRecords = snap.docs
          .map((d) => ArenaMatchRecord.fromMap(d.data(), docId: d.id))
          .toList();

      if (remoteRecords.length < safeLimit) {
        await _setKnownRemoteCount(userId, remoteRecords.length);
      } else if (safeLimit >= _kMaxMatchHistoryCount &&
          (await _getKnownRemoteCount(userId)) == null) {
        await _setKnownRemoteCount(userId, _kMaxMatchHistoryCount);
      }

      if (remoteRecords.isEmpty) {
        final result = localRecords.take(safeLimit).toList();
        _historyCache[userId] = _CachedMatchHistory(
          records: result,
          coveredLimit: safeLimit,
          fetchedAt: DateTime.now(),
          hasRemoteSync: true,
        );
        return result;
      }
      if (localRecords.isEmpty) {
        final boundedRemote = remoteRecords.take(safeLimit).toList();
        await _saveLocalMatchHistory(userId: userId, records: boundedRemote);
        _historyCache[userId] = _CachedMatchHistory(
          records: boundedRemote,
          coveredLimit: safeLimit,
          fetchedAt: DateTime.now(),
          hasRemoteSync: true,
        );
        return boundedRemote;
      }

      final remoteIds = remoteRecords.map((r) => r.id).toSet();
      final cutoff = remoteRecords.length >= safeLimit
          ? remoteRecords.last.timestamp
          : null;
      final unsyncedLocals = localRecords
          .where(
            (r) =>
                !remoteIds.contains(r.id) &&
                (cutoff == null || !r.timestamp.isBefore(cutoff)),
          )
          .toList();

      if (unsyncedLocals.isEmpty) {
        await _saveLocalMatchHistory(userId: userId, records: remoteRecords);
        _historyCache[userId] = _CachedMatchHistory(
          records: remoteRecords,
          coveredLimit: safeLimit,
          fetchedAt: DateTime.now(),
          hasRemoteSync: true,
        );
        return remoteRecords;
      }

      final merged = <ArenaMatchRecord>[...remoteRecords, ...unsyncedLocals]
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      final capped = merged.take(safeLimit).toList();
      await _saveLocalMatchHistory(userId: userId, records: capped);
      _historyCache[userId] = _CachedMatchHistory(
        records: capped,
        coveredLimit: safeLimit,
        fetchedAt: DateTime.now(),
        hasRemoteSync: true,
      );
      return capped;
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] getMatchHistory error: $e');
      return localRecords.take(safeLimit).toList();
    }
  }

  @override
  Future<void> completeMatch({
    required String roomCode,
    required UserEntity currentUser,
    required bool isWinner,
    required bool isDraw,
    bool isPerfect = false,
  }) async {
    if (isWinner) {
      _sessionConsecutiveWins++;
    } else if (!isDraw) {
      _sessionConsecutiveWins = 0;
    }

    final int payout;
    final String titleKey;
    if (isDraw) {
      payout = _kStakeCoins;
      titleKey = 'coin_history.arena_duel_refund';
    } else if (isWinner) {
      payout = isPerfect ? (_kWinnerPayout + 10) : _kWinnerPayout;
      titleKey = isPerfect
          ? 'coin_history.arena_duel_perfect'
          : 'coin_history.arena_duel_win';
    } else {
      payout = _kLoserPayout;
      titleKey = 'coin_history.arena_duel_consolation';
    }

    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(currentUser.id)
          .get()
          .timeout(_kNetworkTimeout);
      final rawHistory = CoinLedgerHelper.parseMapList(
        userDoc.data()?['coinHistory'],
      );
      final updatedHistory = CoinLedgerHelper.recordEntry(
        rawHistory,
        titleKey: titleKey,
        amount: payout,
        isEarned: true,
      );

      final rawActivities =
          (userDoc.data()?['recentActivities'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      if (isWinner) {
        rawActivities.insert(0, <String, dynamic>{
          'titleKey': 'activity.quest_completed',
          'gameType': 'arenaDuel',
          'xpEarned': 5,
          'coinsEarned': payout,
          'timestamp': Timestamp.now(),
          'type': 'quest',
        });
      }
      final updatedActivities =
          rawActivities.length > UserGameConstants.kActivityHistoryLimit
          ? rawActivities.sublist(0, UserGameConstants.kActivityHistoryLimit)
          : rawActivities;

      Map<String, int>? updatedDailyXpHistory;
      ({int weeklyExp, String weekKey})? weeklySnapshot;
      if (isWinner) {
        final rawDailyXp = Map<String, int>.from(
          (userDoc.data()?['dailyXpHistory'] as Map?)?.cast<String, int>() ??
              {},
        );
        final now = DateTime.now();
        final todayKey =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        rawDailyXp[todayKey] = (rawDailyXp[todayKey] ?? 0) + 5;
        if (rawDailyXp.length > UserGameConstants.kDailyXpHistoryLimit) {
          final sortedKeys = rawDailyXp.keys.toList()..sort();
          final toRemove =
              sortedKeys.length - UserGameConstants.kDailyXpHistoryLimit;
          for (var i = 0; i < toRemove; i++) {
            rawDailyXp.remove(sortedKeys[i]);
          }
        }
        updatedDailyXpHistory = rawDailyXp;
        weeklySnapshot = UserGameConstants.computeCurrentWeeklyExpSnapshot(
          rawDailyXp,
        );
      }

      final now = DateTime.now();
      final lastDuel =
          (userDoc.data()?['lastDuelDate'] as Timestamp?)?.toDate();
      final isSameCalendarDay = lastDuel != null &&
          lastDuel.year == now.year &&
          lastDuel.month == now.month &&
          lastDuel.day == now.day;
      final int newDailyDuels = isSameCalendarDay
          ? (((userDoc.data()?['dailyDuelsPlayedToday'] as num?)?.toInt() ??
                    0) +
                1)
          : 1;

      final userRef = _firestore.collection('users').doc(currentUser.id);
      await userRef.update({
        'coins': FieldValue.increment(payout),
        if (isWinner) 'totalExp': FieldValue.increment(5),
        if (isWinner) 'duelWins': FieldValue.increment(1),
        if (!isWinner && !isDraw) 'duelLosses': FieldValue.increment(1),
        'dailyDuelsPlayedToday': newDailyDuels,
        'coinHistory': updatedHistory,
        'recentActivities': updatedActivities,
        ...updatedDailyXpHistory != null
            ? {
                'dailyXpHistory': updatedDailyXpHistory,
                'weeklyExp': weeklySnapshot!.weeklyExp,
                'weeklyExpWeekKey': weeklySnapshot.weekKey,
              }
            : <String, dynamic>{},
        'lastDuelDate': FieldValue.serverTimestamp(),
        'lastRewardTimestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] completeMatch user update error: $e');
    }

    final cleanCode = roomCode.trim().toUpperCase();
    if (!cleanCode.startsWith('VOWL-AI-') &&
        !cleanCode.startsWith('VOWL-RIVAL-')) {
      try {
        final docRef = _firestore.collection('arena_rooms').doc(cleanCode);
        await docRef.update({
          'status': 'completed',
          if (isWinner) 'winnerId': currentUser.id,
        });
        await docRef
            .collection('liveProgress')
            .doc(currentUser.id)
            .delete()
            .catchError((_) {});
      } catch (_) {}
    }
  }

  @override
  Future<void> forfeitMatch({
    required String roomCode,
    required String userId,
  }) async {
    _sessionConsecutiveWins = 0;
    final cleanCode = roomCode.trim().toUpperCase();
    if (cleanCode.startsWith('VOWL-AI-') ||
        cleanCode.startsWith('VOWL-RIVAL-')) {
      return;
    }

    try {
      final docRef = _firestore.collection('arena_rooms').doc(cleanCode);
      final snap = await docRef.get().timeout(_kNetworkTimeout);
      if (snap.exists) {
        final data = snap.data();
        final status = data?['status'] as String?;
        final guestId = data?['guestId'] as String?;
        final hostId = data?['hostId'] as String?;

        if (status == 'waiting' && (guestId == null || guestId.isEmpty)) {
          await docRef.delete().timeout(_kNetworkTimeout);
          if (hostId == userId) {
            await _refundEntryStake(userId);
          }
          return;
        }

        await docRef.update({'status': 'abandoned'}).timeout(_kNetworkTimeout);
        await docRef
            .collection('liveProgress')
            .doc(userId)
            .delete()
            .catchError((_) {});
      }
    } catch (_) {}
  }

  Future<void> _deductEntryStake(String userId) async {
    try {
      await _firestore
          .runTransaction((transaction) async {
            final userDocRef = _firestore.collection('users').doc(userId);
            final userDoc = await transaction.get(userDocRef);
            final currentCoins =
                (userDoc.data()?['coins'] as num?)?.toInt() ?? 0;
            if (currentCoins < _kStakeCoins) {
              throw Exception('Insufficient coins for duel stake.');
            }
            final rawHistory = CoinLedgerHelper.parseMapList(
              userDoc.data()?['coinHistory'],
            );
            final updatedHistory = CoinLedgerHelper.recordEntry(
              rawHistory,
              titleKey: 'coin_history.arena_duel_stake',
              amount: -_kStakeCoins,
              isEarned: false,
            );
            transaction.update(userDocRef, {
              'coins': FieldValue.increment(-_kStakeCoins),
              'coinHistory': updatedHistory,
            });
          })
          .timeout(_kNetworkTimeout);
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] Deduct stake error: $e');
      rethrow;
    }
  }

  @override
  Future<void> refundStake({required String userId}) async {
    await _refundEntryStake(userId);
  }

  Future<void> _refundEntryStake(String userId) async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(_kNetworkTimeout);
      final rawHistory = CoinLedgerHelper.parseMapList(
        userDoc.data()?['coinHistory'],
      );
      final updatedHistory = CoinLedgerHelper.recordEntry(
        rawHistory,
        titleKey: 'coin_history.arena_duel_refund',
        amount: _kStakeCoins,
        isEarned: true,
      );
      await _firestore
          .collection('users')
          .doc(userId)
          .update({
            'coins': FieldValue.increment(_kStakeCoins),
            'coinHistory': updatedHistory,
            'lastRewardTimestamp': FieldValue.serverTimestamp(),
          })
          .timeout(_kNetworkTimeout);
    } catch (e) {
      debugPrint('[ArenaRepositoryImpl] Refund stake error: $e');
    }
  }

  ArenaDuelSession _mapSession(String roomCode, Map<String, dynamic> data) {
    // Support new 'challenges' key first, fallback to legacy 'questions' key.
    final rawChallenges =
        (data['challenges'] as List<dynamic>?) ??
        (data['questions'] as List<dynamic>?) ??
        [];
    final challenges = rawChallenges
        .map(
          (c) =>
              ArenaChallenge.tryFromMap(Map<String, dynamic>.from(c as Map)),
        )
        .whereType<ArenaChallenge>()
        .toList();

    return ArenaDuelSession(
      roomCode: roomCode,
      hostId: data['hostId'] as String? ?? '',
      hostName: data['hostName'] as String? ?? 'Host',
      hostPhotoUrl: data['hostPhotoUrl'] as String?,
      guestId: data['guestId'] as String?,
      guestName: data['guestName'] as String?,
      guestPhotoUrl: data['guestPhotoUrl'] as String?,
      hostDuelWins: (data['hostDuelWins'] as num?)?.toInt() ?? 0,
      guestDuelWins: (data['guestDuelWins'] as num?)?.toInt() ?? 0,
      stake: (data['stake'] as num?)?.toInt() ?? _kStakeCoins,
      pot: (data['pot'] as num?)?.toInt() ?? (_kStakeCoins * 2),
      status: data['status'] as String? ?? 'in_progress',
      hostScore: (data['hostScore'] as num?)?.toInt() ?? 0,
      guestScore: (data['guestScore'] as num?)?.toInt() ?? 0,
      hostCorrectCount: (data['hostCorrectCount'] as num?)?.toInt() ?? 0,
      guestCorrectCount: (data['guestCorrectCount'] as num?)?.toInt() ?? 0,
      hostTotalTimeMs: (data['hostTotalTimeMs'] as num?)?.toInt() ?? 0,
      guestTotalTimeMs: (data['guestTotalTimeMs'] as num?)?.toInt() ?? 0,
      hostFinished: data['hostFinished'] as bool? ?? false,
      guestFinished: data['guestFinished'] as bool? ?? false,
      winnerId: data['winnerId'] as String?,
      challenges: challenges,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastHeartbeat: (data['lastHeartbeat'] as Timestamp?)?.toDate(),
    );
  }
}
