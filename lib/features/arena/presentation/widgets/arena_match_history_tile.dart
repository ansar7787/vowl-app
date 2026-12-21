import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/presentation/utils/arena_ledger_history_helper.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_round_review.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';

/// Clean Swiss Bento card displaying a completed 1v1 match with uniform
/// 7-round interactive review chips.
class ArenaMatchHistoryTile extends StatefulWidget {
  final ArenaMatchRecord record;
  final bool isDark;
  final bool isMidnight;
  final VoidCallback? onHeaderTap;

  const ArenaMatchHistoryTile({
    super.key,
    required this.record,
    required this.isDark,
    this.isMidnight = false,
    this.onHeaderTap,
  });

  @override
  State<ArenaMatchHistoryTile> createState() => _ArenaMatchHistoryTileState();
}

class _ArenaMatchHistoryTileState extends State<ArenaMatchHistoryTile> {
  int? _selectedRoundIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final record = widget.record;

    final statusColor = record.isWin
        ? tokens.success
        : (record.isDraw ? goldAccent : tokens.error);
    final statusLabel = record.isWin
        ? context.tr('arena.victory', fallback: 'Victory')
        : (record.isDraw
              ? context.tr('arena.draw', fallback: 'Draw')
              : context.tr('arena.defeat', fallback: 'Defeat'));
    final statusIcon = record.isWin
        ? LucideIcons.trophy
        : (record.isDraw ? LucideIcons.scale : LucideIcons.shieldAlert);

    final selectedRound =
        (_selectedRoundIndex != null &&
            _selectedRoundIndex! >= 0 &&
            _selectedRoundIndex! < record.rounds.length)
        ? record.rounds[_selectedRoundIndex!]
        : null;
    final hasReviewDetails =
        selectedRound != null &&
        ((selectedRound.prompt?.isNotEmpty ?? false) ||
            (selectedRound.correctAnswer?.isNotEmpty ?? false) ||
            (selectedRound.explanation?.isNotEmpty ?? false));

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onHeaderTap,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (record.isGhostRival &&
                    (record.opponentPhotoUrl == null ||
                        record.opponentPhotoUrl!.isEmpty))
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.bentoCompartment,
                      border: Border.all(
                        color: brandAccent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/vowl_logo.webp',
                        cacheWidth: 128,
                        cacheHeight: 128,
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  UserAvatar(photoUrl: record.opponentPhotoUrl, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  record.opponentName,
                                  softWrap: true,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                ArenaRankBadge(
                                  rank: record.opponentRank,
                                  compact: true,
                                  isDark: isDark,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, size: 11, color: statusColor),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 3,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (record.isGhostRival ? brandAccent : tokens.success).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  record.isGhostRival
                                      ? context.tr('arena.ai_rival', fallback: 'Practice Bot')
                                      : context.tr('arena.live_pvp', fallback: 'Live Match'),
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: record.isGhostRival ? brandAccent : tokens.success,
                                  ),
                                ),
                              ),
                              Text(
                                ArenaLedgerHistoryHelper.formatRelativeTime(context, record.timestamp),
                                style: textTheme.labelSmall?.copyWith(fontSize: 10.5, color: tokens.textSecondary),
                              ),
                            ],
                          ),
                          Text(
                            '${record.myScore} vs ${record.rivalScore}',
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.onHeaderTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(LucideIcons.chevronRight, size: 14, color: tokens.textTertiary),
                ],
              ],
            ),
          ),
          if (record.rounds.isNotEmpty) ...[
            const SizedBox(height: 10),
            ArenaMatchHistoryRoundChips(
              rounds: record.rounds,
              selectedIndex: _selectedRoundIndex,
              onToggleRound: (idx) => setState(
                () => _selectedRoundIndex = _selectedRoundIndex == idx ? null : idx,
              ),
            ),
            if (hasReviewDetails) ...[
              const SizedBox(height: 8),
              ArenaRoundReviewBox(
                round: selectedRound,
                isDark: isDark,
                isMidnight: widget.isMidnight,
                borderColor: tokens.border,
                textPrimary: tokens.textPrimary,
                textSecondary: tokens.textSecondary,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
