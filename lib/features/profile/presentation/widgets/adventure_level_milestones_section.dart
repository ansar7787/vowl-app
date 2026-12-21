import 'package:flutter/material.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_level_milestone_row.dart';

enum _MilestoneFilter { all, ready, claimed }

/// Filterable hairline-divided Swiss Bento milestones road for `/level-details`.
class AdventureLevelMilestonesSection extends StatefulWidget {
  final UserEntity user;
  final bool isClaiming;

  const AdventureLevelMilestonesSection({
    super.key,
    required this.user,
    this.isClaiming = false,
  });

  @override
  State<AdventureLevelMilestonesSection> createState() =>
      _AdventureLevelMilestonesSectionState();
}

class _AdventureLevelMilestonesSectionState
    extends State<AdventureLevelMilestonesSection> {
  _MilestoneFilter _filter = _MilestoneFilter.all;

  List<BadgeData> _orderedBadges(UserEntity user) {
    final ready = <BadgeData>[];
    final upcoming = <BadgeData>[];
    final claimed = <BadgeData>[];

    for (final badge in BadgeConstants.badges) {
      final minLvl = badge.minLevel ?? 0;
      final isReached = user.level >= minLvl;
      final isClaimed = user.claimedLevelMilestones.contains(minLvl);
      if (isReached && !isClaimed) {
        ready.add(badge);
      } else if (!isReached) {
        upcoming.add(badge);
      } else {
        claimed.add(badge);
      }
    }

    return switch (_filter) {
      _MilestoneFilter.ready => ready,
      _MilestoneFilter.claimed => claimed,
      _MilestoneFilter.all => [...ready, ...upcoming, ...claimed],
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final user = widget.user;
    final badges = _orderedBadges(user);

    final readyCount = BadgeConstants.badges.where((b) {
      final lvl = b.minLevel ?? 0;
      return user.level >= lvl && !user.claimedLevelMilestones.contains(lvl);
    }).length;
    final claimedCount = BadgeConstants.badges.where((b) {
      return user.claimedLevelMilestones.contains(b.minLevel ?? 0);
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('adventure.upcoming_milestones_header', fallback: 'LEVEL MILESTONES'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '$claimedCount/${BadgeConstants.badges.length} Claimed',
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
                    _FilterChip(
                      label: 'All (${BadgeConstants.badges.length})',
                      selected: _filter == _MilestoneFilter.all,
                      onTap: () => setState(() => _filter = _MilestoneFilter.all),
                    ),
                    _FilterChip(
                      label: 'Ready ($readyCount)',
                      selected: _filter == _MilestoneFilter.ready,
                      onTap: () => setState(() => _filter = _MilestoneFilter.ready),
                    ),
                    _FilterChip(
                      label: 'Claimed ($claimedCount)',
                      selected: _filter == _MilestoneFilter.claimed,
                      onTap: () => setState(() => _filter = _MilestoneFilter.claimed),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: tokens.border),
              if (badges.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    _filter == _MilestoneFilter.ready
                        ? context.tr('adventure.no_ready_milestones', fallback: 'No unclaimed milestone bounties right now.')
                        : context.tr('adventure.no_claimed_milestones', fallback: 'Reach Level 3 to unlock your first milestone bounty.'),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: tokens.textSecondary),
                  ),
                )
              else
                for (int i = 0; i < badges.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: tokens.border),
                  AdventureLevelMilestoneRow(badge: badges[i], user: user, isClaiming: widget.isClaiming),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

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
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
