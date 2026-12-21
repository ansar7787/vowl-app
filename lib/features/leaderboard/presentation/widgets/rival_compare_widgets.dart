import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean Swiss Bento rival vs self player header + head-to-head XP ratio bar.
class RivalCompareHeader extends StatelessWidget {
  final UserEntity currentUser;
  final UserEntity rival;
  final int? currentUserRank;
  final int rivalRank;
  final int myXp;
  final int rivalXp;

  const RivalCompareHeader({
    super.key,
    required this.currentUser,
    required this.rival,
    required this.currentUserRank,
    required this.rivalRank,
    required this.myXp,
    required this.rivalXp,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final combined = (myXp + rivalXp).clamp(1, 1 << 30);
    final myShare = myXp == 0 && rivalXp == 0
        ? 0.5
        : (myXp / combined).clamp(0.08, 0.92);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CompetitorBox(
                  user: currentUser,
                  label: currentUserRank != null
                      ? 'You · #$currentUserRank'
                      : 'You',
                  xp: myXp,
                  accent: indigoAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CompetitorBox(
                  user: rival,
                  label: '#$rivalRank',
                  xp: rivalXp,
                  accent: amberAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        VowlProgressBar(
          progress: myShare,
          height: 6,
          activeColor: indigoAccent,
          trackColor: tokens.divider,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'You: $myXp XP',
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: indigoAccent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              'Rival: $rivalXp XP',
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompetitorBox extends StatelessWidget {
  final UserEntity user;
  final String label;
  final int xp;
  final Color accent;

  const _CompetitorBox({
    required this.user,
    required this.label,
    required this.xp,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return VowlBentoCard(
      borderRadius: 14,
      backgroundColor: tokens.bentoCompartment,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          UserAvatar(photoUrl: user.photoUrl, size: 38),
          const SizedBox(height: 6),
          Text(
            user.getSafeDisplayName(fallback: 'Learner'),
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
