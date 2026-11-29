import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/bloc/game_state_base.dart';
import 'package:vowl/core/presentation/widgets/game_dialog_helper.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_error_notifier.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/locale_service.dart';

import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/presentation/models/game_scaffold_config.dart';
import 'package:vowl/core/presentation/widgets/game_scaffold.dart';
import 'package:vowl/core/presentation/layout/game_briefing_scope.dart';

/// Levels on which the briefing overlay is shown automatically.
/// Empty set: briefing overlay is NEVER shown automatically to prevent
/// unwanted gameplay interruptions and timer desync. It is 100% on-demand via the (i) button.
const Set<int> _kBriefingLevels = {};

/// Lives count that must remain for the TTS nudge to trigger.
const int _kLastLifeThreshold = 1;

/// Lives count the player must drop FROM to trigger the nudge.
const int _kNudgeTriggerLives = 2;

/// Delay before TTS nudge fires — lets sound effects settle first.
const Duration _kNudgeDelay = Duration(milliseconds: 600);

typedef GameStateMapper<S> = GameStateBase Function(S state);
typedef HeaderBuilder<S> =
    Widget Function(BuildContext context, S state, double progress, int lives);
typedef FeedbackBuilder<S> = Widget Function(BuildContext context, S state);
typedef MascotBuilder<S> =
    Widget Function(BuildContext context, S state, int lives);
typedef ErrorRetryCallback = VoidCallback;

/// Base layout providing reactive headers, briefing overlays, audio triggers,
/// and life-depletion alerts across game activities.
class GameBaseLayout<B extends StateStreamableSource<S>, S>
    extends StatefulWidget {
  final GameScaffoldConfig config;
  final GameStateMapper<S> stateMapper;

  // UI Builders
  final HeaderBuilder<S> headerBuilder;
  final FeedbackBuilder<S>? feedbackBuilder;
  final MascotBuilder<S>? mascotBuilder;
  final Widget? backgroundOverlay;
  final ErrorRetryCallback onRetry;
  final VoidCallback onRestoreLife;

  const GameBaseLayout({
    super.key,
    required this.config,
    required this.stateMapper,
    required this.headerBuilder,
    this.feedbackBuilder,
    this.mascotBuilder,
    this.backgroundOverlay,
    required this.onRetry,
    required this.onRestoreLife,
  });

  @override
  State<GameBaseLayout<B, S>> createState() => _GameBaseLayoutState<B, S>();
}

