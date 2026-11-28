import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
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

/// Shared helper extracting Arena match outcomes from [UserEntity.coinHistory]
/// and legacy win/loss counters so Recent Matches and Match History stay aligned.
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

    // Legacy user accounts that hold duelWins/duelLosses without outcome ledger rows.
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

  /// Removes coin-ledger summary rows already represented by a rich
  /// [ArenaMatchRecord] (matched by outcome and timestamp within ±3 minutes).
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

/// Interactive card representing a coin-ledger match summary entry.
///
/// When [onTap] is provided (e.g. in Recent Matches), tapping navigates to the
/// full Match History view. When [expandable] is true (e.g. in Match History),
/// tapping expands an inline payout and entry-stake breakdown.
class ArenaLedgerMatchCard extends StatefulWidget {
  final ArenaLedgerMatchEntry entry;
  final bool isDark;
  final bool isMidnight;
  final VoidCallback? onTap;
  final bool expandable;
  final bool initiallyExpanded;

  const ArenaLedgerMatchCard({
    super.key,
    required this.entry,
    required this.isDark,
    this.isMidnight = false,
    this.onTap,
    this.expandable = false,
    this.initiallyExpanded = false,
  });

  @override
  State<ArenaLedgerMatchCard> createState() => _ArenaLedgerMatchCardState();
}

class _ArenaLedgerMatchCardState extends State<ArenaLedgerMatchCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final isDark = widget.isDark;
    final isMidnight = widget.isMidnight;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = _expanded
        ? AppColors.indigo500.withValues(alpha: 0.45)
        : (isMidnight
              ? Colors.white.withValues(alpha: 0.10)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : AppColors.slate200));

    final String label;
    final String subtitle;
    final String amountText;
    final Color statusColor;
    final IconData statusIcon;

    switch (entry.outcome) {
      case ArenaLedgerMatchOutcome.win:
        label = entry.isPerfect
            ? 'Perfect Win'
            : context.tr('arena.victory', fallback: 'Victory');
        subtitle = '+${entry.amount} Coins · +5 XP';
        amountText = '+${entry.amount} coins';
        statusColor = AppColors.emerald500;
        statusIcon = entry.isPerfect ? LucideIcons.crown : LucideIcons.trophy;
      case ArenaLedgerMatchOutcome.loss:
        label = context.tr('arena.defeat', fallback: 'Defeat');
        subtitle = '+${entry.amount} Coins Consolation';
        amountText = '+${entry.amount} coins';
        statusColor = AppColors.blue500;
        statusIcon = LucideIcons.shieldAlert;
      case ArenaLedgerMatchOutcome.draw:
        label = context.tr('arena.draw', fallback: 'Draw');
        subtitle = '+${entry.amount} Coins Refunded';
        amountText = '+${entry.amount} coins';
        statusColor = AppColors.amber500;
        statusIcon = LucideIcons.equal;
      case ArenaLedgerMatchOutcome.stake:
        label = 'Match Entry';
        subtitle = '${entry.amount.abs()} Coins Deducted';
        amountText = '-${entry.amount.abs()} coins';
        statusColor = AppColors.rose500;
        statusIcon = LucideIcons.arrowDownRight;
    }

    final timeAgo = ArenaLedgerHistoryHelper.formatRelativeTime(
      context,
      entry.timestamp,
    );
    final fullDateTime = ArenaLedgerHistoryHelper.formatDateTime(
      entry.timestamp,
    );
    final net = entry.netCoins;
    final netLabel = net >= 0 ? '+$net coins' : '$net coins';

    final VoidCallback? effectiveTap = widget.onTap ??
        (widget.expandable
            ? () => setState(() => _expanded = !_expanded)
            : null);

    return Material(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14.r),
        side: BorderSide(color: borderColor, width: _expanded ? 1.4 : 1.0),
      ),
      child: InkWell(
        onTap: effectiveTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(7.r),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(statusIcon, size: 15.r, color: statusColor),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w900,
                            color: statusColor,
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white60 : AppColors.slate500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        amountText,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                      if (timeAgo.isNotEmpty) ...[
                        SizedBox(height: 1.h),
                        Text(
                          timeAgo,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 8.5.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white38 : AppColors.slate400,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (effectiveTap != null) ...[
                    SizedBox(width: 6.w),
                    Icon(
                      widget.expandable
                          ? (_expanded
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown)
                          : LucideIcons.chevronRight,
                      size: 14.r,
                      color: isDark ? Colors.white38 : AppColors.slate400,
                    ),
                  ],
                ],
              ),
              if (widget.expandable && _expanded) ...[
                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.slate900 : AppColors.slate50,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : AppColors.slate200,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.coins,
                            size: 12.r,
                            color: AppColors.indigo500,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              'Entry: ${ArenaLedgerMatchEntry.defaultEntryStake} coins  ·  Reward: +${entry.amount} coins  ·  Net: $netLabel',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white
                                    : AppColors.slate800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (fullDateTime.isNotEmpty) ...[
                        SizedBox(height: 4.h),
                        Text(
                          'Completed: $fullDateTime',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.sp,
                            color: isDark
                                ? AppColors.slate400
                                : AppColors.slate600,
                          ),
                        ),
                      ],
                      SizedBox(height: 4.h),
                      Text(
                        'Saved from your coin ledger. Round-by-round breakdown is recorded for new 7-round matches.',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.sp,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
