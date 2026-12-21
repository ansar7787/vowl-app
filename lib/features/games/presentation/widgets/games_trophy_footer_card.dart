import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Compact Trophy Room portal footer card on `/games`.
class GamesTrophyFooterCard extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const GamesTrophyFooterCard({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  int _totalEarnedStars() {
    int total = 0;
    user.starRatings.forEach((_, map) {
      map.forEach((k, v) {
        if (k != 'claimed_chests') total += v;
      });
    });
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final stars = _totalEarnedStars();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: VowlBentoCard(
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () {
          onHaptic();
          context.push(AppRouter.trophyRoomRoute);
        },
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                size: 18,
                color: amberAccent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.tr('games.trophy_room_title', fallback: 'Trophy Room'),
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                  Text(
                    context.tr(
                      'games.stars_badges_sub',
                      args: [stars.toString()],
                      fallback: '$stars Stars earned · View badges',
                    ),
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
