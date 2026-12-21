import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/arena/presentation/bloc/arena_duel_state.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean Swiss Bento suspense view displayed after finishing all rounds while
/// the rival completes theirs. Preserves [ArenaDuelScreen] integration.
class ArenaWaitingView extends StatelessWidget {
  final ArenaDuelState state;
  final UserEntity user;
  final String rivalName;
  final String? rivalPhoto;
  final bool isDark;
  final bool isMidnight;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;

  const ArenaWaitingView({
    super.key,
    required this.state,
    required this.user,
    required this.rivalName,
    this.rivalPhoto,
    required this.isDark,
    required this.isMidnight,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;
    final goldAccent = context.isDark
        ? AppColors.amber400
        : AppColors.amber600;
    final isGhost = state.session?.isGhostRival == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.brandTint,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: brandAccent.withValues(alpha: 0.30)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.swords, size: 13, color: brandAccent),
                  const SizedBox(width: 6),
                  Text(
                    'Match Complete',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: brandAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Waiting for opponent',
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'All ${state.session?.challenges.length ?? 7} rounds submitted. Waiting for opponent to finish.',
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: 20),
          VowlBentoCard(
            borderRadius: 18,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _WaitingPlayerColumn(
                          name: user.safeDisplayName,
                          photoUrl: user.photoUrl,
                          isGhost: false,
                          scoreLabel: '${state.myScore} pts',
                          accentColor: tokens.success,
                          badgeBg: tokens.successContainer,
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.bentoCompartment,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'VS',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _WaitingPlayerColumn(
                          name: rivalName,
                          photoUrl: rivalPhoto,
                          isGhost: isGhost,
                          scoreLabel: '${state.rivalScore} pts',
                          accentColor: goldAccent,
                          badgeBg: tokens.rewardContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    backgroundColor: tokens.bentoCompartment,
                    valueColor: AlwaysStoppedAnimation<Color>(brandAccent),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Finishing up...',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          VowlBentoCard(
            borderRadius: 14,
            backgroundColor: tokens.bentoCompartment,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.clock, size: 16, color: goldAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Speed tiebreaker',
                        softWrap: true,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'If scores tie, the faster player wins.',
                        softWrap: true,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WaitingPlayerColumn extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final bool isGhost;
  final String scoreLabel;
  final Color accentColor;
  final Color badgeBg;

  const _WaitingPlayerColumn({
    required this.name,
    this.photoUrl,
    required this.isGhost,
    required this.scoreLabel,
    required this.accentColor,
    required this.badgeBg,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isGhost && (photoUrl == null || photoUrl!.isEmpty))
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens.bentoCompartment,
              border: Border.all(color: accentColor, width: 1.5),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/vowl_logo.webp',
                cacheWidth: 192,
                cacheHeight: 192,
                fit: BoxFit.cover,
              ),
            ),
          )
        else
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: badgeBg,
              border: Border.all(color: accentColor, width: 1.5),
              image: photoUrl != null && photoUrl!.isNotEmpty
                  ? DecorationImage(
                      image: CachedNetworkImageProvider(photoUrl!, maxWidth: 200),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: (photoUrl == null || photoUrl!.isEmpty)
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'P',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  )
                : null,
          ),
        const SizedBox(height: 8),
        Text(
          name,
          softWrap: true,
          textAlign: TextAlign.center,
          style: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            scoreLabel,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: accentColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
