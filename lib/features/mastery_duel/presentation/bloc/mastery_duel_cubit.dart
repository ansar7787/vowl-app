import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_state.dart';

/// Orchestrates an offline 1v1 Mastery Duel match (3-Lives Knockout + Speed Score).
class MasteryDuelCubit extends Cubit<MasteryDuelState> {
  static const int initialLives = 3;
  static const int baseRoundPoints = 10;
  static const int maxSpeedBonusPoints = 5;

  final MasteryDuelRepository _repository;
  final SoundService? _soundService;
  final HapticService? _hapticService;
  final NetworkInfo? _networkInfo;
  final Random _random;
  final Duration _roundDuration;
  final Duration _revealDuration;
  final Duration _introDuration;

  /// Isolated 120-FPS progress notifier (`1.0` -> `0.0`) so countdown ticks never rebuild cards.
  final ValueNotifier<double> roundProgressNotifier = ValueNotifier(1.0);

  Timer? _tickTimer;
  Timer? _botTimer;
  Timer? _advanceTimer;
  Timer? _introTimer;
  Timer? _introCountdownTimer;
  Timer? _firstBloodTimer;
  DateTime? _roundStartedAt;
  ({bool isCorrect, int delayMs})? _currentBotRoll;
  UserEntity? _activeUser;
  bool _isClosed = false;
  bool _hasTriggeredFirstBlood = false;
  int? _lastUrgencySecond;

  MasteryDuelCubit({
    required MasteryDuelRepository repository,
    SoundService? soundService,
    HapticService? hapticService,
    NetworkInfo? networkInfo,
    Random? random,
    Duration roundDuration = const Duration(seconds: 10),
    Duration revealDuration = const Duration(milliseconds: 850),
    Duration introDuration = const Duration(seconds: 3),
  }) : _repository = repository,
       _soundService = soundService,
       _hapticService = hapticService,
       _networkInfo = networkInfo,
       _random = random ?? Random(),
       _roundDuration = roundDuration,
       _revealDuration = revealDuration,
       _introDuration = introDuration,
       super(const MasteryDuelInitial());

  /// Transitions cleanly to an error state when preconditions fail before launch.
  void reportError(String message) {
    if (_isClosed) return;
    _cancelTimers();
    emit(MasteryDuelError(message));
  }

  /// Tracks consecutive wins in the current session to adapt Computer difficulty.
  int _sessionWinStreak = 0;
  bool _lostPreviousMatch = false;

  /// Loads completed-level questions and starts a duel session.
  Future<void> startDuel({
    required UserEntity user,
    required String categoryId,
    required String gameTitle,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
  }) async {
    _cancelTimers();
    _hasTriggeredFirstBlood = false;
    _lastUrgencySecond = null;
    _activeUser = user;
    emit(const MasteryDuelLoading());

    unawaited(_soundService?.precacheArenaSounds());
    unawaited(_soundService?.precacheEggSounds());

    final persistedStreak = await _repository.getWinStreak(user.id);
    if (persistedStreak > _sessionWinStreak) {
      _sessionWinStreak = persistedStreak;
    }

    final questions = await _repository.loadDuelQuestions(
      user: user,
      categoryId: categoryId,
      gameType: gameType,
      tier: tier,
      random: _random,
    );

    if (_isClosed) return;

    if (questions.length < MasteryDuelRepository.minQuestionsPerDuel) {
      emit(
        const MasteryDuelError(
          'Complete at least 1 level in this section to unlock Mastery Duel.',
        ),
      );
      return;
    }

    final maxLevel = questions.fold<int>(
      1,
      (prev, q) => q.level > prev ? q.level : prev,
    );
    final botProfile = MasteryDuelBotProfile.forLevel(
      maxLevel,
      winStreak: _sessionWinStreak,
      lostPreviousMatch: _lostPreviousMatch,
      random: _random,
    );

    final gameKey = gameType?.name ?? MasteryDuelRepository.mixGameKey;
    if (_introDuration > Duration.zero) {
      final startSecs = (_introDuration.inMilliseconds / 1000)
          .ceil()
          .clamp(1, 9);
      emit(
        MasteryDuelFaceOff(
          categoryId: categoryId,
          gameKey: gameKey,
          gameTitle: gameTitle,
          botProfile: botProfile,
          questions: questions,
          winStreak: _sessionWinStreak,
          countdownSeconds: startSecs,
        ),
      );
      unawaited(_soundService?.playArenaMatchFound());
      unawaited(_soundService?.playArenaCountdown());
      unawaited(_hapticService?.heavy());

      _introTimer = Timer(_introDuration, skipIntro);
      if (startSecs > 1) {
        _introCountdownTimer = Timer.periodic(const Duration(seconds: 1), (
          timer,
        ) {
          final current = state;
          if (_isClosed || current is! MasteryDuelFaceOff) {
            timer.cancel();
            return;
          }
          final next = current.countdownSeconds - 1;
          if (next <= 0) {
            timer.cancel();
            return;
          }
          emit(current.copyWith(countdownSeconds: next));
        });
      }
      return;
    }

    unawaited(_soundService?.playArenaMatchFound());
    _enterPlayingState(
      categoryId: categoryId,
      gameKey: gameKey,
      gameTitle: gameTitle,
      botProfile: botProfile,
      questions: questions,
    );
  }

