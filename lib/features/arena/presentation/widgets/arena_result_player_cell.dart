import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';

/// Player circular avatar for [ArenaResultScoreboardCard].
class ArenaResultPlayerAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final bool isGhost;
  final Color accentColor;

  const ArenaResultPlayerAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    required this.isGhost,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    if (isGhost && (photoUrl == null || photoUrl!.isEmpty)) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.bentoCompartment,
          border: Border.all(color: accentColor, width: 1.5),
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/images/vowl_logo.webp',
            cacheWidth: 192,
            cacheHeight: 192,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accentColor.withValues(alpha: 0.14),
        border: Border.all(color: accentColor, width: 1.8),
        image: photoUrl != null && photoUrl!.isNotEmpty
            ? DecorationImage(
                image: CachedNetworkImageProvider(photoUrl!, maxWidth: 200),
                fit: BoxFit.cover,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: (photoUrl == null || photoUrl!.isEmpty)
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'P',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            )
          : null,
    );
  }
}

/// Player name, Arena rank pill, and score cell inside [ArenaResultScoreboardCard].
class ArenaResultPlayerMetaCell extends StatelessWidget {
  final String name;
  final int duelWins;
  final int score;
  final bool isHighlighted;
  final bool isDark;

  const ArenaResultPlayerMetaCell({
    super.key,
    required this.name,
    required this.duelWins,
    required this.score,
    required this.isHighlighted,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        children: [
          Text(
            name,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          ArenaRankBadge.fromWins(duelWins: duelWins, compact: true, isDark: isDark),
          const SizedBox(height: 4),
          Text(
            '$score pts',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: isHighlighted ? tokens.success : tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact stat cell for Correct / Time comparison inside [ArenaResultScoreboardCard].
class ArenaResultStatPairCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const ArenaResultStatPairCell({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
