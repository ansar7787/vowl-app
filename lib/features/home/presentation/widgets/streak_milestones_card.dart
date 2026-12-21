import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/home/domain/utils/streak_domain_helper.dart';

/// Actionable Swiss Bento Milestone Vault (elevates claimable rewards first) (`<= 240` lines).
class StreakMilestonesCard extends StatefulWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const StreakMilestonesCard({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  @override
  State<StreakMilestonesCard> createState() => _StreakMilestonesCardState();
}

class _StreakMilestonesCardState extends State<StreakMilestonesCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final all = StreakDomainHelper.milestones();
    final claimable = StreakDomainHelper.claimableMilestones(widget.user);
    final next = StreakDomainHelper.nextUnreachedMilestone(widget.user);
    final fmt = NumberFormat.decimalPattern();

    final upcomingList = _showAll
        ? all
        : all
            .where(
              (m) =>
                  !widget.user.claimedStreakMilestones.contains(m.days) ||
                  widget.user.currentStreak < m.days,
            )
            .take(4)
            .toList(growable: false);

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_rounded, size: 16, color: amberAccent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  context.tr('streak.milestones_title', fallback: 'Streak Bounties'),
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () { widget.onHaptic(); setState(() => _showAll = !_showAll); },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Text(
                    _showAll ? 'Less' : 'All ${all.length} ›',
                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: indigoAccent),
                  ),
                ),
              ),
            ],
          ),
          if (claimable.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (int i = 0; i < claimable.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: tokens.brandTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: amberAccent, width: 1.0),
                ),
                child: Row(
                  children: [
                    const VowlCoinIcon(size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${claimable[i].days}-Day Milestone Reached!',
                            softWrap: true,
                            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
                          ),
                          Text(
                            '+${fmt.format(claimable[i].reward)} Coins',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: amberAccent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    VowlBentoButton(
                      label: context.tr('streak.milestone_claim_cta', fallback: 'Claim'),
                      expandWidth: false,
                      minHeight: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      backgroundColor: amberAccent,
                      onTap: () {
                        widget.onHaptic();
                        context.read<ProgressionBloc>().add(
                          ProgressionClaimStreakMilestoneRequested(claimable[i].days),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
          if (next != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Next: ${next.days}d (+${fmt.format(next.reward)} Coins)',
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  '${widget.user.currentStreak}/${next.days}',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: indigoAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            VowlProgressBar(
              progress: (widget.user.currentStreak / next.days).clamp(0.03, 1.0),
              height: 5,
              activeColor: indigoAccent,
              trackColor: tokens.divider,
            ),
          ],
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          for (int i = 0; i < upcomingList.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: tokens.divider),
            _MilestoneRow(
              milestone: upcomingList[i],
              isClaimed: widget.user.claimedStreakMilestones.contains(upcomingList[i].days),
              isReached: widget.user.currentStreak >= upcomingList[i].days,
              fmt: fmt,
              emeraldAccent: emeraldAccent,
              amberAccent: amberAccent,
            ),
          ],
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final StreakMilestone milestone;
  final bool isClaimed;
  final bool isReached;
  final NumberFormat fmt;
  final Color emeraldAccent;
  final Color amberAccent;

  const _MilestoneRow({
    required this.milestone,
    required this.isClaimed,
    required this.isReached,
    required this.fmt,
    required this.emeraldAccent,
    required this.amberAccent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(
            isClaimed
                ? Icons.check_circle_rounded
                : (isReached ? Icons.stars_rounded : Icons.lock_outline_rounded),
            size: 16,
            color: isClaimed ? emeraldAccent : (isReached ? amberAccent : tokens.textDisabled),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '${milestone.days} Days',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: isClaimed ? tokens.textSecondary : tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const VowlCoinIcon(size: 13),
          const SizedBox(width: 4),
          Text(
            '+${fmt.format(milestone.reward)}',
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: isClaimed ? tokens.textSecondary : amberAccent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
