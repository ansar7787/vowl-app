import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_xp_ledger_row.dart';

enum _LedgerFilter { all, quests, rewards }

/// Filterable & expandable hairline Swiss Bento feed for recent XP-yielding events.
class AdventureRecentActivities extends StatefulWidget {
  final UserEntity user;
  const AdventureRecentActivities({super.key, required this.user});

  @override
  State<AdventureRecentActivities> createState() => _AdventureRecentActivitiesState();
}

class _AdventureRecentActivitiesState extends State<AdventureRecentActivities> {
  _LedgerFilter _filter = _LedgerFilter.all;
  bool _expanded = false;

  bool _isRewardEntry(Map<String, dynamic> activity) {
    final gameType = (activity['gameType'] as String? ?? '').toLowerCase();
    final type = (activity['type'] as String? ?? '').toLowerCase();
    final titleKey = (activity['titleKey'] as String? ?? '').toLowerCase();
    return gameType.contains('badge') ||
        gameType.contains('bonus') ||
        type == 'badge' ||
        titleKey.contains('badge') ||
        titleKey.contains('streak');
  }

  List<Map<String, dynamic>> _filteredActivities(UserEntity user) {
    final xpItems = user.recentActivities.where((activity) {
      final xpEarned = (activity['xpEarned'] as num?)?.toInt();
      if (xpEarned != null) return xpEarned > 0;
      final sub = (activity['subtitle'] as String? ?? '').toLowerCase();
      if (sub.contains('0xp') || sub.contains('0 xp')) return false;
      if (sub.contains('coin') && !sub.contains('xp')) return false;
      return true;
    });

    return switch (_filter) {
      _LedgerFilter.all => xpItems.toList(),
      _LedgerFilter.rewards => xpItems.where(_isRewardEntry).toList(),
      _LedgerFilter.quests => xpItems.where((a) => !_isRewardEntry(a)).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final filtered = _filteredActivities(widget.user);
    final visible = (_expanded || filtered.length <= 6) ? filtered : filtered.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('adventure.recent_activity', fallback: 'RECENT XP LEDGER'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '${filtered.length} entries',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        VowlBentoCard(
          padding: EdgeInsets.zero,
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: tokens.bentoCompartment,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FilterPill(
                      label: context.tr('common.all', fallback: 'All'),
                      selected: _filter == _LedgerFilter.all,
                      indigoAccent: indigoAccent,
                      onTap: () => setState(() => _filter = _LedgerFilter.all),
                    ),
                    _FilterPill(
                      label: context.tr('adventure.filter_quests', fallback: 'Quests'),
                      selected: _filter == _LedgerFilter.quests,
                      indigoAccent: indigoAccent,
                      onTap: () => setState(() => _filter = _LedgerFilter.quests),
                    ),
                    _FilterPill(
                      label: context.tr('adventure.filter_rewards', fallback: 'Rewards'),
                      selected: _filter == _LedgerFilter.rewards,
                      indigoAccent: indigoAccent,
                      onTap: () => setState(() => _filter = _LedgerFilter.rewards),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: tokens.border),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    context.tr('adventure.no_recent', fallback: 'No recent XP activity yet.'),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: tokens.textSecondary),
                  ),
                )
              else ...[
                for (int i = 0; i < visible.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: tokens.border),
                  AdventureXpLedgerRow(activity: visible[i]),
                ],
                if (filtered.length > 6) ...[
                  Divider(height: 1, thickness: 1, color: tokens.border),
                  InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Text(
                        _expanded ? context.tr('common.show_less', fallback: 'Show Less') : 'Show All (${filtered.length})',
                        textAlign: TextAlign.center,
                        style: textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: indigoAccent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color indigoAccent;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.indigoAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    return Material(
      color: selected ? indigoAccent.withValues(alpha: isDark ? 0.22 : 0.12) : tokens.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? indigoAccent.withValues(alpha: 0.45) : tokens.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: selected ? indigoAccent : tokens.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
