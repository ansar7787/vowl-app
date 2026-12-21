import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';

/// Round 2 Clean-White Swiss Bento workspace: centered context pill & prompt
/// above a 2-compartment sentence + replacement choices card.
class EggChallengeGlitchRound extends StatelessWidget {
  final GlitchZapRound round;
  final List<OrbReplacement> replacements;
  final String glitchBranch;
  final bool isZapped;
  final String? snappedWord;
  final ValueChanged<int> onTapSentenceToken;
  final ValueChanged<OrbReplacement> onTapReplacement;

  const EggChallengeGlitchRound({
    super.key,
    required this.round,
    required this.replacements,
    required this.glitchBranch,
    required this.isZapped,
    required this.snappedWord,
    required this.onTapSentenceToken,
    required this.onTapReplacement,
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
    final rose = tokens.error;

    final instructionText = glitchBranch == 'guided'
        ? context.tr(
            'egg_challenge.glitch_instruction_guided',
            fallback: round.instruction,
          )
        : context.tr(
            'egg_challenge.glitch_instruction_challenge',
            fallback: 'Tap the word that sounds off, then replace it.',
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: tokens.border),
            ),
            child: Text(
              '${round.speakerEmoji}  ${context.tr('egg_challenge.tag_${round.id}', fallback: round.promptTag)}',
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.labelMedium?.copyWith(
                color: indigo,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          instructionText,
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
                  children: List.generate(round.tokens.length, (i) {
                    final isTarget = i == round.glitchIndex;
                    final word = (isTarget && snappedWord != null)
                        ? snappedWord!
                        : round.tokens[i];
                    final showGuidedBorder =
                        isTarget && glitchBranch == 'guided' && !isZapped;

                    Color bg = tokens.bentoCompartment;
                    Color border = tokens.border;
                    if (isTarget && snappedWord != null) {
                      bg = emerald.withValues(alpha: 0.14);
                      border = emerald;
                    } else if (isTarget && isZapped) {
                      bg = amber.withValues(alpha: 0.14);
                      border = amber;
                    } else if (showGuidedBorder) {
                      bg = rose.withValues(alpha: 0.10);
                      border = rose;
                    }

                    return Material(
                      key: ValueKey('glitch_token_$i'),
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () => onTapSentenceToken(i),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: border,
                              width: isTarget && (showGuidedBorder || isZapped)
                                  ? 1.5
                                  : 1.0,
                            ),
                          ),
                          child: Text(
                            word,
                            style: textTheme.titleMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight:
                                  (showGuidedBorder || (isTarget && isZapped))
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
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
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: isZapped ? 1.0 : 0.45,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final orb in replacements)
                        _ReplacementWordChip(
                          key: ValueKey('orb_${orb.word}'),
                          word: orb.word,
                          isActiveStage: isZapped,
                          isSelected: snappedWord == orb.word,
                          indigo: indigo,
                          emerald: emerald,
                          onTap: () => onTapReplacement(orb),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReplacementWordChip extends StatelessWidget {
  final String word;
  final bool isActiveStage;
  final bool isSelected;
  final Color indigo;
  final Color emerald;
  final VoidCallback onTap;

  const _ReplacementWordChip({
    super.key,
    required this.word,
    required this.isActiveStage,
    required this.isSelected,
    required this.indigo,
    required this.emerald,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = isSelected ? emerald : tokens.surface;
    final border = isSelected
        ? emerald
        : (isActiveStage ? indigo : tokens.border);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: border,
              width: (isSelected || isActiveStage) ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            word,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: isSelected ? Colors.white : tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
