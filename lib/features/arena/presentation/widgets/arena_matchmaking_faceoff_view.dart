import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/presentation/widgets/duel_illustration.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean Swiss Bento VS Face-Off & Countdown stage view for
/// [ArenaMatchmakingScreen].
class ArenaMatchmakingFaceOffView extends StatelessWidget {
  final ArenaDuelSession? session;
  final UserEntity user;
  final bool isCountdown;
  final int countdownNumber;

  const ArenaMatchmakingFaceOffView({
    super.key,
    required this.session,
    required this.user,
    required this.isCountdown,
    required this.countdownNumber,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final rivalName =
        session?.opponentName(user.id) ??
        context.tr('arena.default_challenger', fallback: 'Challenger');
    final rivalPhoto = session?.opponentPhotoUrl(user.id);
    final myName = session?.myName(user.id) ?? user.safeDisplayName;
    final myPhoto = session?.myPhotoUrl(user.id) ?? user.photoUrl;
    final isAiRival = session?.isGhostRival ?? false;

    final meAvatar = myPhoto != null && myPhoto.isNotEmpty
        ? CachedNetworkImageProvider(myPhoto, maxWidth: 256)
        : null;
    final rivalAvatar = rivalPhoto != null && rivalPhoto.isNotEmpty
        ? CachedNetworkImageProvider(rivalPhoto, maxWidth: 256)
        : null;

    final chips = [
      (LucideIcons.zap, context.tr('arena.round_chip_snap', fallback: 'R1 Snap'), AppColors.indigo500),
      (LucideIcons.keyboard, context.tr('arena.round_chip_type', fallback: 'R2 Type'), AppColors.emerald500),
      (LucideIcons.checkSquare, context.tr('arena.round_chip_judge', fallback: 'R3 Judge'), AppColors.blue500),
      (LucideIcons.puzzle, context.tr('arena.round_chip_build', fallback: 'R4 Build'), AppColors.violet500),
      (LucideIcons.target, context.tr('arena.round_chip_error', fallback: 'R5 Error'), AppColors.rose500),
      (LucideIcons.helpCircle, context.tr('arena.round_chip_mcq', fallback: 'R6 MCQ'), AppColors.teal500),
      (LucideIcons.award, context.tr('arena.round_chip_spell', fallback: 'R7 Spell'), AppColors.amber500),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: tokens.brandTint,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: brandAccent.withValues(alpha: 0.30)),
            ),
            child: Text(
              context.tr('arena.seven_round_match', fallback: '7-Round Match'),
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: brandAccent,
              ),
            ),
          ),
          const SizedBox(height: 16),
          RepaintBoundary(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 210),
              child: AspectRatio(
                aspectRatio: 360 / 320,
                child: DuelIllustration(
                  meAvatar: meAvatar,
                  opponentAvatar: rivalAvatar,
                  isOpponentAi: isAiRival,
                  searching: false,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  myName,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Text(
                  rivalName,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          VowlBentoCard(
            borderRadius: 14,
            backgroundColor: tokens.bentoCompartment,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final c in chips)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: c.$3.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: c.$3.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(c.$1, size: 10, color: c.$3),
                            const SizedBox(width: 3),
                            Text(
                              c.$2,
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: c.$3,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'arena.seven_rounds_difficulty',
                    fallback: '7 rounds · Easy to Hard',
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: brandAccent,
                  ),
                ),
              ],
            ),
          ),
          if (isCountdown) ...[
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                context.tr(
                  'arena.starting_in',
                  args: ['$countdownNumber'],
                  fallback: 'Starting in $countdownNumber...',
                ),
                key: ValueKey(countdownNumber),
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: brandAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
