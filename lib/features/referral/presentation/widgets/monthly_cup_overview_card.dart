import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/referral/presentation/widgets/monthly_cup_prize_strip.dart';

/// Unified Monthly Cup overview: UTC reset countdown, conditional past-month
/// claim strip, top-docked standing & qualification bar, and prize strip.
class MonthlyCupOverviewCard extends StatefulWidget {
  final int myMonthlyReferrals;
  final int? myRank;
  final bool hasUnclaimedPastMonth;
  final bool isClaimingPastMonth;
  final VoidCallback onClaimPastMonth;
  final VoidCallback onInviteTap;

  const MonthlyCupOverviewCard({
    super.key,
    required this.myMonthlyReferrals,
    required this.myRank,
    required this.hasUnclaimedPastMonth,
    required this.isClaimingPastMonth,
    required this.onClaimPastMonth,
    required this.onInviteTap,
  });

  @override
  State<MonthlyCupOverviewCard> createState() => _MonthlyCupOverviewCardState();
}

class _MonthlyCupOverviewCardState extends State<MonthlyCupOverviewCard> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _computeRemaining();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _remaining = _computeRemaining());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration _computeRemaining() {
    final nowUtc = DateTime.now().toUtc();
    final nextMonthUtc = DateTime.utc(nowUtc.year, nowUtc.month + 1, 1);
    final diff = nextMonthUtc.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  String _formatCountdown() {
    final d = _remaining.inDays;
    final h = _remaining.inHours % 24;
    if (d > 0) return '${d}d ${h}h';
    final m = _remaining.inMinutes % 60;
    return '${h}h ${m}m';
  }

  String _projectedPrizeLabel(int? rank, int referrals) {
    if (referrals < 1) return 'Invite 1 friend to enter the prize pool';
    if (rank == 1) return 'Leading #1 · 1 Month VIP';
    if (rank == 2) return 'Holding #2 · 1 Week VIP';
    if (rank == 3) return 'Holding #3 · 500 Coins + 3d VIP';
    if (rank != null && rank <= 10) return 'In Top 10 (#$rank) · 200 Coins';
    if (rank != null) return 'Ranked #$rank · Push for Top 10!';
    return '$referrals joined this month · Active';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final qualified = widget.myMonthlyReferrals >= 1;

    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final useTwoByTwo = width < 380 || textScale >= 1.25;
    final stackRow = width < 340 || textScale >= 1.35;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.hasUnclaimedPastMonth) ...[
          MonthlyCupPastClaimBanner(
            isClaiming: widget.isClaimingPastMonth,
            stackAction: stackRow,
            onClaim: widget.onClaimPastMonth,
          ),
          const SizedBox(height: 12),
        ],
        VowlBentoCard(
          borderRadius: 18,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.trophy, size: 16, color: goldAccent),
                      const SizedBox(width: 7),
                      Text(
                        'Monthly Cup',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.clock,
                          size: 12,
                          color: tokens.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Resets in ${_formatCountdown()}',
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: qualified
                      ? tokens.successContainer
                      : tokens.brandTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: qualified
                        ? tokens.success.withValues(alpha: 0.30)
                        : brandAccent.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Text(
                            widget.myRank != null ? '#${widget.myRank}' : '—',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: qualified ? tokens.success : brandAccent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                qualified
                                    ? 'Qualified · ${widget.myMonthlyReferrals} this month'
                                    : 'Your Monthly Standing',
                                softWrap: true,
                                style: textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _projectedPrizeLabel(
                                  widget.myRank,
                                  widget.myMonthlyReferrals,
                                ),
                                softWrap: true,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!qualified && !stackRow) ...[
                          const SizedBox(width: 8),
                          VowlBentoButton(
                            label: 'Invite',
                            minHeight: 36,
                            expandWidth: false,
                            backgroundColor: AppColors.indigo600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            onTap: widget.onInviteTap,
                          ),
                        ],
                      ],
                    ),
                    if (!qualified && stackRow) ...[
                      const SizedBox(height: 10),
                      VowlBentoButton(
                        label: 'Invite',
                        minHeight: 40,
                        backgroundColor: AppColors.indigo600,
                        foregroundColor: Colors.white,
                        onTap: widget.onInviteTap,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              MonthlyCupPrizeStrip(useTwoByTwo: useTwoByTwo),
            ],
          ),
        ),
      ],
    );
  }
}
