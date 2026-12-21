import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_echo_round.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_glitch_round.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_nudge_banner.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_progress_card.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_rune_round.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';

/// Stateless Clean-White Swiss Bento view shell for [EggChallengePage].
class EggChallengeBody extends StatelessWidget {
  final int roundIndex;
  final int crackStage;
  final bool eggReactionShake;
  final bool isLoaded;
  final String? nudgeMessage;
  final EchoBubblesRound echoRound;
  final List<BubbleChoice> shuffledBubbles;
  final Set<String> poppedBubbleIds;
  final String? wrongBubbleId;
  final bool isSpeaking;
  final bool showAudioCaption;
  final GlitchZapRound glitchRound;
  final List<OrbReplacement> shuffledOrbs;
  final String glitchBranch;
  final bool glitchZapped;
  final String? snappedOrbWord;
  final RuneLockRound runeRound;
  final List<String> scrambledRunes;
  final List<String> lockedRunes;
  final VoidCallback onOpenSkipSheet;
  final VoidCallback onReplayEchoAudio;
  final VoidCallback onShowEchoClue;
  final ValueChanged<BubbleChoice> onTapBubble;
  final ValueChanged<int> onTapSentenceToken;
  final ValueChanged<OrbReplacement> onTapReplacement;
  final ValueChanged<String> onTapRune;
  final VoidCallback onBack;

  const EggChallengeBody({
    super.key,
    required this.roundIndex,
    required this.crackStage,
    required this.eggReactionShake,
    required this.isLoaded,
    required this.nudgeMessage,
    required this.echoRound,
    required this.shuffledBubbles,
    required this.poppedBubbleIds,
    required this.wrongBubbleId,
    required this.isSpeaking,
    required this.showAudioCaption,
    required this.glitchRound,
    required this.shuffledOrbs,
    required this.glitchBranch,
    required this.glitchZapped,
    required this.snappedOrbWord,
    required this.runeRound,
    required this.scrambledRunes,
    required this.lockedRunes,
    required this.onOpenSkipSheet,
    required this.onReplayEchoAudio,
    required this.onShowEchoClue,
    required this.onTapBubble,
    required this.onTapSentenceToken,
    required this.onTapReplacement,
    required this.onTapRune,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onBack();
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: PreHomeStepHeader(
                        currentStep: 2,
                        trailing: Material(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: onOpenSkipSheet,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: 34,
                                minWidth: 48,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: tokens.border,
                                  width: 1.0,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                context.tr(
                                  'egg_challenge.skip_link',
                                  fallback: 'Pick level',
                                ),
                                style: textTheme.labelMedium?.copyWith(
                                  color: tokens.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 34).clamp(
                              0.0,
                              double.infinity,
                            ),
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  EggChallengeProgressCard(
                                    roundIndex: roundIndex,
                                    crackStage: crackStage,
                                    isShaking: eggReactionShake,
                                  ),
                                  const SizedBox(height: 18),
                                  if (!isLoaded)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 48,
                                      ),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    )
                                  else
                                    AnimatedSwitcher(
                                      duration: reduceMotion
                                          ? Duration.zero
                                          : const Duration(milliseconds: 220),
                                      child: KeyedSubtree(
                                        key: ValueKey<int>(roundIndex),
                                        child: _buildRoundContent(),
                                      ),
                                    ),
                                  const SizedBox(height: 14),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 44,
                                    ),
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration: reduceMotion
                                            ? Duration.zero
                                            : const Duration(milliseconds: 160),
                                        child: nudgeMessage != null
                                            ? EggChallengeNudgeBanner(
                                                key: ValueKey<String>(
                                                  nudgeMessage!,
                                                ),
                                                message: nudgeMessage!,
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoundContent() {
    if (roundIndex == 0) {
      return EggChallengeEchoRound(
        round: echoRound,
        choices: shuffledBubbles,
        poppedIds: poppedBubbleIds,
        wrongId: wrongBubbleId,
        isSpeaking: isSpeaking,
        showAudioCaption: showAudioCaption,
        onReplayAudio: onReplayEchoAudio,
        onShowClue: onShowEchoClue,
        onTapChoice: onTapBubble,
      );
    }
    if (roundIndex == 1) {
      return EggChallengeGlitchRound(
        round: glitchRound,
        replacements: shuffledOrbs,
        glitchBranch: glitchBranch,
        isZapped: glitchZapped,
        snappedWord: snappedOrbWord,
        onTapSentenceToken: onTapSentenceToken,
        onTapReplacement: onTapReplacement,
      );
    }
    return EggChallengeRuneRound(
      round: runeRound,
      scrambledChunks: scrambledRunes,
      lockedChunks: lockedRunes,
      onTapChunk: onTapRune,
    );
  }
}