class _GameBaseLayoutState<B extends StateStreamableSource<S>, S>
    extends State<GameBaseLayout<B, S>> {
  late final TtsService _ttsService;
  late final SoundService _soundService;
  late final HapticService _hapticService;

  bool _hasSpokenNudge = false;
  int _lastLives = 3; // Start with 3 lives assumption
  bool _showBriefing = false;

  late final ValueNotifier<int> _stateHash = ValueNotifier(0);

  Timer? _nudgeTimer;
  int _lastIndex = -1;
  VoidCallback? _ttsErrorListener;

  void _updateState() {
    if (mounted) _stateHash.value++;
  }

  @override
  void initState() {
    super.initState();
    _ttsService = di.sl<TtsService>();
    _soundService = di.sl<SoundService>();
    _hapticService = di.sl<HapticService>();
    _showBriefing = _kBriefingLevels.contains(widget.config.level);
    if (_showBriefing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.config.onBriefingShow?.call();
      });
    }

    _ttsErrorListener = () {
      final error = TtsErrorNotifier.instance.errorNotifier.value;
      if (error != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          CustomSnackBar.show(
            context: context,
            message: error.userMessage,
            type: error.type == TtsErrorType.noEngine
                ? CustomSnackBarType.warning
                : CustomSnackBarType.error,
          );
          TtsErrorNotifier.instance.clear();
        });
      }
    };
    TtsErrorNotifier.instance.errorNotifier.addListener(_ttsErrorListener!);
  }

  @override
  void didUpdateWidget(covariant GameBaseLayout<B, S> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateState();
  }

  @override
  void dispose() {
    if (_ttsErrorListener != null) {
      TtsErrorNotifier.instance.errorNotifier.removeListener(
        _ttsErrorListener!,
      );
    }
    _stateHash.dispose();
    _nudgeTimer?.cancel();
    _ttsService.stop();
    _soundService.stopAudio();
    super.dispose();
  }

  void _handleLastLifeNudge() {
    if (_hasSpokenNudge) return;
    _hasSpokenNudge = true;
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(_kNudgeDelay, () {
      if (!mounted) return;
      _ttsService.speak(
        context.tr(
          'games.life_nudge',
          fallback: 'Focus! Use a hint if you need help saving your last life.',
        ),
      );
      _hapticService.warning();
    });
  }

  void _onStateChange(BuildContext ctx, S state) {
    final baseState = widget.stateMapper(state);

    if (baseState is GameOverState) {
      _nudgeTimer?.cancel();
      _ttsService.stop();
      _soundService.stopTts();
      GameDialogHelper.showGameOver(ctx, onRestore: widget.onRestoreLife);
      return;
    }

    if (baseState is! GameLoadedState) return;

    if (_lastIndex != -1 && baseState.currentIndex != _lastIndex) {
      _nudgeTimer?.cancel();
      _ttsService.stop();
      _soundService.stopTts();
    }
    _lastIndex = baseState.currentIndex;

    final justDroppedToLastLife =
        _lastLives == _kNudgeTriggerLives &&
        baseState.livesRemaining == _kLastLifeThreshold;

    if (justDroppedToLastLife) _handleLastLifeNudge();
    _lastLives = baseState.livesRemaining;
  }

  void _onExitPressed(BuildContext ctx) {
    _ttsService.stop();
    _soundService.stopTts();
    final isPhased = QuestRegistry.isPhasedGame(widget.config.gameType.name);
    GameDialogHelper.showExitConfirmation(
      ctx,
      title: isPhased ? 'QUIT MASTERY?' : null,
      description: isPhased
          ? 'Your Learn and Practice progress are safe! This mastery round will end without saving your score.'
          : null,
      continueButtonText: isPhased ? 'KEEP PLAYING' : null,
      onQuit: () => Navigator.of(ctx).pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<B, S>(
      listenWhen: (prev, curr) {
        final prevBase = widget.stateMapper(prev);
        final currBase = widget.stateMapper(curr);

        if (currBase is GameOverState && prevBase is! GameOverState) {
          return true;
        }
        if (currBase is! GameLoadedState) return false;
        if (prevBase is! GameLoadedState) return true;
        return prevBase.livesRemaining != currBase.livesRemaining ||
            prevBase.currentIndex != currBase.currentIndex;
      },
      listener: _onStateChange,
      child: BlocBuilder<B, S>(
        buildWhen: (prev, curr) {
          final prevBase = widget.stateMapper(prev);
          final currBase = widget.stateMapper(curr);

          if (prevBase.runtimeType != currBase.runtimeType) return true;
          if (currBase is GameLoadedState && prevBase is GameLoadedState) {
            return prevBase.currentIndex != currBase.currentIndex ||
                prevBase.livesRemaining != currBase.livesRemaining ||
                prevBase.lastAnswerCorrect != currBase.lastAnswerCorrect ||
                prevBase.hintUsed != currBase.hintUsed ||
                prevBase.isFinalFailure != currBase.isFinalFailure;
          }
          return true;
        },
        builder: (context, state) {
          final baseState = widget.stateMapper(state);
          final isComplete = baseState is GameCompleteState;
          final isGameOver = baseState is GameOverState;
          final canDirectlyPop = isComplete || isGameOver;

          return PopScope(
            canPop: canDirectlyPop,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && !isGameOver) {
                if (_showBriefing) {
                  widget.config.onBriefingDismiss?.call();
                  _showBriefing = false;
                  _updateState();
                  return;
                }
                _onExitPressed(context);
              }
            },
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.of(
                  context,
                ).textScaler.clamp(minScaleFactor: 0.8, maxScaleFactor: 1.5),
              ),
              child: ValueListenableBuilder<int>(
                valueListenable: _stateHash,
                builder: (context, _, child) {
                  void triggerBriefing() {
                    FocusManager.instance.primaryFocus?.unfocus();
                    _ttsService.stop();
                    _soundService.stopTts();
                    _soundService.stopAudio();
                    widget.config.onBriefingShow?.call();
                    _showBriefing = true;
                    _updateState();
                  }

                  return GameBriefingScope(
                    showBriefing: triggerBriefing,
                    isBriefingOpen: _showBriefing,
                    child: GameScaffold<S>(
                      state: state,
                      baseState: baseState,
                      config: widget.config,
                      headerBuilder: widget.headerBuilder,
                      feedbackBuilder: widget.feedbackBuilder,
                      mascotBuilder: widget.mascotBuilder,
                      backgroundOverlay: widget.backgroundOverlay,
                      showBriefing:
                          _showBriefing &&
                          !isComplete &&
                          baseState is! GameOverState,
                      onBriefingDismiss: () {
                        widget.config.onBriefingDismiss?.call();
                        _showBriefing = false;
                        _updateState();
                      },
                      onBriefingShow: triggerBriefing,
                      onExitPressed: () => _onExitPressed(context),
                      onRetry: widget.onRetry,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
