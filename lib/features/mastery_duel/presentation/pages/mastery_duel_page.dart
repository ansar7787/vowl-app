import 'dart:async';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/game_dialog_helper.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/progressive_egg_widget.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_cubit.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_state.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_hud.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_result_dialog.dart';

enum _PostMatchPhase { none, shaking, burst, result }

/// Full-screen offline 1v1 Mastery Duel screen (3-Lives Knockout + Speed Score).
class MasteryDuelPage extends StatefulWidget {
  final String categoryId;
  final String gameTitle;
  final GameSubtype? gameType;
  final MasteryDuelTier? tier;
  final MasteryDuelCubit? cubitOverride;
  final bool skipPostMatchHatch;

  const MasteryDuelPage({
    super.key,
    required this.categoryId,
    required this.gameTitle,
    this.gameType,
    this.tier,
    this.cubitOverride,
    this.skipPostMatchHatch = false,
  });

  @override
  State<MasteryDuelPage> createState() => _MasteryDuelPageState();
}

class _MasteryDuelPageState extends State<MasteryDuelPage> {
  late final MasteryDuelCubit _cubit;
  late final bool _ownsCubit;
  late final ConfettiController _confettiController;
  int _lastSpokenQuestionIndex = -1;
  bool _watchedRewardedAdThisMatch = false;

  _PostMatchPhase _postMatchPhase = _PostMatchPhase.none;
  Timer? _hatchMidTimer;
  Timer? _hatchPeakTimer;
  Timer? _hatchBurstTimer;
  Timer? _hatchResultTimer;
  MasteryDuelFinished? _finishedSnapshot;
  bool _hasPlayedOutcomeAudio = false;

  @override
  void initState() {
    super.initState();
    _ownsCubit = widget.cubitOverride == null;
    _cubit = widget.cubitOverride ?? di.sl<MasteryDuelCubit>();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );

