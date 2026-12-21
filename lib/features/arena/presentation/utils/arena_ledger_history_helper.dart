import 'package:flutter/material.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

enum ArenaLedgerMatchOutcome { win, loss, draw, stake }

@immutable
class ArenaLedgerMatchEntry {
  final ArenaLedgerMatchOutcome outcome;
  final bool isPerfect;
  final int amount;
  final DateTime? timestamp;

  const ArenaLedgerMatchEntry({
    required this.outcome,
    required this.amount,
    this.isPerfect = false,
    this.timestamp,
  });

  static const int defaultEntryStake = 30;

  int get netCoins {
    switch (outcome) {
      case ArenaLedgerMatchOutcome.win:
      case ArenaLedgerMatchOutcome.loss:
        return amount - defaultEntryStake;
      case ArenaLedgerMatchOutcome.draw:
        return amount - defaultEntryStake;
      case ArenaLedgerMatchOutcome.stake:
        return -amount.abs();
    }
  }
}

/// Extracts Arena match outcomes from [UserEntity.coinHistory] and legacy
/// counters so Recent Matches and Match History stay synchronized.
abstract final class ArenaLedgerHistoryHelper {
  static List<ArenaLedgerMatchEntry> extractFromUser(
    UserEntity user, {
    int limit = 50,
  }) {
    final outcomeEntries = <ArenaLedgerMatchEntry>[];
    final stakeEntries = <ArenaLedgerMatchEntry>[];

    for (final raw in user.coinHistory) {
      final titleKey = (raw['titleKey'] as String? ?? '').toLowerCase();
      final amount = (raw['amount'] as num?)?.toInt() ?? 0;
      final dt = CoinLedgerHelper.parseTransactionDate(raw)?.toLocal();

      if (titleKey.contains('arena_duel_perfect') ||
          titleKey.contains('arena_duel_win')) {
        outcomeEntries.add(
          ArenaLedgerMatchEntry(
            outcome: ArenaLedgerMatchOutcome.win,
            isPerfect: titleKey.contains('perfect'),
            amount: amount,
            timestamp: dt,
          ),
        );
      } else if (titleKey.contains('arena_duel_consolation')) {
        outcomeEntries.add(
          ArenaLedgerMatchEntry(
            outcome: ArenaLedgerMatchOutcome.loss,
            amount: amount,
            timestamp: dt,
          ),
        );
      } else if (titleKey.contains('arena_duel_refund') ||
          titleKey.contains('arena_duel_draw')) {
        outcomeEntries.add(
          ArenaLedgerMatchEntry(
            outcome: ArenaLedgerMatchOutcome.draw,
            amount: amount,
            timestamp: dt,
          ),
        );
      } else if (titleKey.contains('arena_duel_stake') ||
          (titleKey.contains('arena_duel') && amount < 0)) {
        stakeEntries.add(
          ArenaLedgerMatchEntry(
            outcome: ArenaLedgerMatchOutcome.stake,
            amount: amount,
            timestamp: dt,
          ),
        );
      }
    }

    if (outcomeEntries.isNotEmpty) {
      return outcomeEntries.take(limit).toList();
    }

    if (user.duelWins > 0 || user.duelLosses > 0) {
      final synthetic = <ArenaLedgerMatchEntry>[];
      final fallbackDate = user.lastDuelDate?.toLocal();
      for (int i = 0; i < user.duelWins && synthetic.length < limit; i++) {
        synthetic.add(
          ArenaLedgerMatchEntry(
            outcome: ArenaLedgerMatchOutcome.win,
            amount: 50,
            timestamp: fallbackDate,
          ),
        );
      }
      for (int i = 0; i < user.duelLosses && synthetic.length < limit; i++) {
        synthetic.add(
          ArenaLedgerMatchEntry(
            outcome: ArenaLedgerMatchOutcome.loss,
            amount: 10,
            timestamp: fallbackDate,
          ),
        );
      }
      return synthetic.take(limit).toList();
    }

    if (stakeEntries.isNotEmpty) {
      return stakeEntries.take(limit).toList();
    }

    return const [];
  }

  /// Removes coin-ledger rows already represented by an [ArenaMatchRecord].
  static List<ArenaLedgerMatchEntry> filterUnrecorded(
    List<ArenaLedgerMatchEntry> ledgerEntries,
    List<ArenaMatchRecord> richRecords,
  ) {
    if (richRecords.isEmpty) return ledgerEntries;
    return ledgerEntries.where((entry) {
      final entryDt = entry.timestamp;
      if (entryDt == null) return true;
      final alreadyRecorded = richRecords.any((record) {
        final matchesOutcome = switch (entry.outcome) {
          ArenaLedgerMatchOutcome.win => record.isWin,
          ArenaLedgerMatchOutcome.loss => !record.isWin && !record.isDraw,
          ArenaLedgerMatchOutcome.draw => record.isDraw,
          ArenaLedgerMatchOutcome.stake => true,
        };
        if (!matchesOutcome) return false;
        return record.timestamp.toLocal().difference(entryDt).abs() <=
            const Duration(minutes: 3);
      });
      return !alreadyRecorded;
    }).toList();
  }

  static String formatRelativeTime(BuildContext context, DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.isNegative || diff.inSeconds < 60) {
      return context.tr('arena.just_now', fallback: 'Just now');
    }
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  static String formatDateTime(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} · $hh:$mm';
  }
}
