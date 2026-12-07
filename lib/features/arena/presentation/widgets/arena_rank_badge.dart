import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';

/// Compact pill displaying a player's [ArenaRank] tier.
/// Supports compact mode (for score HUD / player cards) and expanded mode (for stats screen).
class ArenaRankBadge extends StatelessWidget {
  final ArenaRank rank;
  final bool compact;
  final bool isDark;

  const ArenaRankBadge({
    super.key,
    required this.rank,
    this.compact = true,
    this.isDark = false,
  });

  factory ArenaRankBadge.fromWins({
    Key? key,
    required int duelWins,
    bool compact = true,
    bool isDark = false,
  }) {
    return ArenaRankBadge(
      key: key,
      rank: duelWins.arenaRank,
      compact: compact,
      isDark: isDark,
    );
  }

  Color _compactAccentColor() {
    switch (rank) {
      case ArenaRank.recruit:
        return isDark ? AppColors.slate300 : AppColors.slate600;
      case ArenaRank.contender:
        return isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
      case ArenaRank.gladiator:
        return isDark ? const Color(0xFF9366FF) : const Color(0xFF6D28D9);
      case ArenaRank.champion:
        return isDark ? AppColors.goldLight : AppColors.goldInk;
      case ArenaRank.legend:
        return isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
    }
  }

  Color _solidBgColor() {
    switch (rank) {
      case ArenaRank.recruit:
        return AppColors.slate600;
      case ArenaRank.contender:
        return const Color(0xFF1D4ED8);
      case ArenaRank.gladiator:
        return const Color(0xFF6D28D9);
      case ArenaRank.champion:
        return AppColors.goldSolid;
      case ArenaRank.legend:
        return const Color(0xFFBE123C);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compactColor = _compactAccentColor();
    final rankLabel = context.tr(
      'arena.rank_${rank.name}',
      fallback: rank.label,
    );

    if (compact) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
        decoration: BoxDecoration(
          color: compactColor.withValues(alpha: isDark ? 0.18 : 0.10),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: compactColor.withValues(alpha: 0.35),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(rank.icon, size: 11.r, color: compactColor),
            SizedBox(width: 4.w),
            Flexible(
              child: Text(
                rankLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w700,
                  color: compactColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    const solidFg = Colors.white;
    final solidShadows = rank == ArenaRank.champion
        ? const [
            Shadow(
              color: AppColors.goldShadow,
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
          ]
        : null;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        gradient: rank == ArenaRank.champion
            ? const LinearGradient(
                colors: AppColors.goldGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: rank == ArenaRank.champion ? null : _solidBgColor(),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(rank.icon, size: 13.r, color: solidFg, shadows: solidShadows),
          SizedBox(width: 5.w),
          Flexible(
            child: Text(
              rankLabel.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: solidFg,
                shadows: solidShadows,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
