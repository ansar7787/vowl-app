import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';

/// Card tile displaying one completed match record in [ArenaMatchHistoryScreen],
/// including opponent rank badge, score, outcome, and tappable per-round review.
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

  String _formatRelativeTime(BuildContext context, DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.isNegative || diff.inSeconds < 60) {
      return context.tr('arena.just_now', fallback: 'Just now');
    }
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final isDark = widget.isDark;
    final isMidnight = widget.isMidnight;

    final Color statusColor = record.isWin
        ? AppColors.emerald500
        : (record.isDraw ? AppColors.amber500 : AppColors.rose500);
    final String statusLabel = record.isWin
        ? context.tr('arena.victory', fallback: 'Victory')
        : (record.isDraw
              ? context.tr('arena.draw', fallback: 'Draw')
              : context.tr('arena.defeat', fallback: 'Defeat'));
    final IconData statusIcon = record.isWin
        ? LucideIcons.trophy
        : (record.isDraw ? LucideIcons.scale : LucideIcons.shieldAlert);

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.10)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate600;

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

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onHeaderTap,
            child: Row(
              children: [
                // Opponent Avatar
                if (record.isGhostRival &&
                    (record.opponentPhotoUrl == null ||
                        record.opponentPhotoUrl!.isEmpty))
                  Container(
                    width: 38.r,
                    height: 38.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? AppColors.slate800 : AppColors.slate100,
                      border: Border.all(
                        color: AppColors.indigo500.withValues(alpha: 0.25),
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/vowl_logo.webp',
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  UserAvatar(photoUrl: record.opponentPhotoUrl, size: 38.r),
                SizedBox(width: 10.w),

                // Opponent Name, Rank Badge & Mode Tag
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              record.opponentName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          SizedBox(width: 6.w),
                          ArenaRankBadge(
                            rank: record.opponentRank,
                            compact: true,
                            isDark: isDark,
                          ),
                        ],
                      ),
                      SizedBox(height: 3.h),
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 5.w,
                              vertical: 1.h,
                            ),
                            decoration: BoxDecoration(
                              color: (record.isGhostRival
                                      ? AppColors.indigo500
                                      : AppColors.emerald500)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                            child: Text(
                              record.isGhostRival
                                  ? context.tr(
                                      'arena.ai_rival',
                                      fallback: 'Practice Bot',
                                    )
                                  : context.tr(
                                      'arena.live_pvp',
                                      fallback: 'Live Match',
                                    ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 8.5.sp,
                                fontWeight: FontWeight.w800,
                                color: record.isGhostRival
                                    ? AppColors.indigo500
                                    : AppColors.emerald500,
                              ),
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            _formatRelativeTime(context, record.timestamp),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.sp,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Score & Result Pill
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 7.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 11.sp, color: statusColor),
                          SizedBox(width: 4.w),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w900,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      '${record.myScore} vs ${record.rivalScore}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                if (widget.onHeaderTap != null) ...[
                  SizedBox(width: 4.w),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 14.r,
                    color: textSecondary,
                  ),
                ],
              ],
            ),
          ),

          if (record.rounds.isNotEmpty) ...[
            SizedBox(height: 10.h),
            LayoutBuilder(
              builder: (context, constraints) {
                final gap = 4.w;
                final slotCount = record.rounds.length <= 7
                    ? 7
                    : record.rounds.length;
                final chipWidth =
                    ((constraints.maxWidth - gap * (slotCount - 1)) / slotCount)
                        .floorToDouble()
                        .clamp(24.0, 56.0);
                final chipHeight = 25.h;

                if (record.rounds.length <= 7) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      for (int idx = 0; idx < record.rounds.length; idx++) ...[
                        if (idx > 0) SizedBox(width: gap),
                        _buildRoundChip(
                          idx: idx,
                          round: record.rounds[idx],
                          width: chipWidth,
                          height: chipHeight,
                        ),
                      ],
                    ],
                  );
                }

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (int idx = 0; idx < record.rounds.length; idx++)
                      _buildRoundChip(
                        idx: idx,
                        round: record.rounds[idx],
                        width: chipWidth,
                        height: chipHeight,
                      ),
                  ],
                );
              },
            ),
            if (hasReviewDetails) ...[
              SizedBox(height: 8.h),
              Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate900 : AppColors.slate50,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          selectedRound.mechanic.iconData,
                          size: 12.sp,
                          color: selectedRound.isCorrect
                              ? AppColors.emerald500
                              : AppColors.rose500,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            selectedRound.mechanic.displayName,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w800,
                              color: selectedRound.isCorrect
                                  ? AppColors.emerald500
                                  : AppColors.rose500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (selectedRound.prompt?.isNotEmpty ?? false) ...[
                      SizedBox(height: 3.h),
                      Text(
                        selectedRound.prompt!,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ],
                    if (selectedRound.correctAnswer?.isNotEmpty ?? false) ...[
                      SizedBox(height: 2.h),
                      Text(
                        'Answer: ${selectedRound.correctAnswer!}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emerald500,
                        ),
                      ),
                    ],
                    if (selectedRound.explanation?.isNotEmpty ?? false) ...[
                      SizedBox(height: 2.h),
                      Text(
                        selectedRound.explanation!,
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRoundChip({
    required int idx,
    required ArenaRoundResult round,
    required double width,
    required double height,
  }) {
    final chipColor = round.isCorrect ? AppColors.emerald500 : AppColors.rose500;
    final isSelected = _selectedRoundIndex == idx;
    return GestureDetector(
      key: ValueKey('arena_history_round_chip_$idx'),
      onTap: () {
        setState(() {
          _selectedRoundIndex = isSelected ? null : idx;
        });
      },
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 3.h),
        decoration: BoxDecoration(
          color: chipColor.withValues(alpha: isSelected ? 0.22 : 0.10),
          borderRadius: BorderRadius.circular(7.r),
          border: Border.all(
            color: chipColor.withValues(alpha: isSelected ? 0.90 : 0.30),
            width: isSelected ? 1.3 : 0.8,
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(round.mechanic.iconData, size: 11.r, color: chipColor),
                SizedBox(width: 2.5.w),
                if (round.rapidCorrectItems != null)
                  Text(
                    '${round.rapidCorrectItems}/${round.rapidTotalItems ?? 6}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w800,
                      color: chipColor,
                    ),
                  )
                else
                  Icon(
                    round.isCorrect ? LucideIcons.check : LucideIcons.x,
                    size: 11.r,
                    color: chipColor,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
