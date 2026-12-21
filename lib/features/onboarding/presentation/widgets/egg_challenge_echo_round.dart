import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';

/// Round 1 Clean-White Swiss Bento workspace: centered prompt above a
/// 2-compartment card (Audio player top + Word choices tray bottom).
class EggChallengeEchoRound extends StatelessWidget {
  final EchoBubblesRound round;
  final List<BubbleChoice> choices;
  final Set<String> poppedIds;
  final String? wrongId;
  final bool isSpeaking;
  final bool showAudioCaption;
  final VoidCallback onReplayAudio;
  final VoidCallback onShowClue;
  final ValueChanged<BubbleChoice> onTapChoice;

  const EggChallengeEchoRound({
    super.key,
    required this.round,
    required this.choices,
    required this.poppedIds,
    required this.wrongId,
    required this.isSpeaking,
    required this.showAudioCaption,
    required this.onReplayAudio,
    required this.onShowClue,
    required this.onTapChoice,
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
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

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
              '🎧  ${context.tr('egg_challenge.echo_tag', fallback: 'Audio Match')}',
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
          context.tr('egg_challenge.echo_prompt', fallback: round.promptLabel),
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
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: context.tr(
                        'egg_challenge.tap_to_replay',
                        fallback: 'Tap to replay voice',
                      ),
                      child: Material(
                        color: indigo,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onReplayAudio,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              isSpeaking
                                  ? Icons.graphic_eq_rounded
                                  : Icons.volume_up_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: showAudioCaption
                          ? Text(
                              '"${round.captionHint}"',
                              softWrap: true,
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  context.tr(
                                    'egg_challenge.tap_to_replay',
                                    fallback: 'Tap to replay voice',
                                  ),
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: tokens.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextButton(
                                  onPressed: onShowClue,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: const Size(0, 34),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    context.tr(
                                      'egg_challenge.cant_listen',
                                      fallback: "Can't listen? Show clue",
                                    ),
                                    style: textTheme.labelMedium?.copyWith(
                                      color: indigo,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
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
                    for (final choice in choices)
                      _buildChoiceTile(
                        context: context,
                        choice: choice,
                        isPopped: poppedIds.contains(choice.id),
                        isWrong: wrongId == choice.id,
                        emerald: emerald,
                        amber: amber,
                        reduceMotion: reduceMotion,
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

  Widget _buildChoiceTile({
    required BuildContext context,
    required BubbleChoice choice,
    required bool isPopped,
    required bool isWrong,
    required Color emerald,
    required Color amber,
    required bool reduceMotion,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final bg = isPopped
        ? emerald
        : (isWrong ? amber.withValues(alpha: 0.14) : tokens.surface);
    final border = isPopped ? emerald : (isWrong ? amber : tokens.border);

    return Semantics(
      key: ValueKey('bubble_${choice.id}'),
      button: true,
      selected: isPopped,
      label: choice.label,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => onTapChoice(choice),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border, width: isPopped ? 1.5 : 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(choice.emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    choice.label,
                    softWrap: true,
                    style: textTheme.bodyMedium?.copyWith(
                      color: isPopped ? Colors.white : tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isPopped) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
