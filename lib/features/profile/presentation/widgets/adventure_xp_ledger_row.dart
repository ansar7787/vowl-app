import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Single hairline-divided row inside [AdventureRecentActivities].
class AdventureXpLedgerRow extends StatelessWidget {
  final Map<String, dynamic> activity;
  const AdventureXpLedgerRow({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final meta = _resolveMeta(activity, context);
    final xpEarned = (activity['xpEarned'] as num?)?.toInt() ?? 0;
    final coinsEarned = (activity['coinsEarned'] as num?)?.toInt() ?? 0;
    final sub = xpEarned > 0 && coinsEarned > 0
        ? '+$xpEarned XP · +$coinsEarned Coins'
        : (xpEarned > 0 ? '+$xpEarned XP' : context.tr('adventure.completed', fallback: 'Completed'));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: meta.color.withValues(alpha: isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: meta.color.withValues(alpha: 0.25)),
            ),
            child: Icon(meta.icon, size: 17, color: meta.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.title,
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: emeraldInk,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _relativeTime(context, activity['timestamp']),
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  ({String title, IconData icon, Color color}) _resolveMeta(Map<String, dynamic> activity, BuildContext context) {
    final gameType = activity['gameType'] as String? ?? '';
    final isDark = context.isDark;
    final indigo = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final gold = isDark ? AppColors.amber400 : AppColors.amber600;
    final emerald = isDark ? AppColors.emerald400 : AppColors.emerald600;

    if (gameType == 'arenaDuel') return (title: 'Arena Duel', icon: LucideIcons.swords, color: indigo);
    if (gameType == 'daily_words' || gameType == 'dailyWords') {
      return (title: 'Daily Words', icon: LucideIcons.calendarCheck, color: emerald);
    }
    if (gameType == 'badgeReward' || gameType == 'badge' || activity['type'] == 'badge') {
      final badgeName = activity['badgeName'] as String?;
      return (
        title: (badgeName != null && badgeName.isNotEmpty) ? badgeName : 'Trophy Bounty',
        icon: LucideIcons.award,
        color: gold,
      );
    }
    if (gameType.isNotEmpty) {
      final formatted = gameType
          .replaceAll('_', ' ')
          .replaceAllMapped(RegExp(r'(?<=[a-z])[A-Z]'), (m) => ' ${m.group(0)}')
          .split(' ')
          .where((s) => s.isNotEmpty)
          .map((w) => w[0].toUpperCase() + (w.length > 1 ? w.substring(1) : ''))
          .join(' ');
      return (title: formatted, icon: LucideIcons.compass, color: indigo);
    }
    final rawTitle = activity['title'] as String?;
    return (
      title: (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : context.tr('adventure.quest_completed', fallback: 'Quest Completed'),
      icon: LucideIcons.compass,
      color: indigo,
    );
  }

  String _relativeTime(BuildContext context, dynamic timestamp) {
    DateTime? dt;
    try {
      if (timestamp is Timestamp) dt = timestamp.toDate();
      if (timestamp is String) dt = DateTime.parse(timestamp);
      if (timestamp is DateTime) dt = timestamp;
    } catch (_) {}
    if (dt == null) return context.tr('adventure.time_now', fallback: 'Now');
    final diff = DateTime.now().difference(dt);
    if (diff.isNegative) return context.tr('adventure.time_now', fallback: 'Now');
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return context.tr('adventure.time_now', fallback: 'Now');
  }
}
