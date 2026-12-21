import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Filter options for the Quest Coins transaction ledger.
enum CoinLedgerFilter { all, earned, spent }

/// Immutable hint pack option descriptor matching canonical treasury tiers.
@immutable
class CoinHintPackOption {
  final int hints;
  final int cost;
  final bool isBest;

  const CoinHintPackOption({
    required this.hints,
    required this.cost,
    this.isBest = false,
  });
}

/// Pure telemetry & localization helper for the `/coins-details` Treasury hub.
class CoinLedgerLocalizer {
  const CoinLedgerLocalizer._();

  static const List<CoinHintPackOption> hintPacks = [
    CoinHintPackOption(hints: 1, cost: 200),
    CoinHintPackOption(hints: 5, cost: 750),
    CoinHintPackOption(hints: 10, cost: 1000, isBest: true),
  ];

  static bool isEarnedTxn(Map<String, dynamic> txn) {
    final amount = (txn['amount'] as num?)?.toInt() ?? 0;
    return (txn['isEarned'] == true && amount >= 0) ||
        (txn['isEarned'] == null && amount > 0);
  }

  /// Computes 7-day coin cashflow (`earned`, `spent`, `net`, and `earnedRatio`).
  static ({int earned, int spent, int net, double earnedRatio})
      computeWeeklyCashflow(UserEntity user, {DateTime? now}) {
    final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 7));
    int earned = 0;
    int spent = 0;

    for (final txn in user.coinHistory) {
      final rawAmount = (txn['amount'] as num?)?.toInt() ?? 0;
      if (rawAmount == 0) continue;
      final dt = CoinLedgerHelper.parseTransactionDate(txn);
      if (dt == null || !dt.isAfter(cutoff)) continue;
      if (isEarnedTxn(txn)) {
        earned += rawAmount.abs();
      } else {
        spent += rawAmount.abs();
      }
    }

    final totalFlow = earned + spent;
    final ratio = totalFlow > 0 ? (earned / totalFlow).clamp(0.0, 1.0) : 0.0;
    return (earned: earned, spent: spent, net: earned - spent, earnedRatio: ratio);
  }

  static List<Map<String, dynamic>> filterHistory(
    List<Map<String, dynamic>> history,
    CoinLedgerFilter filter,
  ) {
    final capped = history.take(20);
    switch (filter) {
      case CoinLedgerFilter.all:
        return capped.toList(growable: false);
      case CoinLedgerFilter.earned:
        return capped.where(isEarnedTxn).toList(growable: false);
      case CoinLedgerFilter.spent:
        return capped.where((t) => !isEarnedTxn(t)).toList(growable: false);
    }
  }

  static String relativeTime(
    BuildContext context,
    DateTime date, {
    DateTime? now,
  }) {
    final diff = (now ?? DateTime.now()).difference(date);
    if (diff.inSeconds < 60) {
      return context.tr('time.just_now', fallback: 'Just now');
    }
    if (diff.inMinutes < 60) {
      return context.tr(
        'time.minutes_ago',
        fallback: '${diff.inMinutes}m ago',
        args: ['${diff.inMinutes}'],
      );
    }
    if (diff.inHours < 24) {
      return context.tr(
        'time.hours_ago',
        fallback: '${diff.inHours}h ago',
        args: ['${diff.inHours}'],
      );
    }
    if (diff.inDays == 1) {
      return context.tr('time.yesterday', fallback: 'Yesterday');
    }
    if (diff.inDays < 7) {
      return context.tr(
        'time.days_ago',
        fallback: '${diff.inDays}d ago',
        args: ['${diff.inDays}'],
      );
    }
    return DateFormat('MMM d').format(date);
  }

  static String localizeTransactionKey(
    BuildContext context,
    String rawKey,
    Map<String, dynamic> txn,
  ) {
    final params = txn['params'] as Map<String, dynamic>?;
    final gameType = params?['gameType'] as String? ?? '';
    final milestone = params?['milestone']?.toString() ?? '';
    final trophyName = params?['trophyName'] as String? ?? '';

    switch (rawKey) {
      case 'coin_history.egg_hatch_starter_bonus':
        return context.tr(rawKey, fallback: 'Egg Hatch Starter Gift');
      case 'coin_history.beginner_quest_reward':
      case 'coin_history.beginner_quests_reward':
      case 'coin_history.begginer_quest_reward':
        return context.tr(
          'coin_history.beginner_quest_reward',
          fallback: 'Beginner Discovery Quests Reward',
        );
      case 'coin_history.quest_reward':
        return context.tr(
          rawKey,
          args: [gameType],
          fallback: 'Quest Reward${gameType.isNotEmpty ? ' – $gameType' : ''}',
        );
      case 'coin_history.streak_milestone_reward':
        return context.tr(
          rawKey,
          args: [milestone],
          fallback:
              'Streak Milestone${milestone.isNotEmpty ? ' ($milestone)' : ''}',
        );
      case 'coin_history.level_milestone_reward':
        return context.tr(
          rawKey,
          args: [milestone],
          fallback:
              'Level Milestone${milestone.isNotEmpty ? ' (Lv.$milestone)' : ''}',
        );
      case 'coin_history.trophy_reward':
      case 'coin_history.badge_reward':
        return trophyName.isNotEmpty
            ? context.tr(
                'coin_history.trophy_reward',
                args: [trophyName],
                fallback: 'Trophy Bounty – $trophyName',
              )
            : context.tr(
                'coin_history.trophy_reward_default',
                fallback: 'Trophy Bounty',
              );
      default:
        if (rawKey.startsWith('coin_history.')) {
          final translated = context.tr(rawKey, fallback: '');
          if (translated.isNotEmpty) return translated;
        }
        return _legacyFallbackMap[rawKey] ?? rawKey;
    }
  }

  static const Map<String, String> _legacyFallbackMap = {
    'coin_history.ad_triple_reward': 'Ad Triple Reward',
    'coin_history.earned_coins': 'Earned Coins',
    'coin_history.purchased_hint_pack': 'Purchased Hint Pack',
    'coin_history.repaired_streak': 'Repaired Streak',
    'coin_history.purchased_streak_freeze': 'Streak Freeze',
    'coin_history.purchased_double_xp': 'Double XP Boost',
    'coin_history.purchased_permanent_xp_boost': 'Permanent XP Boost',
    'coin_history.ad_reward': 'Ad Reward',
    'coin_history.daily_gift': 'Daily Gift',
    'coin_history.vip_gift': 'VIP Gift',
    'coin_history.spin_reward': 'Spin Reward',
    'coin_history.daily_chest': 'Daily Chest',
    'coin_history.speaking_bonus': 'Speaking Bonus',
    'coin_history.purchased_mascot': 'Purchased Mascot',
    'coin_history.purchased_accessory': 'Purchased Accessory',
    'coin_history.purchased_golden_key': 'Purchased Golden Key',
    'coin_history.purchased_coin_pack': 'Purchased Coin Pack',
    'coin_history.arena_duel_stake': '1v1 Arena Duel Stake',
    'coin_history.arena_duel_perfect': '1v1 Arena Perfect Victory Bounty',
    'coin_history.arena_duel_win': '1v1 Arena Victory Bounty',
    'coin_history.arena_duel_consolation': '1v1 Arena Consolation Prize',
    'coin_history.arena_duel_refund': '1v1 Arena Draw Refund',
    'coin_history.arena_duel_ad_bonus': '1v1 Arena Video Bonus',
    'coin_history.referral_welcome': 'Referral Welcome Bonus',
    'coin_history.referral_reward': 'Ambassador Referral Reward',
    'coin_history.ambassador_cup_reward': 'Ambassador Cup Prize',
    'coin_history.weekly_league_reward': 'Weekly League Reward',
    'coin_history.mastery_duel_win': 'Mastery vs Computer Win',
    'coin_history.mastery_duel_ad_bonus': 'Mastery vs Computer Ad Bonus',
  };
}
