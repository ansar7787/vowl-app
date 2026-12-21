import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/referral/domain/entities/referral_info.dart';
import 'package:vowl/features/referral/presentation/bloc/referral_state.dart';
import 'package:vowl/features/referral/presentation/widgets/monthly_cup_overview_card.dart';
import 'package:vowl/features/referral/presentation/widgets/monthly_cup_podium_card.dart';
import 'package:vowl/features/referral/presentation/widgets/monthly_cup_rank_row.dart';

/// Monthly Cup tab body combining the top-docked overview, podium, ranks 4–50,
/// loading view, and empty-cup invite prompt.
class MonthlyCupTabView extends StatelessWidget {
  final UserEntity user;
  final ReferralState state;
  final int? myRank;
  final bool hasUnclaimedPastMonth;
  final VoidCallback onClaimPastMonth;
  final VoidCallback onInviteTap;

  const MonthlyCupTabView({
    super.key,
    required this.user,
    required this.state,
    required this.myRank,
    required this.hasUnclaimedPastMonth,
    required this.onClaimPastMonth,
    required this.onInviteTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final items = state.ambassadorLeaderboard.take(50).toList();
    final top3 = items.take(3).toList();
    final rest = items.length > 3
        ? items.sublist(3)
        : const <AmbassadorLeaderboardItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonthlyCupOverviewCard(
          myMonthlyReferrals: user.activeMonthlyReferralsCount,
          myRank: myRank,
          hasUnclaimedPastMonth: hasUnclaimedPastMonth,
          isClaimingPastMonth: state.isClaimingCupReward,
          onClaimPastMonth: onClaimPastMonth,
          onInviteTap: onInviteTap,
        ),
        const SizedBox(height: 12),
        if (state.isLoading)
          VowlBentoCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Column(
              children: [
                Icon(
                  LucideIcons.trophy,
                  size: 26,
                  color: context.isDark
                      ? AppColors.amber400
                      : AppColors.amber600,
                ),
                const SizedBox(height: 8),
                Text(
                  'Loading Monthly Cup standings...',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          VowlBentoCard(
            borderRadius: 16,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  LucideIcons.trophy,
                  size: 28,
                  color: context.isDark
                      ? AppColors.amber400
                      : AppColors.amber600,
                ),
                const SizedBox(height: 10),
                Text(
                  'Lead This Month\'s Cup',
                  textAlign: TextAlign.center,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Invite 1 friend this month to claim #1 and win 1 Month of VIP.',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                VowlBentoButton(
                  label: 'Invite First Friend',
                  minHeight: 44,
                  backgroundColor: AppColors.indigo600,
                  foregroundColor: Colors.white,
                  onTap: onInviteTap,
                ),
              ],
            ),
          )
        else ...[
          MonthlyCupPodiumCard(
            top3: top3,
            currentUserId: user.id,
            currentUserPhotoUrl: user.photoUrl,
          ),
          if (rest.isNotEmpty) ...[
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rest.length,
              itemBuilder: (_, index) {
                final item = rest[index];
                return MonthlyCupRankRow(
                  item: item,
                  isMe: item.userId == user.id,
                  currentUserPhotoUrl: user.photoUrl,
                );
              },
            ),
          ],
        ],
      ],
    );
  }
}