  /// Skips the brief VS face-off intro and begins Round 1 immediately.
  void skipIntro() {
    final current = state;
    if (_isClosed || current is! MasteryDuelFaceOff) return;
    _introTimer?.cancel();
    _introTimer = null;
    _introCountdownTimer?.cancel();
    _introCountdownTimer = null;
    unawaited(_soundService?.playArenaStartGo());
    unawaited(_hapticService?.selection());
    _enterPlayingState(
      categoryId: current.categoryId,
      gameKey: current.gameKey,
      gameTitle: current.gameTitle,
      botProfile: current.botProfile,
      questions: current.questions,
    );
  }

  void _enterPlayingState({
    required String categoryId,
    required String gameKey,
    required String gameTitle,
    required MasteryDuelBotProfile botProfile,
    required List<MasteryDuelQuestion> questions,
  }) {
    emit(
      MasteryDuelPlaying(
        categoryId: categoryId,
        gameKey: gameKey,
        gameTitle: gameTitle,
        botProfile: botProfile,
        questions: questions,
        currentIndex: 0,
        playerScore: 0,
        botScore: 0,
        playerLives: initialLives,
        botLives: initialLives,
        playerStreak: 0,
        playerTotalTimeMs: 0,
        botTotalTimeMs: 0,
        playerSelectedOption: null,
        playerAnswered: false,
        playerTimedOut: false,
        botAnswered: false,
        botWasCorrect: null,
        roundRevealing: false,
        reviews: const [],
      ),
    );

    _beginCurrentRound();
  }

  void _beginCurrentRound() {
    _cancelTimers();
    final current = state;
    if (_isClosed || current is! MasteryDuelPlaying) return;

    _roundStartedAt = DateTime.now();
    _lastUrgencySecond = null;
    roundProgressNotifier.value = 1.0;

    final roll = current.botProfile.rollRoundDecision(_random);
    _currentBotRoll = roll;

    final clampedBotDelayMs = roll.delayMs.clamp(
      300,
      _roundDuration.inMilliseconds - 50,
    );
    _botTimer = Timer(Duration(milliseconds: clampedBotDelayMs), () {
      _applyLiveBotTick(roll.isCorrect, clampedBotDelayMs);
    });

    const tickInterval = Duration(milliseconds: 50);
    _tickTimer = Timer.periodic(tickInterval, (timer) {
      if (_isClosed || _roundStartedAt == null) {
        timer.cancel();
        return;
      }
      final elapsedMs = DateTime.now()
          .difference(_roundStartedAt!)
          .inMilliseconds;
      final totalMs = _roundDuration.inMilliseconds;
      final fraction = (1.0 - (elapsedMs / totalMs)).clamp(0.0, 1.0);
      roundProgressNotifier.value = fraction;

      final live = state;
      final remainingSecs = ((totalMs - elapsedMs) / 1000).ceil().clamp(0, 10);
      if (live is MasteryDuelPlaying &&
          !live.playerAnswered &&
          !live.roundRevealing &&
          remainingSecs >= 1 &&
          remainingSecs <= 3 &&
          _lastUrgencySecond != remainingSecs) {
        _lastUrgencySecond = remainingSecs;
        unawaited(_soundService?.playArenaTick());
        if (remainingSecs == 3) {
          unawaited(_hapticService?.warning());
        } else {
          unawaited(_hapticService?.light());
        }
      }

      if (elapsedMs >= totalMs) {
        timer.cancel();
        _handleRoundTimeout();
      }
    });
  }

  void _applyLiveBotTick(bool isCorrect, int elapsedMs) {
    final current = state;
    if (_isClosed ||
        current is! MasteryDuelPlaying ||
        current.botAnswered ||
        current.roundRevealing) {
      return;
    }

    final botPoints = isCorrect
        ? _computePoints(elapsedMs, _roundDuration.inMilliseconds)
        : 0;
    final nextBotLives = isCorrect
        ? current.botLives
        : (current.botLives - 1).clamp(0, initialLives);

    emit(
      current.copyWith(
        botScore: current.botScore + botPoints,
        botLives: nextBotLives,
        botTotalTimeMs: current.botTotalTimeMs + elapsedMs,
        botAnswered: true,
        botWasCorrect: () => isCorrect,
      ),
    );
  }

