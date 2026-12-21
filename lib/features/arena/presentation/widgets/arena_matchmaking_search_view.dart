import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/presentation/widgets/duel_illustration.dart';

/// Shared asset prewarming and searching status messages for
/// [ArenaMatchmakingScreen].
abstract final class ArenaMatchmakingAssets {
  static const List<({String key, String fallback})> statusMessages = [
    (key: 'arena.finding_opponent', fallback: 'Finding an opponent...'),
    (key: 'arena.matching_skill_levels', fallback: 'Matching skill levels...'),
    (key: 'arena.checking_live_players', fallback: 'Checking for live players...'),
    (key: 'arena.preparing_duel', fallback: 'Preparing duel...'),
  ];

  static const List<String> duelLayers = [
    'assets/illustrations/duel_base.svg',
    'assets/illustrations/duel_cardA.svg',
    'assets/illustrations/duel_cardB.svg',
    'assets/illustrations/duel_trophy.svg',
    'assets/illustrations/duel_vs.svg',
    'assets/illustrations/duel_bubbleA.svg',
    'assets/illustrations/duel_bubbleB.svg',
    'assets/illustrations/duel_timer.svg',
  ];

  static void prewarm() {
    for (final path in duelLayers) {
      VowlAssets.prewarmSvg(path);
    }
  }
}

/// Top Cancel + Stakes pill bar for [ArenaMatchmakingScreen].
class ArenaMatchmakingTopBar extends StatelessWidget {
  final bool showCancel;
  final VoidCallback onCancel;

  const ArenaMatchmakingTopBar({
    super.key,
    required this.showCancel,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goldAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Row(
      children: [
        if (showCancel)
          Semantics(
            button: true,
            label: 'Cancel',
            child: Material(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onCancel,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Icon(LucideIcons.x, size: 18, color: tokens.textPrimary),
                ),
              ),
            ),
          )
        else
          const SizedBox(width: 38),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.rewardContainer,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: goldAccent.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VowlCoinIcon(size: 13),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      context.tr('arena.matchmaking_stakes_banner', fallback: 'Entry 30 · Win 50 + 5 XP'),
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 38),
      ],
    );
  }
}

/// Clean Swiss Bento Searching radar stage rendered while matchmaking finds a rival.
class ArenaMatchmakingSearchingView extends StatelessWidget {
  final String? photoUrl;
  final String formattedTime;
  final int messageIndex;
  final String statusText;

  const ArenaMatchmakingSearchingView({
    super.key,
    this.photoUrl,
    required this.formattedTime,
    required this.messageIndex,
    required this.statusText,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final meAvatar = photoUrl != null && photoUrl!.isNotEmpty
        ? CachedNetworkImageProvider(photoUrl!, maxWidth: 256)
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RepaintBoundary(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 210),
            child: AspectRatio(
              aspectRatio: 360 / 320,
              child: DuelIllustration(meAvatar: meAvatar, searching: true),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          formattedTime,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: brandAccent,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Text(
            statusText,
            key: ValueKey(messageIndex),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
