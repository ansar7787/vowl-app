import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_combo_header.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_fluency_ring.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_rush_pad.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/layout/elite_base_layout.dart';
import 'package:vowl/features/elite_mastery/presentation/mixins/elite_mastery_game_screen_mixin.dart';
import 'package:vowl/features/elite_mastery/presentation/themes/elite_level_theme.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_phase_shimmer.dart';

/// Mastery Phase screen for Accent Shadowing: "Live Fluency Ring Gauntlet".
///
/// Timed, voice-first performance trial inside [EliteBaseLayout] with native-pace
/// playback, radial live fluency meter, combo streak multiplier, and progressive
/// weak-word dimming at Level 4+.
class AccentShadowingScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;
  final AccentShadowingVoiceController? voiceController;

  const AccentShadowingScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.accentShadowing,
    this.voiceController,
  });

  @override
  State<AccentShadowingScreen> createState() => _AccentShadowingScreenState();
}

class _AccentShadowingScreenState extends State<AccentShadowingScreen>
    with
        GameScreenMixin<AccentShadowingScreen>,
        EliteMasteryGameScreenMixin<AccentShadowingScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  final ScrollController _scrollController = ScrollController();
  late final AccentShadowingVoiceController _voice;
  late final bool _ownsVoiceController;
  final ValueNotifier<int> _comboCount = ValueNotifier(0);
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _ownsVoiceController = widget.voiceController == null;
    _voice = widget.voiceController ?? AccentShadowingVoiceController();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initEliteMasteryGame();
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
  }

  @override
  void dispose() {
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    if (_ownsVoiceController) {
      _voice.dispose();
    }
    _comboCount.dispose();
    _shakeCount.dispose();
    _scrollController.dispose();
    disposeEliteMasteryGame();
    super.dispose();
  }

  @override
  void onMasteryLoadingReset() {
    _comboCount.value = 0;
    _voice.resetForNewPrompt();
  }

  @override
  void onQuestionReset() {
    _voice.resetForNewPrompt();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  void _handlePass() {
    if (isAnsweredNotifier.value) return;
    _comboCount.value++;
    submitCorrectAnswer();
  }

  void _handleFail(EliteMasteryQuest quest, String reason) {
    if (isAnsweredNotifier.value) return;
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    _comboCount.value = 0;
    _shakeCount.value++;
    submitWrongAnswer(quest: quest, userAnswer: reason);
  }

  void _handleContinue() {
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    // Do NOT clear isAnsweredNotifier manually here so GameScreenMixin.handleStateUpdate
    // detects isRetry / isNewQuestion accurately when EliteMasteryBloc emits.
    dispatchNextQuestion();
  }

  @override
  Widget build(BuildContext context) {
    final eliteTheme = EliteLevelTheme.of(
      context,
      widget.gameType.name,
      level: widget.level,
    );
    final isDark = eliteTheme.isDark;
    final theme = eliteTheme.source;

    return BlocConsumer<EliteMasteryBloc, EliteMasteryState>(
      listenWhen: eliteMasteryListenWhen,
      listener: onEliteMasteryStateChanged,
      builder: (context, state) {
        final bool isAnswered =
            (state is EliteMasteryLoaded && state.answerStatus.isAnswered) ||
            isAnsweredNotifier.value;
        final bool? isCorrect = state is EliteMasteryLoaded
            ? (state.answerStatus.asBoolOrNull ?? isCorrectNotifier.value)
            : isCorrectNotifier.value;
        final bool isFinalFailure =
            (state is EliteMasteryLoaded && state.isFinalFailure) ||
            (state is EliteMasteryLoaded && state.livesRemaining <= 0);

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
          ]),
          builder: (context, _) {
            return EliteBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              state: state,
              isAnswered: isAnswered,
              isCorrect: isCorrect,
              isFinalFailure: isFinalFailure,
              showConfetti: showConfettiNotifier.value,
              useScrolling: false,
              disablePadding: true,
              fullScreenContent: true,
              onPause: () {
                PhaseTtsHelper.stopAll(stopService: true);
                _voice.stopAllAudio();
                onGamePaused();
              },
              onResume: onGameResumed,
              onContinue: _handleContinue,
              onHint: () {},
              child: _buildBody(
                context,
                state,
                isDark,
                theme,
                isAnswered,
                isCorrect,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    EliteMasteryState state,
    bool isDark,
    ThemeResult theme,
    bool isAnswered,
    bool? isCorrect,
  ) {
    if (state is EliteMasteryLoaded) {
      if (state.quests.isEmpty) {
        return ElitePhaseShimmer(primaryColor: theme.primaryColor);
      }
      return _buildGauntlet(
        context,
        state,
        isDark,
        theme,
        isAnswered,
        isCorrect,
      );
    }
    if (state is EliteMasteryGameOver && state.quests.isNotEmpty) {
      return buildGameOverBackdrop(
        opacity: 0.45,
        child: _buildGauntlet(
          context,
          EliteMasteryLoaded(
            gameType: state.gameType,
            level: state.level,
            quests: state.quests,
            currentIndex: state.currentIndex,
            livesRemaining: 0,
          ),
          isDark,
          theme,
          isAnswered,
          isCorrect,
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildGauntlet(
    BuildContext context,
    EliteMasteryLoaded state,
    bool isDark,
    ThemeResult theme,
    bool isAnswered,
    bool? isCorrect,
  ) {
    final quest = state.currentQuest;
    final targetText = quest.text ?? quest.textToSpeak ?? quest.word ?? '';
    final words = (quest.sentences != null && quest.sentences!.isNotEmpty)
        ? quest.sentences!
        : targetText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final anchorIndices = (quest.correctOrder ?? const [0]).toSet();
    final variants = quest.options ?? const <String>[];
    final speedMultiplier = quest.speedMultiplier ?? 0.95;
    final dimWeakWords =
        widget.level >= 4 && !state.isHintVisible && !isAnswered;
    final isFinalPhrase =
        state.quests.length >= 2 &&
        state.currentIndex == state.quests.length - 1;
    final pureEarMode = isFinalPhrase && !state.isHintVisible && !isAnswered;

    return SingleChildScrollView(
      key: const Key('accent_shadowing_scroll_view'),
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Clearance for ElitePeekingMascot positioned at top-right of GameScaffold
          SizedBox(height: 54.h),

          if (quest.instruction.isNotEmpty) ...[
            Text(
              quest.instruction,
              key: const Key('accent_shadowing_instruction_banner'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate300 : AppColors.slate700,
              ),
            ),
            SizedBox(height: 10.h),
          ],

          // Timer + Combo Header
          ValueListenableBuilder<int>(
            valueListenable: _comboCount,
            builder: (context, combo, _) {
              return AccentShadowingComboHeader(
                timerKey: timerKey!,
                durationSeconds:
                    AccentShadowingEvaluator.resolveMasteryDurationSeconds(
                      widget.level,
                      words.length,
                    ),
                comboCount: combo,
                tierLabel: quest.difficultyTier ?? 'Natural Pace',
                primaryColor: theme.primaryColor,
                isDark: isDark,
                onTimeUp: () => _handleFail(quest, 'Time Up'),
              );
            },
          ),
          SizedBox(height: 12.h),

          // Fluency Ring Stage wrapped in ShakeableWrapper
          ValueListenableBuilder<int>(
            valueListenable: _shakeCount,
            builder: (context, shakes, child) {
              return ShakeableWrapper(
                shakeCount: shakes,
                offset: 4.0,
                duration: const Duration(milliseconds: 250),
                child: child!,
              );
            },
            child: ListenableBuilder(
              listenable: Listenable.merge([
                _voice.matchedWordIndices,
                _voice.fluencyScore,
                _voice.paceLabel,
                _voice.spokenText,
                _voice.isListening,
                _voice.isPlayingBack,
              ]),
              builder: (context, _) {
                return AccentShadowingFluencyRing(
                  words: words,
                  anchorIndices: anchorIndices,
                  matchedWordIndices: _voice.matchedWordIndices.value,
                  fluency: _voice.fluencyScore.value,
                  paceLabel: _voice.paceLabel.value,
                  intonationTone: quest.visualMetaphor ?? 'fall',
                  usageContext: quest.usageContext ?? '',
                  shadowingFocus: quest.shadowingFocus ?? '',
                  showFocus: state.isHintVisible || isAnswered,
                  hasAttempt: _voice.spokenText.value.trim().isNotEmpty,
                  dimWeakWords: dimWeakWords,
                  pureEarMode: pureEarMode,
                  isListening: _voice.isListening.value,
                  isPlayingAudio: _voice.isPlayingBack.value,
                  isAnswered: isAnswered,
                  isCorrect: isCorrect,
                  isDark: isDark,
                  primaryColor: theme.primaryColor,
                  onListenTap: () => _voice.playTts(
                    text: targetText,
                    speedMultiplier: speedMultiplier,
                    label: 'mastery',
                  ),
                );
              },
            ),
          ),

          if (state.isHintVisible) ...[
            SizedBox(height: 12.h),
            EliteHintCard(
              hintText: quest.hint,
              isVisible: true,
              onShowHint: () {},
              primaryColor: theme.primaryColor,
            ),
          ],
          SizedBox(height: 14.h),

          // Live Rush Voice Pad
          AccentShadowingRushPad(
            controller: _voice,
            targetWords: words,
            anchorIndices: anchorIndices,
            acceptedVariants: variants,
            speedMultiplier: speedMultiplier,
            targetWpm: AccentShadowingEvaluator.resolveTargetWpm(
              difficulty: quest.difficulty,
              level: widget.level,
            ),
            isDark: isDark,
            primaryColor: theme.primaryColor,
            isAnswered: isAnswered,
            onHearAndShadow: () => _voice.playThenShadow(
              text: targetText,
              speedMultiplier: speedMultiplier,
              targetWords: words,
              acceptedVariants: variants,
              anchorIndices: anchorIndices,
              requireAnchors: true,
              passThreshold: 0.74,
              targetWpm: AccentShadowingEvaluator.resolveTargetWpm(
                difficulty: quest.difficulty,
                level: widget.level,
              ),
              enforcePace: true,
              onPassed: _handlePass,
            ),
            onPassed: _handlePass,
            onNeedsPractice: () => _handleFail(quest, 'Needs Practice'),
          ),

          // Reserve bottom space when GameFeedbackCard slides in
          SizedBox(height: isAnswered ? 260.h : 24.h),
        ],
      ),
    );
  }
}