  /// Submits the player's chosen option index for the current round.
  Future<void> submitAnswer(int optionIndex) async {
    final current = state;
    if (_isClosed ||
        current is! MasteryDuelPlaying ||
        current.playerAnswered ||
        current.roundRevealing) {
      return;
    }

    _tickTimer?.cancel();
    _botTimer?.cancel();

    final elapsedMs = _roundStartedAt != null
        ? DateTime.now()
              .difference(_roundStartedAt!)
              .inMilliseconds
              .clamp(1, _roundDuration.inMilliseconds)
        : _roundDuration.inMilliseconds;

    final question = current.currentQuestion;
    final isCorrect = optionIndex == question.correctIndex;

    await _resolveRound(
      current: current,
      selectedIndex: optionIndex,
      didTimeout: false,
      isPlayerCorrect: isCorrect,
      playerElapsedMs: elapsedMs,
    );
  }

  void _handleRoundTimeout() {
    final current = state;
    if (_isClosed ||
        current is! MasteryDuelPlaying ||
        current.playerAnswered ||
        current.roundRevealing) {
      return;
    }
    _botTimer?.cancel();
    unawaited(
      _resolveRound(
        current: current,
        selectedIndex: null,
        didTimeout: true,
        isPlayerCorrect: false,
        playerElapsedMs: _roundDuration.inMilliseconds,
      ),
    );
  }

  Future<void> _resolveRound({
    required MasteryDuelPlaying current,
    required int? selectedIndex,
    required bool didTimeout,
    required bool isPlayerCorrect,
    required int playerElapsedMs,
  }) async {
    final totalMs = _roundDuration.inMilliseconds;
    final nextStreak = isPlayerCorrect ? current.playerStreak + 1 : 0;
    final playerGain = isPlayerCorrect
        ? _computePoints(playerElapsedMs, totalMs)
        : 0;
    final nextPlayerLives = isPlayerCorrect
        ? current.playerLives
        : (current.playerLives - 1).clamp(0, initialLives);

    if (isPlayerCorrect) {
      unawaited(_soundService?.playCorrect(comboStep: nextStreak.clamp(1, 4)));
      unawaited(_hapticService?.success());
      if (!_hasTriggeredFirstBlood) {
        _hasTriggeredFirstBlood = true;
        _firstBloodTimer?.cancel();
        _firstBloodTimer = Timer(const Duration(milliseconds: 280), () {
          if (_isClosed) return;
          unawaited(_soundService?.playArenaFirstBlood());
        });
      }
    } else {
      unawaited(_soundService?.playWrong());
      unawaited(_hapticService?.error());
    }

    // Resolve bot if it hasn't fired yet so fast players aren't artificially stalled.
    var nextBotScore = current.botScore;
    var nextBotLives = current.botLives;
    var nextBotTime = current.botTotalTimeMs;
    var botWasCorrect = current.botWasCorrect;

    if (!current.botAnswered) {
      final roll =
          _currentBotRoll ?? current.botProfile.rollRoundDecision(_random);
      botWasCorrect = roll.isCorrect;
      final botElapsed = roll.delayMs.clamp(250, totalMs);
      nextBotTime += botElapsed;
      if (roll.isCorrect) {
        nextBotScore += _computePoints(botElapsed, totalMs);
      } else {
        nextBotLives = (nextBotLives - 1).clamp(0, initialLives);
      }
    }

    final review = MasteryDuelAnswerReview(
      question: current.currentQuestion,
      selectedIndex: selectedIndex,
      didTimeout: didTimeout,
      isCorrect: isPlayerCorrect,
    );

    final updatedState = current.copyWith(
      playerScore: current.playerScore + playerGain,
      botScore: nextBotScore,
      playerLives: nextPlayerLives,
      botLives: nextBotLives,
      playerStreak: nextStreak,
      playerTotalTimeMs: current.playerTotalTimeMs + playerElapsedMs,
      botTotalTimeMs: nextBotTime,
      playerSelectedOption: () => selectedIndex,
      playerAnswered: true,
      playerTimedOut: didTimeout,
      botAnswered: true,
      botWasCorrect: () => botWasCorrect,
      roundRevealing: true,
      reviews: [...current.reviews, review],
    );

    emit(updatedState);

    _advanceTimer = Timer(_revealDuration, () {
      if (_isClosed) return;
      final isKo =
          updatedState.playerLives <= 0 || updatedState.botLives <= 0;
      final isLastRound =
          updatedState.currentIndex >= updatedState.questions.length - 1;
      if (isKo || isLastRound) {
        unawaited(_finishMatch(updatedState, isKnockout: isKo));
      } else {
        emit(
          updatedState.copyWith(
            currentIndex: updatedState.currentIndex + 1,
            playerSelectedOption: () => null,
            playerAnswered: false,
            playerTimedOut: false,
            botAnswered: false,
            botWasCorrect: () => null,
            roundRevealing: false,
          ),
        );
        _beginCurrentRound();
      }
    });
  }

