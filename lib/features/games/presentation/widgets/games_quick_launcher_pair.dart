import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/utils/games_intent_filter.dart';

/// Compact 2-up Clean Swiss Bento launcher row (~96dp tall) replacing
/// ~460dp of legacy stacked Daily Blitz + Arena Hub monoliths so Skill Worlds
/// appear cleanly above the fold on mobile.
class GamesQuickLauncherPair extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const GamesQuickLauncherPair({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final featured = GamesIntentFilter.resolveFeaturedRun();

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final singleColumn =
        MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;

    final blitzCard = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap: () {
        onHaptic();
        context.push(
          '${AppRouter.questSequenceRoute}?id=${Uri.encodeQueryComponent(featured.sequenceId)}',
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: indigoAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: Text(
                    context.tr(
                      'games.rounds_3_label',
                      fallback: featured.durationLabel,
                    ),
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: indigoAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(featured.titleKey, fallback: featured.titleFallback),
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            context.tr('games.daily_blitz_cta', fallback: 'Daily Blitz ›'),
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: indigoAccent,
            ),
          ),
        ],
      ),
    );

    final arenaCard = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap: () {
        onHaptic();
        context.push(AppRouter.arenaRoute);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: amberAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.sports_mma_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: indigoAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: tokens.surface, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: Text(
                    context.tr('games.arena_live_tag', fallback: '1v1 Live'),
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: amberAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('home.arena_duel_title', fallback: '1v1 Word Duel'),
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            context.tr('games.arena_enter_cta', fallback: 'Enter Arena ›'),
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: amberAccent,
            ),
          ),
        ],
      ),
    );

    if (singleColumn) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [blitzCard, const SizedBox(height: 10), arenaCard],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: blitzCard),
            const SizedBox(width: 10),
            Expanded(child: arenaCard),
          ],
        ),
      ),
    );
  }
}
