import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';

/// Buddy vs Opponent Podium card for [MasteryDuelResultDialog].
class MasteryDuelResultPodium extends StatelessWidget {
  final MasteryDuelResult result;
  final String userBuddyKey;
  final String userBuddyName;
  final Map<AccessorySlot, String> userEquipped;
  final String botName;
  final bool isWin;
  final Color heroColor;

  const MasteryDuelResultPodium({
    super.key,
    required this.result,
    required this.userBuddyKey,
    required this.userBuddyName,
    required this.userEquipped,
    required this.botName,
    required this.isWin,
    required this.heroColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: _SideColumn(
              name: userBuddyName,
              score: result.playerScore,
              lives: result.playerLives,
              highlight: isWin,
              accentColor: tokens.success,
              avatar: AnimatedBuddyMotion(
                avatarSize: 60,
                kind: isWin ? BuddyMotionKind.celebrate : BuddyMotionKind.droop,
                child: BuddyAvatar(
                  buddyKey: userBuddyKey,
                  emotion: isWin ? 'happy' : 'sad',
                  equipped: userEquipped,
                  size: 60,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: heroColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Text(
                'VS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: heroColor,
                ),
              ),
            ),
          ),
          Expanded(
            child: _SideColumn(
              name: botName,
              score: result.botScore,
              lives: result.botLives,
              highlight: !isWin,
              accentColor: context.isDark
                  ? AppColors.indigo400
                  : AppColors.indigo600,
              avatar: OpponentBuddy(
                mood: isWin ? OpponentMood.loss : OpponentMood.win,
                size: 60,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideColumn extends StatelessWidget {
  final String name;
  final int score;
  final int lives;
  final bool highlight;
  final Color accentColor;
  final Widget avatar;

  const _SideColumn({
    required this.name,
    required this.score,
    required this.lives,
    required this.highlight,
    required this.accentColor,
    required this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        const SizedBox(height: 4),
        Text(
          name,
          textAlign: TextAlign.center,
          softWrap: true,
          style: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: highlight ? accentColor : tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          context.tr(
            'mastery_duel.score_pts',
            args: ['$score'],
            fallback: '$score pts',
          ),
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: highlight ? accentColor : tokens.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (idx) {
            final active = idx < lives;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Icon(
                active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 13,
                color: active ? tokens.error : tokens.textDisabled,
              ),
            );
          }),
        ),
      ],
    );
  }
}