  Future<void> _finishMatch(
    MasteryDuelPlaying finalPlayState, {
    required bool isKnockout,
  }) async {
    _cancelTimers();
    if (_isClosed) return;

    final outcome = _resolveOutcome(finalPlayState, isKnockout: isKnockout);
    if (outcome == MasteryDuelOutcome.win) {
      _sessionWinStreak++;
      _lostPreviousMatch = false;
    } else {
      _sessionWinStreak = 0;
      _lostPreviousMatch = true;
    }

    final rawResult = MasteryDuelResult(
      categoryId: finalPlayState.categoryId,
      gameKey: finalPlayState.gameKey,
      outcome: outcome,
      isKnockout: isKnockout,
      playerScore: finalPlayState.playerScore,
      botScore: finalPlayState.botScore,
      playerLives: finalPlayState.playerLives,
      botLives: finalPlayState.botLives,
      playerTotalTimeMs: finalPlayState.playerTotalTimeMs,
      botTotalTimeMs: finalPlayState.botTotalTimeMs,
      coinsAwarded: 0,
      coinsQueued: 0,
      dailyCapReached: false,
      isNewBest: false,
      earnedCrown: false,
      reviews: finalPlayState.reviews,
    );

    final bool onlineNow;
    if (_networkInfo != null) {
      onlineNow = await _networkInfo.isConnected;
    } else {
      onlineNow = false;
    }

    final user = _activeUser;
    final persistedResult = user != null
        ? await _repository.recordMatchResult(
            user: user,
            rawResult: rawResult,
            canCreditCoinsOnlineNow: onlineNow,
          )
        : rawResult;

    if (_isClosed) return;

    emit(
      MasteryDuelFinished(
        result: persistedResult,
        botProfile: finalPlayState.botProfile,
        gameTitle: finalPlayState.gameTitle,
      ),
    );
  }

  MasteryDuelOutcome _resolveOutcome(
    MasteryDuelPlaying s, {
    required bool isKnockout,
  }) {
    if (isKnockout) {
      if (s.botLives <= 0 && s.playerLives > 0) {
        return MasteryDuelOutcome.win;
      }
      if (s.playerLives <= 0 && s.botLives > 0) {
        return MasteryDuelOutcome.loss;
      }
    }

    if (s.playerScore > s.botScore) return MasteryDuelOutcome.win;
    if (s.playerScore < s.botScore) return MasteryDuelOutcome.loss;

    if (s.playerLives > s.botLives) return MasteryDuelOutcome.win;
    if (s.playerLives < s.botLives) return MasteryDuelOutcome.loss;

    if (s.playerTotalTimeMs < s.botTotalTimeMs) return MasteryDuelOutcome.win;
    if (s.playerTotalTimeMs > s.botTotalTimeMs) return MasteryDuelOutcome.loss;

    // Never return a draw: deterministic final tie-breaker by accuracy & score > 0.
    final playerCorrectCount = s.reviews.where((r) => r.isCorrect).length;
    if (playerCorrectCount > (s.reviews.length / 2)) {
      return MasteryDuelOutcome.win;
    }
    return s.playerScore > 0 && playerCorrectCount >= 1
        ? MasteryDuelOutcome.win
        : MasteryDuelOutcome.loss;
  }

  int _computePoints(int elapsedMs, int totalMs) {
    final ratioRemaining = (1.0 - (elapsedMs / totalMs)).clamp(0.0, 1.0);
    final speedBonus = (ratioRemaining * maxSpeedBonusPoints).round();
    return baseRoundPoints + speedBonus;
  }

  void _cancelTimers() {
    _introTimer?.cancel();
    _introTimer = null;
    _introCountdownTimer?.cancel();
    _introCountdownTimer = null;
    _firstBloodTimer?.cancel();
    _firstBloodTimer = null;
    _tickTimer?.cancel();
    _tickTimer = null;
    _botTimer?.cancel();
    _botTimer = null;
    _advanceTimer?.cancel();
    _advanceTimer = null;
  }

  @override
  Future<void> close() {
    _isClosed = true;
    _cancelTimers();
    roundProgressNotifier.dispose();
    return super.close();
  }
}
