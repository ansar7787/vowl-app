import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/milestone_share_metric_box.dart';

/// Clean-White Swiss Bento share card rasterized cleanly for Stories & chats.
class MilestoneShareCardWidget extends StatelessWidget {
  final ShareCardData data;

  const MilestoneShareCardWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    final (tagLabel, tagIcon, tagColor) = switch (data.type) {
      ShareCardType.arenaInvite => ('#1v1 DUEL', LucideIcons.swords, indigo),
      ShareCardType.arenaVictory => ('#DUEL WINNER', LucideIcons.trophy, amber),
      ShareCardType.arenaDefeat => ('#1v1 DUEL', LucideIcons.swords, indigo),
      ShareCardType.arenaDraw => ('#1v1 DRAW', LucideIcons.scale, indigo),
      ShareCardType.referral => ('#AMBASSADOR', LucideIcons.gift, AppColors.violet500),
      ShareCardType.rank => (
          data.isWeeklyRank ? '#WEEKLY LEAGUE' : '#LEAGUE RANK',
          LucideIcons.medal,
          amber,
        ),
      ShareCardType.streak => ('#DAILY STREAK', LucideIcons.flame, tokens.error),
    };

    return Container(
      width: 340,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/vowl_logo.webp',
                    width: 22,
                    height: 22,
                    errorBuilder: (_, _, _) =>
                        Icon(Icons.menu_book_rounded, size: 18, color: indigo),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Vowl',
                    softWrap: false,
                    maxLines: 1,
                    style: textTheme.labelLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: tagColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tagColor.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(tagIcon, size: 11, color: tagColor),
                        const SizedBox(width: 4),
                        Text(
                          tagLabel,
                          maxLines: 1,
                          softWrap: false,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            height: 1.1,
                            color: tagColor,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          UserAvatar(photoUrl: data.userPhotoUrl, size: 60),
          const SizedBox(height: 10),
          Text(
            data.userName,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.title,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelLarge?.copyWith(
              color: tagColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          MilestoneShareMetricBox(data: data, accentColor: tagColor),
        ],
      ),
    );
  }
}