    if (widget.cubitOverride == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final user = _resolveUser(context);
        if (user != null) {
          _precacheBuddies(user);
          unawaited(
            _cubit.startDuel(
              user: user,
              categoryId: widget.categoryId,
              gameTitle: widget.gameTitle,
              gameType: widget.gameType,
              tier: widget.tier,
            ),
          );
        } else {
          _cubit.reportError(
            context.tr(
              'mastery_duel.sign_in_required',
              fallback: 'Please sign in to start Mastery Duel.',
            ),
          );
        }
      });
    }
  }

  void _precacheBuddies(UserEntity user) {
    final buddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final equipped = user.effectiveEquippedAccessories;
    for (final emotion in const ['neutral', 'happy', 'sad', 'thinking', 'worried']) {
      unawaited(
        BuddyAvatar.precache(
          buddyKey,
          emotion: emotion,
          equipped: equipped,
        ).catchError((_) {}),
      );
    }
    unawaited(OpponentBuddy.precache().catchError((_) {}));
  }

  UserEntity? _resolveUser(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.user;
    } catch (_) {
      return null;
    }
  }

  void _triggerSound(Future<void> Function(SoundService sound) action) {
    try {
      if (di.sl.isRegistered<SoundService>()) {
        unawaited(action(di.sl<SoundService>()));
      }
    } catch (_) {}
  }

  void _stopTts() {
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().stop());
    }
  }

  void _speakPrompt(String text) {
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().speak(text));
    }
  }

  void _cancelHatchTimers() {
    _hatchMidTimer?.cancel();
    _hatchMidTimer = null;
    _hatchPeakTimer?.cancel();
    _hatchPeakTimer = null;
    _hatchBurstTimer?.cancel();
    _hatchBurstTimer = null;
    _hatchResultTimer?.cancel();
    _hatchResultTimer = null;
  }

  void _beginPostMatchSequence(MasteryDuelFinished finished) {
    _cancelHatchTimers();
    _finishedSnapshot = finished;
    _hasPlayedOutcomeAudio = false;
    final isWin = finished.result.outcome != MasteryDuelOutcome.loss;

    if (widget.skipPostMatchHatch || VowlMotion.shouldReduceMotion(context)) {
      setState(() => _postMatchPhase = _PostMatchPhase.result);
      _playOutcomeResultAudio(finished);
      if (isWin && !VowlMotion.shouldReduceMotion(context)) {
        _confettiController.play();
      }
      return;
    }

    setState(() => _postMatchPhase = _PostMatchPhase.shaking);
    _triggerSound((s) => s.playEggHatchBuildup());
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }

    _hatchMidTimer = Timer(const Duration(milliseconds: 520), () {
      if (!mounted || _postMatchPhase != _PostMatchPhase.shaking) return;
      if (di.sl.isRegistered<HapticService>()) {
        try {
          di.sl<HapticService>().rhythmicTick();
        } catch (_) {}
      }
    });

    final shakeDurationMs = isWin ? 1400 : 1050;
    if (isWin) {
      _hatchPeakTimer = Timer(const Duration(milliseconds: 960), () {
        if (!mounted || _postMatchPhase != _PostMatchPhase.shaking) return;
        if (di.sl.isRegistered<HapticService>()) {
          try {
            di.sl<HapticService>().heavy();
          } catch (_) {}
        }
      });
    }

    _hatchBurstTimer = Timer(Duration(milliseconds: shakeDurationMs), () {
      if (!mounted || _postMatchPhase != _PostMatchPhase.shaking) return;
      setState(() => _postMatchPhase = _PostMatchPhase.burst);
      _triggerSound((s) => s.playEggHatchBurst());
      if (di.sl.isRegistered<HapticService>()) {
        try {
          if (isWin) {
            di.sl<HapticService>().success();
          } else {
            di.sl<HapticService>().light();
          }
        } catch (_) {}
      }
      if (isWin && !VowlMotion.shouldReduceMotion(context)) {
        _confettiController.play();
      }

      _hatchResultTimer = Timer(const Duration(milliseconds: 1450), () {
        if (!mounted || _postMatchPhase != _PostMatchPhase.burst) return;
        setState(() => _postMatchPhase = _PostMatchPhase.result);
        _playOutcomeResultAudio(finished);
      });
    });
  }

  void _skipPostMatchHatch() {
    final finished = _finishedSnapshot;
    if (finished == null || _postMatchPhase == _PostMatchPhase.result) return;
    _cancelHatchTimers();
    final isWin = finished.result.outcome != MasteryDuelOutcome.loss;
    if (isWin && !VowlMotion.shouldReduceMotion(context)) {
      _confettiController.play();
    }
    setState(() => _postMatchPhase = _PostMatchPhase.result);
    _playOutcomeResultAudio(finished);
  }

  void _playOutcomeResultAudio(MasteryDuelFinished finished) {
    if (_hasPlayedOutcomeAudio) return;
    _hasPlayedOutcomeAudio = true;
    final isWin = finished.result.outcome != MasteryDuelOutcome.loss;
    _triggerSound((s) => isWin ? s.playArenaVictory() : s.playArenaDefeat());
    if (finished.result.coinsAwarded > 0) {
      _triggerSound((s) => s.playCoinTally());
    }
  }

  void _confirmQuit(BuildContext context) {
    GameDialogHelper.showExitConfirmation(
      context,
      title: context.tr('mastery_duel.leave_match', fallback: 'Leave Match?'),
      description: context.tr(
        'mastery_duel.leave_match_desc',
        fallback:
            'No coins are charged for this match. End now and return to the list?',
      ),
      continueButtonText: context.tr(
        'mastery_duel.keep_playing',
        fallback: 'Keep Playing',
      ),
      onQuit: () {
        Navigator.of(context).pop(false);
      },
    );
  }

  void _finishAndExit(BuildContext context) {
    final isPrem = _resolveUser(context)?.isPremium ?? false;
    if (!isPrem && di.sl.isRegistered<AdService>()) {
      final adService = di.sl<AdService>();
      adService.recordLevelCompletion();
      if (!_watchedRewardedAdThisMatch) {
        adService.showInterstitialAd(
          isPremium: false,
          onDismissed: () {
            if (mounted) {
              Navigator.of(context).pop(true);
            }
          },
        );
        return;
      }
    }
    Navigator.of(context).pop(true);
  }

  void _creditWinCoins(BuildContext context, int amount) {
    if (amount <= 0) return;
    try {
      final economyBloc = context.read<EconomyBloc>();
      if (!economyBloc.state.isLoading) {
        economyBloc.add(
          EconomyAddCoinsRequested(
            amount,
            title: MasteryDuelRepository.winCoinHistoryKey,
          ),
        );
      } else if (di.sl.isRegistered<MasteryDuelRepository>()) {
        final uid = _resolveUser(context)?.id ?? 'guest';
        unawaited(di.sl<MasteryDuelRepository>().restorePendingCoins(uid, amount));
      }
    } catch (_) {
      // Defensive fallback in isolated widget tests without EconomyBloc.
    }
  }

  @override
  void dispose() {
    _cancelHatchTimers();
    if (_cubit.state is MasteryDuelFaceOff ||
        _postMatchPhase == _PostMatchPhase.shaking ||
        _postMatchPhase == _PostMatchPhase.burst) {
      _triggerSound((s) => s.stopAudio());
    }
    _stopTts();
    _confettiController.dispose();
    if (_ownsCubit) {
      unawaited(_cubit.close());
    }
    super.dispose();
  }

  ({String userEmotion, OpponentMood opponentMood}) _resolveLiveEmotions(
    MasteryDuelPlaying state,
  ) {
    final String userEmotion;
    if (state.roundRevealing) {
      final isRight =
          state.playerSelectedOption == state.currentQuestion.correctIndex;
      userEmotion = isRight ? 'happy' : 'sad';
    } else if ((state.playerLives <= 1 && state.playerScore < state.botScore) ||
        (state.botAnswered &&
            state.botWasCorrect == true &&
            state.botScore > state.playerScore)) {
      userEmotion = 'worried';
    } else {
      userEmotion = 'thinking';
    }

    final OpponentMood opponentMood;
    if (state.roundRevealing) {
      if (state.playerStreak >= 3 && state.botWasCorrect != true) {
        opponentMood = OpponentMood.surprised;
      } else if (state.botWasCorrect == true) {
        opponentMood = state.botScore > state.playerScore
            ? OpponentMood.smug
            : OpponentMood.happy;
      } else {
        opponentMood = state.botLives <= 1
            ? OpponentMood.worried
            : OpponentMood.sad;
      }
    } else if (!state.botAnswered) {
      opponentMood = state.playerStreak >= 3
          ? OpponentMood.worried
          : OpponentMood.thinking;
    } else {
      opponentMood = state.botWasCorrect == true
          ? (state.botScore > state.playerScore
                ? OpponentMood.smug
                : OpponentMood.happy)
          : OpponentMood.sad;
    }

    return (userEmotion: userEmotion, opponentMood: opponentMood);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight = context.isMidnight;
    final tokens = context.tokens;
    final theme = LevelThemeHelper.getCategoryTheme(
      widget.categoryId,
      isDark: isDark,
      isMidnight: isMidnight,
    );
    final bgColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : Colors.white);

    UserEntity? liveUser;
    try {
      liveUser = context.select((AuthBloc bloc) => bloc.state.user);
    } catch (_) {
      liveUser = null;
    }
    final userBuddyKey = VowlAssets.resolveMascotKey(liveUser?.vowlMascot);
    final userBuddyName = VowlAssets.resolveBuddyDisplayName(
      liveUser?.vowlMascot,
      customNickname: liveUser?.getBuddyNickname(),
      context: context,
    );
    final userEquipped = liveUser?.effectiveEquippedAccessories ?? const {};

    return BlocProvider<MasteryDuelCubit>.value(
      value: _cubit,
      child: BlocConsumer<MasteryDuelCubit, MasteryDuelState>(
        listener: (context, state) {
          if (state is MasteryDuelPlaying) {
            if (_lastSpokenQuestionIndex != state.currentIndex) {
              _lastSpokenQuestionIndex = state.currentIndex;
              _stopTts();
            }
          } else if (state is MasteryDuelFinished) {
            _stopTts();
            if (state.result.coinsAwarded > 0) {
              _creditWinCoins(context, state.result.coinsAwarded);
            }
            _beginPostMatchSequence(state);
          }
        },
        builder: (context, state) {
          final isActiveMatch = state is MasteryDuelPlaying;
          return PopScope(
            canPop: !isActiveMatch,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (isActiveMatch) {
                _confirmQuit(context);
              }
            },
            child: Scaffold(
              backgroundColor: bgColor,
              body: Stack(
                children: [
                  const MeshGradientBackground(showLetters: false),
                  SafeArea(
                    child: switch (state) {
                      MasteryDuelInitial() || MasteryDuelLoading() =>
                        const _DuelShimmerSkeleton(),
                      MasteryDuelFaceOff() => _buildFaceOffView(
                        context: context,
                        state: state,
                        userBuddyKey: userBuddyKey,
                        userBuddyName: userBuddyName,
                        userEquipped: userEquipped,
                        accentColor: theme.primaryColor,
                        isDark: isDark,
                      ),
                      MasteryDuelError(:final message) => Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.w),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.lock,
                                size: 42.r,
                                color: theme.primaryColor,
                              ),
                              SizedBox(height: 12.h),
                              Text(
                                message,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              SizedBox(height: 18.h),
                              ScaleButton(
                                onTap: () => Navigator.of(context).pop(false),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24.w,
                                    vertical: 12.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.primaryColor,
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                  child: Text(
                                    context.tr('common.back', fallback: 'Back'),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w800,
                                      color: CategoryColors.onColor(
                                        widget.categoryId,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      MasteryDuelPlaying() => _buildDuelPlayView(
                        context: context,
                        state: state,
                        userBuddyKey: userBuddyKey,
                        userBuddyName: userBuddyName,
                        userEquipped: userEquipped,
                        accentColor: theme.primaryColor,
                        isDark: isDark,
                      ),
                      MasteryDuelFinished(:final result, :final botProfile) =>
                        AnimatedSwitcher(
                          duration: VowlMotion.shouldReduceMotion(context)
                              ? Duration.zero
                              : VowlMotion.slow,
                          switchInCurve: VowlMotion.entranceCurve,
                          switchOutCurve: VowlMotion.exitCurve,
                          child:
                              (_postMatchPhase == _PostMatchPhase.shaking ||
                                  _postMatchPhase == _PostMatchPhase.burst)
                              ? KeyedSubtree(
                                  key: const ValueKey('post_match_hatch'),
                                  child: _buildPostMatchEggHatchView(
                                    context: context,
                                    isWin:
                                        result.outcome !=
                                        MasteryDuelOutcome.loss,
                                    userBuddyKey: userBuddyKey,
                                    userEquipped: userEquipped,
                                    botProfileName: botProfile.displayName,
                                    isDark: isDark,
                                  ),
                                )
                              : KeyedSubtree(
                                  key: const ValueKey('post_match_result'),
                                  child: MasteryDuelResultDialog(
                                    result: result,
                                    botProfile: botProfile,
                                    userBuddyKey: userBuddyKey,
                                    userBuddyName: userBuddyName,
                                    userEquipped: userEquipped,
                                    gameTitle: widget.gameTitle,
                                    accentColor: theme.primaryColor,
                                    onRewardedAdWatched: () =>
                                        _watchedRewardedAdThisMatch = true,
                                    onRematch: () {
                                      final u = _resolveUser(context);
                                      if (u == null) return;
                                      _cancelHatchTimers();
                                      _postMatchPhase = _PostMatchPhase.none;
                                      _finishedSnapshot = null;
                                      _hasPlayedOutcomeAudio = false;
                                      _confettiController.stop();
                                      _lastSpokenQuestionIndex = -1;
                                      _watchedRewardedAdThisMatch = false;
                                      unawaited(
                                        _cubit.startDuel(
                                          user: u,
                                          categoryId: widget.categoryId,
                                          gameTitle: widget.gameTitle,
                                          gameType: widget.gameType,
                                          tier: widget.tier,
                                        ),
                                      );
                                    },
                                    onDone: () => _finishAndExit(context),
                                  ),
                                ),
                        ),
                      _ => const SizedBox.shrink(),
                    },
                  ),
                  if (!VowlMotion.shouldReduceMotion(context))
                    Align(
                      alignment: Alignment.topCenter,
                      child: RepaintBoundary(
                        child: ConfettiWidget(
                          confettiController: _confettiController,
                          blastDirection: pi / 2,
                          blastDirectionality: BlastDirectionality.explosive,
                          numberOfParticles: 24,
                          emissionFrequency: 0.06,
                          gravity: 0.25,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFaceOffView({
    required BuildContext context,
    required MasteryDuelFaceOff state,
    required String userBuddyKey,
    required String userBuddyName,
    required Map<AccessorySlot, String> userEquipped,
    required Color accentColor,
    required bool isDark,
  }) {
    final tokens = context.tokens;
    final onAccent = CategoryColors.onColor(state.categoryId);
    final botName = state.botProfile.displayName;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _cubit.skipIntro,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  state.gameTitle.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: accentColor,
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Row(
                children: [
                  Expanded(
                    child: _FaceOffCard(
                      name: userBuddyName,
                      subtitle: context.tr(
                        'mastery_duel.lives_badge',
                        fallback: '3 Lives',
                      ),
                      avatar: BuddyAvatar(
                        buddyKey: userBuddyKey,
                        emotion: 'happy',
                        equipped: userEquipped,
                        size: 72.r,
                      ),
                      color: accentColor,
                    ).animateIf(
                      context,
                      (w) => w
                          .animate()
                          .fadeIn(duration: VowlMotion.entrance)
                          .slideX(
                            begin: -0.08,
                            end: 0,
                            duration: VowlMotion.entrance,
                            curve: VowlMotion.entranceCurve,
                          ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46.r,
                          height: 46.r,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accentColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            'VS',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w900,
                              color: onAccent,
                            ),
                          ),
                        ),
                        SizedBox(height: 10.h),
                        SizedBox(
                          width: 44.r,
                          height: 44.r,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CircularProgressIndicator(
                                  value: (state.countdownSeconds / 3)
                                      .clamp(0.0, 1.0),
                                  strokeWidth: 3.0,
                                  backgroundColor: accentColor.withValues(
                                    alpha: isDark ? 0.22 : 0.14,
                                  ),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    accentColor,
                                  ),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: VowlMotion.fast,
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(scale: anim, child: child),
                                child: Text(
                                  '${state.countdownSeconds}',
                                  key: ValueKey(state.countdownSeconds),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.w900,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _FaceOffCard(
                      name: botName,
                      subtitle: context.tr(
                        'mastery_duel.bot_tier_lives',
                        args: [state.botProfile.title],
                        fallback: '${state.botProfile.title} • 3 Lives',
                      ),
                      avatar: OpponentBuddy(
                        mood: OpponentMood.determined,
                        size: 72.r,
                      ),
                      color: AppColors.violet500,
                    ).animateIf(
                      context,
                      (w) => w
                          .animate()
                          .fadeIn(duration: VowlMotion.entrance)
                          .slideX(
                            begin: 0.08,
                            end: 0,
                            duration: VowlMotion.entrance,
                            curve: VowlMotion.entranceCurve,
                          ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),
              if (state.winStreak >= 3) ...[
                Container(
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(
                      alpha: isDark ? 0.22 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.amber500.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.flame,
                        size: 14.r,
                        color: AppColors.amber500,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          context.tr(
                            'mastery_duel.streak_step_up_buddy',
                            args: ['${state.winStreak}', botName],
                            fallback:
                                '${state.winStreak}-Win Streak • $botName stepped up to Hard',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.amber500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Text(
                context.tr(
                  'mastery_duel.starting_in_secs',
                  args: ['${state.countdownSeconds}'],
                  fallback: 'Starting in ${state.countdownSeconds}...',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const VowlCoinIcon(size: 16),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      context.tr(
                        'mastery_duel.faceoff_meta',
                        args: ['${state.questions.length}'],
                        fallback:
                            'Free • ${state.questions.length} Rounds • +5 Coins on Win',
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w700,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Text(
                context.tr(
                  'mastery_duel.tap_to_start',
                  fallback: 'Tap anywhere to start',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: tokens.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostMatchEggHatchView({
    required BuildContext context,
    required bool isWin,
    required String userBuddyKey,
    required Map<AccessorySlot, String> userEquipped,
    required String botProfileName,
    required bool isDark,
  }) {
    final tokens = context.tokens;
    final isBurst = _postMatchPhase == _PostMatchPhase.burst;
    final glowColor = isWin ? AppColors.amber400 : AppColors.violet500;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skipPostMatchHatch,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: glowColor.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: glowColor.withValues(alpha: 0.42),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14.r,
                      color: isWin ? AppColors.amber500 : AppColors.violet500,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      isWin
                          ? context.tr(
                              'mastery_duel.hatch_win_badge',
                              fallback: 'Victory Egg Hatching!',
                            )
                          : context.tr(
                              'mastery_duel.hatch_loss_badge',
                              fallback: 'Match Egg Opening...',
                            ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w800,
                        color: isWin
                            ? (isDark ? AppColors.amber400 : AppColors.amber600)
                            : AppColors.violet500,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 26.h),
              if (!isBurst)
                ProgressiveEggWidget(
                  crackStage: 3,
                  width: 170.r,
                  isShaking: true,
                  dramaticHatch: true,
                  showCuriousEyes: true,
                )
              else
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 164.r,
                      height: 164.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            (isWin ? AppColors.emerald500 : AppColors.rose500)
                                .withValues(alpha: 0.28),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ).animateIf(
                      context,
                      (w) => w
                          .animate()
                          .fadeIn(duration: 280.ms)
                          .scale(
                            begin: const Offset(0.6, 0.6),
                            end: const Offset(1.0, 1.0),
                            duration: 420.ms,
                            curve: Curves.easeOutBack,
                          ),
                    ),
                    EggShellBurstOverlay(size: 196.r),
                    if (isWin)
                      AnimatedBuddyMotion(
                        avatarSize: 132.r,
                        kind: BuddyMotionKind.celebrate,
                        child: BuddyAvatar(
                          buddyKey: userBuddyKey,
                          emotion: 'happy',
                          equipped: userEquipped,
                          size: 132.r,
                        ),
                      ).animateIf(
                        context,
                        (w) => w.animate().scale(
                          duration: 450.ms,
                          curve: Curves.elasticOut,
                        ),
                      )
                    else
                      OpponentBuddy(
                        mood: OpponentMood.win,
                        size: 132.r,
                      ).animateIf(
                        context,
                        (w) => w.animate().scale(
                          duration: 450.ms,
                          curve: Curves.elasticOut,
                        ),
                      ),
                  ],
                ),
              SizedBox(height: 24.h),
              Text(
                isBurst
                    ? (isWin
                          ? context.tr(
                              'mastery_duel.hatch_win_reveal',
                              fallback: 'You Won the Duel!',
                            )
                          : context.tr(
                              'mastery_duel.hatch_loss_reveal',
                              args: [botProfileName],
                              fallback: '$botProfileName Took This Round',
                            ))
                    : context.tr(
                        'hatching.something_happening',
                        fallback: 'Something is happening...',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                context.tr(
                  'mastery_duel.tap_to_skip',
                  fallback: 'Tap anywhere to skip',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  color: tokens.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDuelPlayView({
    required BuildContext context,
    required MasteryDuelPlaying state,
    required String userBuddyKey,
    required String userBuddyName,
    required Map<AccessorySlot, String> userEquipped,
    required Color accentColor,
    required bool isDark,
  }) {
    final tokens = context.tokens;
    final question = state.currentQuestion;
    final isBinary = question.options.length == 2;
    final gameBadgeTheme = LevelThemeHelper.getTheme(
      question.gameTypeName,
      isDark: isDark,
    );
    final emotions = _resolveLiveEmotions(state);
    final playerWasCorrect = state.playerAnswered
        ? (state.playerSelectedOption == question.correctIndex)
        : null;

    return Column(
      children: [
        MasteryDuelHud(
          botName: state.botProfile.displayName,
          currentRound: state.currentIndex + 1,
          totalRounds: state.totalRounds,
          playerScore: state.playerScore,
          botScore: state.botScore,
          playerLives: state.playerLives,
          botLives: state.botLives,
          playerStreak: state.playerStreak,
          botAnswered: state.botAnswered,
          botWasCorrect: state.botWasCorrect,
          playerAnswered: state.playerAnswered,
          playerWasCorrect: playerWasCorrect,
          userBuddyKey: userBuddyKey,
          userBuddyName: userBuddyName,
          userBuddyEmotion: emotions.userEmotion,
          userEquipped: userEquipped,
          opponentMood: emotions.opponentMood,
          accentColor: accentColor,
          timerProgressListenable: _cubit.roundProgressNotifier,
          onQuitTap: () => _confirmQuit(context),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Question Card
                Container(
                  padding: EdgeInsets.all(18.r),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: tokens.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.28 : 0.05,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: gameBadgeTheme.primaryColor.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              '${gameBadgeTheme.title} • Lv ${question.level}',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w800,
                                color: gameBadgeTheme.primaryColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (question.ttsText != null)
                            Semantics(
                              button: true,
                              label: 'Listen to pronunciation',
                              child: ScaleButton(
                                onTap: () => _speakPrompt(question.ttsText!),
                                child: Container(
                                  width: 40.r,
                                  height: 40.r,
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(
                                      alpha: isDark ? 0.2 : 0.1,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.volume_up_rounded,
                                    size: 19.r,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      AutoSizeText(
                        question.prompt,
                        minFontSize: 12,
                        maxLines: 10,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          height: 1.38,
                          color: tokens.textPrimary,
                        ),
                      ),
                      if (state.playerTimedOut) ...[
                        SizedBox(height: 10.h),
                        Text(
                          context.tr(
                            'mastery_duel.times_up',
                            fallback: "Time's up! -1 ❤️",
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.rose500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 16.h),

                // Dynamic 2-Option or 3–4 Option Answer Grid
                if (isBinary)
                  Row(
                    children: [
                      for (int i = 0; i < question.options.length; i++) ...[
                        if (i > 0) SizedBox(width: 12.w),
                        Expanded(
                          child: _AnswerOptionCard(
                            label: question.options[i],
                            index: i,
                            state: state,
                            accentColor: accentColor,
                            minHeight: 84.h,
                            onTap: () => _cubit.submitAnswer(i),
                          ),
                        ),
                      ],
                    ],
                  )
                else
                  Column(
                    children: [
                      for (int i = 0; i < question.options.length; i++) ...[
                        if (i > 0) SizedBox(height: 10.h),
                        _AnswerOptionCard(
                          label: question.options[i],
                          index: i,
                          state: state,
                          accentColor: accentColor,
                          minHeight: 56.h,
                          onTap: () => _cubit.submitAnswer(i),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AnswerOptionCard extends StatelessWidget {
  final String label;
  final int index;
  final MasteryDuelPlaying state;
  final Color accentColor;
  final double minHeight;
  final VoidCallback onTap;

  const _AnswerOptionCard({
    required this.label,
    required this.index,
    required this.state,
    required this.accentColor,
    required this.minHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final question = state.currentQuestion;
    final isRevealed = state.roundRevealing;
    final isSelected = state.playerSelectedOption == index;
    final isRightOption = index == question.correctIndex;

    Color bg = tokens.surface;
    Color borderColor = tokens.border;
    Color textColor = tokens.textPrimary;
    IconData? statusIcon;

    if (isRevealed) {
      if (isRightOption) {
        bg = tokens.gameCorrect.withValues(alpha: isDark ? 0.24 : 0.14);
        borderColor = tokens.gameCorrect;
        textColor = isDark ? AppColors.emerald400 : AppColors.emerald600;
        statusIcon = Icons.check_circle_rounded;
      } else if (isSelected) {
        bg = tokens.gameIncorrect.withValues(alpha: isDark ? 0.24 : 0.14);
        borderColor = tokens.gameIncorrect;
        textColor = AppColors.rose500;
        statusIcon = Icons.cancel_rounded;
      }
    }

    return Semantics(
      button: true,
      enabled: !state.playerAnswered,
      label: label,
      child: ScaleButton(
        onTap: state.playerAnswered ? null : onTap,
        child: AnimatedContainer(
          duration: VowlMotion.fast,
          curve: VowlMotion.defaultCurve,
          constraints: BoxConstraints(minHeight: minHeight),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: borderColor,
              width: isRevealed && (isRightOption || isSelected) ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: AutoSizeText(
                  label,
                  minFontSize: 12,
                  maxLines: 3,
                  textAlign: question.options.length == 2
                      ? TextAlign.center
                      : TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
              if (statusIcon != null) ...[
                SizedBox(width: 8.w),
                Icon(statusIcon, size: 20.r, color: borderColor),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FaceOffCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final Widget avatar;
  final Color color;

  const _FaceOffCard({
    required this.name,
    required this.subtitle,
    required this.avatar,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.48 : 0.32),
          width: 1.4,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 78.r,
            height: 78.r,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.18 : 0.10),
              shape: BoxShape.circle,
            ),
            child: avatar,
          ),
          SizedBox(height: 8.h),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 10.5.sp,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DuelShimmerSkeleton extends StatelessWidget {
  const _DuelShimmerSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 20.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ShimmerLoading.rounded(width: 44.r, height: 44.r, borderRadius: 12),
              SizedBox(width: 10.w),
              Expanded(
                child: ShimmerLoading.rounded(height: 22.h, borderRadius: 8),
              ),
              SizedBox(width: 10.w),
              ShimmerLoading.rounded(width: 56.w, height: 36.h, borderRadius: 12),
            ],
          ),
          SizedBox(height: 10.h),
          ShimmerLoading.rounded(height: 62.h, borderRadius: 18),
          SizedBox(height: 16.h),
          ShimmerLoading.rounded(height: 150.h, borderRadius: 24),
          SizedBox(height: 16.h),
          for (int i = 0; i < 4; i++) ...[
            ShimmerLoading.rounded(height: 56.h, borderRadius: 18),
            SizedBox(height: 10.h),
          ],
        ],
      ),
    );
  }
}
