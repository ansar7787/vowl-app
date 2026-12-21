import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';

/// Round 3 Clean-White Swiss Bento workspace: centered situation pill & prompt
/// above a 2-compartment phrase-slots + word-bank tray card.
class EggChallengeRuneRound extends StatelessWidget {
  final RuneLockRound round;
  final List<String> scrambledChunks;
  final List<String> lockedChunks;
  final ValueChanged<String> onTapChunk;

  const EggChallengeRuneRound({
    super.key,
    required this.round,
    required this.scrambledChunks,
    required this.lockedChunks,
    required this.onTapChunk,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: amber.withValues(alpha: 0.25)),
            ),
            child: Text(
              '${round.situationEmoji}  ${context.tr('egg_challenge.situation_${round.id}', fallback: round.situationPrompt)}',
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.labelMedium?.copyWith(
                color: amber,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          context.tr(
            'egg_challenge.rune_instruction',
            fallback: 'Tap the words in natural order to complete the phrase.',
          ),
          textAlign: TextAlign.center,
          softWrap: true,
          style: textTheme.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 14),
        VowlBentoCard(
          borderRadius: 16,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(round.orderedChunks.length, (i) {
                    final filled = i < lockedChunks.length
                        ? lockedChunks[i]
                        : null;
                    return Container(
                      constraints: const BoxConstraints(minWidth: 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: filled != null
                            ? emerald.withValues(alpha: 0.14)
                            : tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: filled != null ? emerald : tokens.border,
                          width: filled != null ? 1.5 : 1.0,
                        ),
                      ),
                      child: Text(
                        filled ?? '${i + 1}',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: filled != null
                              ? tokens.textPrimary
                              : tokens.textTertiary,
                          fontWeight: FontWeight.w800,
                          fontFeatures: filled == null
                              ? const [FontFeature.tabularFigures()]
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Divider(height: 1, thickness: 1, color: tokens.border),
              Container(
                color: tokens.bentoCompartment,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final chunk in scrambledChunks)
                      if (!lockedChunks.contains(chunk))
                        Material(
                          key: ValueKey('rune_$chunk'),
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            onTap: () => onTapChunk(chunk),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: indigo, width: 1.5),
                              ),
                              child: Text(
                                chunk,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
