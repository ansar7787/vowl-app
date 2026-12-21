import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';

/// Compact or prominent flat Swiss Bento pill displaying an [ArenaRank] tier.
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

  Color _accentFor(bool darkMode) {
    switch (rank) {
      case ArenaRank.recruit:
        return darkMode ? AppColors.slate300 : AppColors.slate600;
      case ArenaRank.contender:
        return darkMode ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
      case ArenaRank.gladiator:
        return darkMode ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);
      case ArenaRank.champion:
        return darkMode ? AppColors.amber400 : AppColors.amber600;
      case ArenaRank.legend:
        return darkMode ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
    }
  }

  Color _solidBgFor() {
    switch (rank) {
      case ArenaRank.recruit:
        return AppColors.slate600;
      case ArenaRank.contender:
        return const Color(0xFF1D4ED8);
      case ArenaRank.gladiator:
        return const Color(0xFF6D28D9);
      case ArenaRank.champion:
        return AppColors.amber600;
      case ArenaRank.legend:
        return const Color(0xFFBE123C);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveDark = isDark || context.isDark;
    final textTheme = Theme.of(context).textTheme;
    final accent = _accentFor(effectiveDark);
    final label = context.tr('arena.rank_${rank.name}', fallback: rank.label);

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: effectiveDark ? 0.16 : 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: accent.withValues(alpha: 0.32),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(rank.icon, size: 11, color: accent),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _solidBgFor(),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(rank.icon, size: 12, color: Colors.white),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label.toUpperCase(),
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
