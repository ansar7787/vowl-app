import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/bloc/arena_duel_cubit.dart';
import 'package:vowl/features/arena/presentation/bloc/arena_duel_state.dart';
import 'package:vowl/features/arena/presentation/utils/arena_network_helper.dart';
import 'package:vowl/features/arena/presentation/utils/arena_refuel_helper.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_matching_loader.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_quit_match_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rematch_overlay.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_round_strip.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_score_hud.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_waiting_view.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_mcq_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_rapid_judge_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_sentence_build_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_speed_spell_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_spot_error_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_type_duel_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_word_snap_mechanic.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class ArenaDuelScreen extends StatelessWidget {
  final ArenaDuelSession initialSession;
  final bool hasPlayedPreMatchAudio;

  const ArenaDuelScreen({
    super.key,
    required this.initialSession,
    this.hasPlayedPreMatchAudio = false,
  });

  static Route<void> route({
    required ArenaDuelSession session,
    bool hasPlayedPreMatchAudio = false,
  }) {
    return MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ArenaDuelScreen(
        initialSession: session,
        hasPlayedPreMatchAudio: hasPlayedPreMatchAudio,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = ArenaDuelCubit(repository: di.sl<ArenaRepository>());
        final authState = context.read<AuthBloc>().state;
        if (authState.status == AuthStatus.authenticated &&
            authState.user != null) {
          cubit.startSession(initialSession, authState.user!);
        }
        return cubit;
      },
      child: _ArenaDuelView(
        initialSession: initialSession,
        hasPlayedPreMatchAudio: hasPlayedPreMatchAudio,
      ),
    );
  }
}

class _ArenaDuelView extends StatefulWidget {
  final ArenaDuelSession initialSession;
  final bool hasPlayedPreMatchAudio;
  const _ArenaDuelView({
    required this.initialSession,
    this.hasPlayedPreMatchAudio = false,
  });

  @override
  State<_ArenaDuelView> createState() => _ArenaDuelViewState();
}

class _ArenaDuelViewState extends State<_ArenaDuelView>
    with WidgetsBindingObserver {
  StreamSubscription<AppNetworkStatus>? _networkSubscription;
  StreamSubscription<Map<String, dynamic>>? _rematchSubscription;
  Timer? _firstBloodTimer;
  Timer? _backgroundForfeitTimer;
  bool _isOffline = false;
  bool _hasTriggeredMatchFound = false;
  bool _hasTriggeredFirstBlood = false;
  bool _wasWaitingForGuest = false;
  (int, int)? _lastUrgencyTickKey;

  // Live PvP rematch handshake state
  bool _waitingForRematchAccept = false;
  bool _isProcessingRematchNav = false;
  bool _isResultDialogOpen = false;
  BuildContext? _resultDialogContext;
  bool _isExitingDuel = false;
  bool _isClaimingPostMatchAd = false;
  bool _watchedPostMatchRewardedAd = false;
  String? _incomingRematchRequester;

  @override
  void initState() {
    super.initState();
    _wasWaitingForGuest = widget.initialSession.isWaiting;
    WidgetsBinding.instance.addObserver(this);
    _triggerSound((s) => s.precacheArenaSounds());
    if (!widget.initialSession.isWaiting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _hasTriggeredMatchFound) return;
        _triggerDuelStartAudio(playClash: !widget.hasPlayedPreMatchAudio);
      });
    }
    if (di.sl.isRegistered<NetworkInfo>()) {
      final networkInfo = di.sl<NetworkInfo>();
      _isOffline = networkInfo.isCurrentlyOffline;
      _networkSubscription = networkInfo.onStatusChange.listen((status) {
        if (mounted) {
          setState(() {
            _isOffline = status == AppNetworkStatus.offline;
          });
        }
      });
    }

    if (!widget.initialSession.isGhostRival &&
        di.sl.isRegistered<ArenaRepository>()) {
      _attachRematchListener(widget.initialSession.roomCode);
    }
  }

  void _triggerSound(Future<void> Function(SoundService sound) action) {
    try {
      if (di.sl.isRegistered<SoundService>()) {
        unawaited(action(di.sl<SoundService>()));
      }
    } catch (_) {}
  }

  void _triggerDuelStartAudio({required bool playClash}) {
    if (_hasTriggeredMatchFound) return;
    _hasTriggeredMatchFound = true;
    if (playClash) {
      // Direct entry / wait-to-join transition: let the full arena clash play
      // uninterrupted rather than cutting it short mid-clang.
      _triggerSound((s) => s.playArenaMatchFound());
      if (di.sl.isRegistered<HapticService>()) {
        try {
          di.sl<HapticService>().heavy();
        } catch (_) {}
      }
    } else {
      // Matchmaking/lobby already played match clash (+ countdown), so go straight
      // into the crisp duel-start chime without replaying clash or countdown.
      _triggerSound((s) => s.playArenaStartGo());
      if (di.sl.isRegistered<HapticService>()) {
        try {
          di.sl<HapticService>().selection();
        } catch (_) {}
      }
    }
  }

  void _attachRematchListener(String roomCode) {
    _rematchSubscription?.cancel();
    _rematchSubscription = di.sl<ArenaRepository>()
        .listenToRematchRequest(roomCode: roomCode)
        .listen((data) {
          if (!mounted || _isProcessingRematchNav) return;
          final authUser = context.read<AuthBloc>().state.user;
          if (authUser == null) return;

          final status = data['status'] as String?;
          final requesterId = data['requesterId'] as String?;
          final requesterName =
              data['requesterName'] as String? ?? 'Challenger';
          final newRoomCode = data['newRoomCode'] as String?;

          if (status == 'pending' &&
              requesterId != null &&
              requesterId != authUser.id) {
            if (_isResultDialogOpen &&
                (_resultDialogContext?.mounted ?? false) &&
                Navigator.of(_resultDialogContext!).canPop()) {
              Navigator.of(_resultDialogContext!).pop();
              _isResultDialogOpen = false;
              _resultDialogContext = null;
            }
            setState(() {
              _incomingRematchRequester = requesterName;
            });
          } else if (status == 'accepted' &&
              newRoomCode != null &&
              newRoomCode.isNotEmpty) {
            setState(() {
              _incomingRematchRequester = null;
            });
            if (_waitingForRematchAccept) {
              _enterAcceptedRematch(newRoomCode, authUser);
            }
          } else if (status == 'declined') {
            final wasWaiting = _waitingForRematchAccept;
            setState(() {
              _incomingRematchRequester = null;
              _waitingForRematchAccept = false;
            });
            if (wasWaiting) {
              CustomSnackBar.show(
                context: context,
                message: context.tr(
                  'arena.rematch_declined',
                  fallback: 'Rival declined the rematch.',
                ),
                type: CustomSnackBarType.info,
              );
              final cubitState = context.read<ArenaDuelCubit>().state;
              if (cubitState.isCompleted && !_isResultDialogOpen) {
                _showResultDialog(context, cubitState);
              }
            }
          }
        });
  }

  Future<void> _enterAcceptedRematch(
    String newRoomCode,
    UserEntity user,
  ) async {
    if (_isProcessingRematchNav) return;
    _isProcessingRematchNav = true;
    try {
      final session = await di.sl<ArenaRepository>().enterAcceptedRematch(
        newRoomCode: newRoomCode,
        currentUser: user,
      );
      if (mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushReplacement(ArenaDuelScreen.route(session: session));
      }
    } catch (e) {
      _isProcessingRematchNav = false;
      if (mounted) {
        setState(() => _waitingForRematchAccept = false);
        CustomSnackBar.show(
          context: context,
          message: 'Could not join rematch room.',
          type: CustomSnackBarType.error,
        );
      }
    }
  }

  Future<void> _acceptIncomingRematch(UserEntity user) async {
    if (_isProcessingRematchNav) return;
    if (user.coins < 30) {
      setState(() => _incomingRematchRequester = null);
      if (di.sl.isRegistered<ArenaRepository>()) {
        await di.sl<ArenaRepository>().declineRematch(
          roomCode: widget.initialSession.roomCode,
        );
      }
      if (mounted) {
        CustomSnackBar.show(
          context: context,
          message: 'Not enough coins (30 coins required) for rematch.',
          type: CustomSnackBarType.warning,
        );
      }
      return;
    }

    _isProcessingRematchNav = true;
    setState(() => _incomingRematchRequester = null);

    try {
      final newSession = await di.sl<ArenaRepository>().acceptRematch(
        originalRoomCode: widget.initialSession.roomCode,
        currentUser: user,
      );
      if (mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushReplacement(ArenaDuelScreen.route(session: newSession));
      }
    } catch (e) {
      _isProcessingRematchNav = false;
      if (di.sl.isRegistered<ArenaRepository>()) {
        await di.sl<ArenaRepository>().declineRematch(
          roomCode: widget.initialSession.roomCode,
        );
      }
      if (mounted) {
        CustomSnackBar.show(
          context: context,
          message: 'Could not start rematch.',
          type: CustomSnackBarType.error,
        );
      }
    }
  }

  void _cancelRematchWait(BuildContext context) {
    setState(() => _waitingForRematchAccept = false);
    if (di.sl.isRegistered<ArenaRepository>()) {
      di.sl<ArenaRepository>().declineRematch(
        roomCode: widget.initialSession.roomCode,
      );
    }
    final cubitState = context.read<ArenaDuelCubit>().state;
    if (cubitState.isCompleted && !_isResultDialogOpen) {
      _showResultDialog(context, cubitState);
    }
  }

  void _declineIncomingRematch() {
    setState(() => _incomingRematchRequester = null);
    if (di.sl.isRegistered<ArenaRepository>()) {
      di.sl<ArenaRepository>().declineRematch(
        roomCode: widget.initialSession.roomCode,
      );
    }
    final cubitState = context.read<ArenaDuelCubit>().state;
    if (cubitState.isCompleted && !_isResultDialogOpen) {
      _showResultDialog(context, cubitState);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      final cubit = context.read<ArenaDuelCubit>();
      if (!cubit.state.isCompleted && !cubit.state.isWaitingForGuest) {
        _backgroundForfeitTimer?.cancel();
        _backgroundForfeitTimer = Timer(const Duration(seconds: 30), () {
          if (mounted) {
            _forfeitDueToInactivity();
          }
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      _backgroundForfeitTimer?.cancel();
      _backgroundForfeitTimer = null;
    }
  }

  void _forfeitDueToInactivity() async {
    final cubit = context.read<ArenaDuelCubit>();
    final session = cubit.state.session;
    final authState = context.read<AuthBloc>().state;
    if (session != null && authState.user != null) {
      await di.sl<ArenaRepository>().forfeitMatch(
        roomCode: session.roomCode,
        userId: authState.user!.id,
      );
    }
    if (mounted) {
      final nav = Navigator.of(context, rootNavigator: true);
      if (nav.canPop()) {
        nav.pop();
      } else {
        GoRouter.of(context).go(AppRouter.gamesRoute);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _backgroundForfeitTimer?.cancel();
    _firstBloodTimer?.cancel();
    _networkSubscription?.cancel();
    _rematchSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppColorTokens>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final backgroundColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : Colors.white);
    final textPrimary = isDark
        ? Colors.white
        : (tokens?.textPrimary ?? AppColors.slate900);
    final textSecondary = isDark
        ? AppColors.slate400
        : (tokens?.textSecondary ?? AppColors.slate500);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate100);

    final authUser = context.watch<AuthBloc>().state.user;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _confirmExit(context);
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                if (_isOffline)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amber500,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.wifiOff,
                          size: 14.sp,
                          color: Colors.black87,
                        ),
                        SizedBox(width: 8.w),
                        Flexible(
                          child: Text(
                            'Reconnecting... Checking connection',
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_waitingForRematchAccept)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    color: AppColors.indigo500,
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.swords,
                          size: 14.sp,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            context.tr(
                              'arena.waiting_rematch',
                              fallback:
                                  'Waiting for opponent to accept rematch...',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        TextButton(
                          onPressed: () => _cancelRematchWait(context),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2.h,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            context.tr('arena.cancel', fallback: 'Cancel'),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: BlocConsumer<ArenaDuelCubit, ArenaDuelState>(
                    buildWhen: (prev, curr) =>
                        prev.isWaitingForGuest != curr.isWaitingForGuest ||
                        prev.isWaitingForOpponentFinish !=
                            curr.isWaitingForOpponentFinish ||
                        (prev.currentChallenge == null) !=
                            (curr.currentChallenge == null) ||
                        prev.currentChallenge?.mechanic !=
                            curr.currentChallenge?.mechanic ||
                        prev.session?.roomCode != curr.session?.roomCode ||
                        prev.session?.guestId != curr.session?.guestId ||
                        prev.isCompleted != curr.isCompleted,
                    listener: (context, state) {
                      if (_wasWaitingForGuest &&
                          !state.isWaitingForGuest &&
                          !state.isCompleted &&
                          state.currentChallenge != null) {
                        _wasWaitingForGuest = false;
                        _triggerDuelStartAudio(playClash: true);
                      }

                      if (state.hasFirstBlood && !_hasTriggeredFirstBlood) {
                        _hasTriggeredFirstBlood = true;
                        // Stagger slightly after Round 1's correct chime to avoid harmonic clash.
                        _firstBloodTimer?.cancel();
                        _firstBloodTimer = Timer(
                          const Duration(milliseconds: 280),
                          () {
                            if (!mounted) return;
                            _triggerSound((s) => s.playArenaFirstBlood());
                          },
                        );
                        if (di.sl.isRegistered<HapticService>()) {
                          try {
                            di.sl<HapticService>().success();
                          } catch (_) {}
                        }
                        CustomSnackBar.show(
                          context: context,
                          message: 'Early round lead!',
                          type: CustomSnackBarType.success,
                        );
                      }

                      if (!state.isCompleted &&
                          !state.isAnswered &&
                          !state.isWaitingForGuest &&
                          !state.isWaitingForOpponentFinish &&
                          state.currentChallenge != null &&
                          state.timeRemaining >= 1 &&
                          state.timeRemaining <= 3) {
                        final tickKey = (
                          state.currentQuestionIndex,
                          state.timeRemaining,
                        );
                        if (_lastUrgencyTickKey != tickKey) {
                          _lastUrgencyTickKey = tickKey;
                          _triggerSound((s) => s.playArenaTick());
                          if (di.sl.isRegistered<HapticService>()) {
                            try {
                              if (state.timeRemaining == 3) {
                                di.sl<HapticService>().warning();
                              } else {
                                di.sl<HapticService>().light();
                              }
                            } catch (_) {}
                          }
                        }
                      }

                      if (state.isCompleted &&
                          !_isResultDialogOpen &&
                          !_isExitingDuel) {
                        if (di.sl.isRegistered<SoundService>()) {
                          if (state.isWinner) {
                            di.sl<SoundService>().playArenaVictory();
                          } else if (state.isDraw) {
                            di.sl<SoundService>().playLevelComplete();
                          } else {
                            di.sl<SoundService>().playArenaDefeat();
                          }
                        }
                        if (di.sl.isRegistered<HapticService>()) {
                          if (state.isWinner) {
                            di.sl<HapticService>().success();
                          } else {
                            di.sl<HapticService>().selection();
                          }
                        }

                        _showResultDialog(context, state);
                      }
                    },
                    builder: (context, state) {
                      final user = authUser;
                      if (user == null) return const SizedBox.shrink();

                      if (state.isWaitingForGuest) {
                        return ArenaMatchingLoader(
                          roomCode: state.session?.roomCode,
                          showShareCode: true,
                          onCancel: () => _confirmExit(context),
                        );
                      }

                      final rivalName =
                          state.session?.opponentName(user.id) ?? 'Challenger';
                      final rivalPhoto = state.session?.opponentPhotoUrl(
                        user.id,
                      );

                      if (state.isWaitingForOpponentFinish &&
                          !state.isCompleted) {
                        return ArenaWaitingView(
                          state: state,
                          user: user,
                          rivalName: rivalName,
                          rivalPhoto: rivalPhoto,
                          isDark: isDark,
                          isMidnight: isMidnight,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          borderColor: borderColor,
                        );
                      }

                      final challenge = state.currentChallenge;
                      if (challenge == null) {
                        return const ArenaMatchingLoader(
                          customMessage: 'Loading next round...',
                        );
                      }

                      return Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Live Score HUD
                            RepaintBoundary(
                              child: BlocBuilder<ArenaDuelCubit, ArenaDuelState>(
                                buildWhen: (prev, curr) =>
                                    prev.timeRemaining != curr.timeRemaining ||
                                    prev.myScore != curr.myScore ||
                                    prev.rivalScore != curr.rivalScore ||
                                    prev.currentQuestionIndex !=
                                        curr.currentQuestionIndex ||
                                    prev.isAnswered != curr.isAnswered ||
                                    prev.comboStreak != curr.comboStreak ||
                                    prev.currentChallenge?.mechanic !=
                                        curr.currentChallenge?.mechanic,
                                builder: (context, hudState) {
                                  final activeChal = hudState.currentChallenge;
                                  final mechanic =
                                      activeChal?.mechanic ??
                                      ArenaMechanicType.mcq;
                                  return ArenaScoreHud(
                                    myName: user.safeDisplayName,
                                    myPhotoUrl: user.photoUrl,
                                    myScore: hudState.myScore,
                                    rivalName: rivalName,
                                    rivalPhotoUrl: rivalPhoto,
                                    rivalScore: hudState.rivalScore,
                                    currentQuestionIndex:
                                        hudState.currentQuestionIndex,
                                    totalQuestions:
                                        hudState.session?.challenges.length ??
                                        7,
                                    timeRemaining: hudState.timeRemaining,
                                    maxRoundSeconds: mechanic.timerSeconds,
                                    mechanic: mechanic,
                                    myDuelWins: user.duelWins,
                                    rivalDuelWins:
                                        hudState.session?.opponentDuelWins(
                                          user.id,
                                        ) ??
                                        0,
                                    isAnswered: hudState.isAnswered,
                                    isDark: isDark,
                                    isAiRival:
                                        hudState.session?.isGhostRival ?? false,
                                    aiTierLabel: () {
                                      final session = hudState.session;
                                      if (session == null ||
                                          !session.isGhostRival) {
                                        return null;
                                      }
                                      final gid =
                                          session.guestId?.toLowerCase() ?? '';
                                      if (gid.contains('hard')) return 'HARD';
                                      if (gid.contains('medium') ||
                                          gid.contains('med')) {
                                        return 'MED';
                                      }
                                      if (gid.contains('easy')) return 'EASY';
                                      if (session.ghostAccuracy >= 0.86) {
                                        return 'HARD';
                                      }
                                      if (session.ghostAccuracy >= 0.74) {
                                        return 'MED';
                                      }
                                      return 'EASY';
                                    }(),
                                    comboStreak: hudState.comboStreak,
                                  );
                                },
                              ),
                            ),

                            SizedBox(height: 12.h),

                            // Active Round Strip + Mechanic Dispatch
                            Expanded(
                              child: BlocBuilder<ArenaDuelCubit, ArenaDuelState>(
                                buildWhen: (prev, curr) =>
                                    prev.currentQuestionIndex !=
                                        curr.currentQuestionIndex ||
                                    prev.isAnswered != curr.isAnswered ||
                                    prev.selectedOption !=
                                        curr.selectedOption ||
                                    prev.currentChallenge !=
                                        curr.currentChallenge ||
                                    prev.rivalCharactersTyped !=
                                        curr.rivalCharactersTyped ||
                                    prev.rapidCurrentItemIndex !=
                                        curr.rapidCurrentItemIndex ||
                                    prev.rapidMyCorrectItems !=
                                        curr.rapidMyCorrectItems,
                                builder: (context, roundState) {
                                  final activeChal =
                                      roundState.currentChallenge;
                                  if (activeChal == null) {
                                    return const SizedBox.shrink();
                                  }

                                  final totalRounds =
                                      roundState.session?.challenges.length ??
                                      7;

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ArenaRoundStrip(
                                        challenge: activeChal,
                                        currentRound:
                                            roundState.currentQuestionIndex + 1,
                                        totalRounds: totalRounds,
                                        isDark: isDark,
                                      ),
                                      SizedBox(height: 10.h),
                                      Expanded(
                                        child: AnimatedSwitcher(
                                          duration: VowlMotion.fast,
                                          switchInCurve: Curves.easeOut,
                                          switchOutCurve: Curves.easeIn,
                                          child: KeyedSubtree(
                                            key: ValueKey<int>(
                                              roundState.currentQuestionIndex,
                                            ),
                                            child: _buildRoundWidget(
                                              challenge: activeChal,
                                              state: roundState,
                                              user: user,
                                              isDark: isDark,
                                              isMidnight: isMidnight,
                                              borderColor: borderColor,
                                              textPrimary: textPrimary,
                                              textSecondary: textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            // Incoming PvP Rematch Request Overlay
              if (_incomingRematchRequester != null && authUser != null)
                Positioned.fill(
                  child: ArenaRematchOverlay(
                    requesterName: _incomingRematchRequester!,
                    onAccept: () => _acceptIncomingRematch(authUser),
                    onDecline: _declineIncomingRematch,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoundWidget({
    required ArenaChallenge challenge,
    required ArenaDuelState state,
    required UserEntity user,
    required bool isDark,
    required bool isMidnight,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final cubit = context.read<ArenaDuelCubit>();

    switch (challenge.mechanic) {
      case ArenaMechanicType.wordSnap:
        return ArenaWordSnapMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onSubmitWord: (spelled) => cubit.submitWordSnap(spelled, user),
        );

      case ArenaMechanicType.typeDuel:
        return ArenaTypeDuelMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onTextChanged: (text) => cubit.onTypeDuelTextChanged(text, user),
          onSubmitWord: (typed) => cubit.submitTypeDuel(typed, user),
        );

      case ArenaMechanicType.rapidJudge:
        return ArenaRapidJudgeMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onJudgeItem: (idx, judgedCorrect) =>
              cubit.submitRapidJudgment(idx, judgedCorrect, user),
        );

      case ArenaMechanicType.sentenceBuild:
        return ArenaSentenceBuildMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onSubmitSentence: (words) => cubit.submitSentenceBuild(words, user),
        );

      case ArenaMechanicType.spotError:
        return ArenaSpotErrorMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onTapToken: (idx) => cubit.submitSpotError(idx, user),
        );

      case ArenaMechanicType.speedSpell:
        return ArenaSpeedSpellMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onDraftChanged: (draft) => cubit.onSpeedSpellDraftChanged(draft),
          onSubmitLetters: (filled) => cubit.submitSpeedSpell(filled, user),
        );

      case ArenaMechanicType.mcq:
      case ArenaMechanicType.voiceDuel:
        return ArenaMcqMechanic(
          challenge: challenge,
          state: state,
          isDark: isDark,
          isMidnight: isMidnight,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onSelectOption: (idx) => cubit.selectOption(idx, user),
        );
    }
  }

  void _popDuelRoute(BuildContext context) {
    if (!mounted || !context.mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    if (nav.canPop()) {
      nav.pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRouter.arenaRoute);
    }
  }

  void _exitAfterMatchCompletion(BuildContext context) {
    if (_isExitingDuel) return;
    _isExitingDuel = true;

    bool isPrem = false;
    try {
      final authBloc = context.read<AuthBloc>();
      isPrem = authBloc.state.user?.isPremium ?? false;
      authBloc.add(AuthRefreshUser());
    } catch (_) {}
    if (!isPrem && di.sl.isRegistered<AdService>()) {
      final adService = di.sl<AdService>();
      adService.recordLevelCompletion();
      if (!_watchedPostMatchRewardedAd) {
        adService.showInterstitialAd(
          isPremium: false,
          onDismissed: () => _popDuelRoute(context),
        );
        return;
      }
    }
    _popDuelRoute(context);
  }

  Future<int?> _claimPostMatchAdBonus(
    BuildContext context,
    int bonusAmount,
  ) async {
    final user = context.read<AuthBloc>().state.user;
    if (_isClaimingPostMatchAd ||
        user == null ||
        user.isPremium ||
        _watchedPostMatchRewardedAd) {
      return null;
    }
    if (!di.sl.isRegistered<AdService>()) return null;

    _isClaimingPostMatchAd = true;
    final completer = Completer<int?>();
    var rewardEarned = false;

    try {
      await di.sl<AdService>().showRewardedAd(
        context: context,
        isPremium: false,
        onUserEarnedReward: (_) {
          rewardEarned = true;
        },
        onDismissed: () async {
          if (!rewardEarned) {
            if (!completer.isCompleted) completer.complete(null);
            return;
          }
          _watchedPostMatchRewardedAd = true;
          try {
            var credited = true;
            if (di.sl.isRegistered<UpdateUserCoins>()) {
              final res = await di.sl<UpdateUserCoins>()(
                UpdateUserCoinsParams(
                  amountChange: bonusAmount,
                  title: 'coin_history.arena_duel_ad_bonus',
                  isEarned: true,
                ),
              );
              res.fold((_) => credited = false, (_) => credited = true);
            }
            if (!credited) {
              _watchedPostMatchRewardedAd = false;
              if (context.mounted) {
                CustomSnackBar.show(
                  context: context,
                  message: 'Could not credit bonus coins. Please try again.',
                  type: CustomSnackBarType.error,
                );
              }
              if (!completer.isCompleted) completer.complete(null);
              return;
            }
            if (context.mounted) {
              try {
                final authBloc = context.read<AuthBloc>();
                authBloc.add(
                  AuthCoinsAwardedOptimistic(
                    amount: bonusAmount,
                    titleKey: 'coin_history.arena_duel_ad_bonus',
                  ),
                );
                authBloc.add(AuthRefreshUser());
              } catch (_) {}
              _triggerSound((s) => s.playCoinSparkle());
              CustomSnackBar.show(
                context: context,
                message: '+$bonusAmount bonus coins added!',
                type: CustomSnackBarType.success,
              );
            }
            if (!completer.isCompleted) completer.complete(bonusAmount);
          } catch (e) {
            _watchedPostMatchRewardedAd = false;
            debugPrint('[ArenaDuelScreen] Post-match ad bonus error: $e');
            if (!completer.isCompleted) completer.complete(null);
          }
        },
      );
      return await completer.future;
    } catch (e) {
      debugPrint('[ArenaDuelScreen] Rewarded ad trigger error: $e');
      if (!completer.isCompleted) completer.complete(null);
      return null;
    } finally {
      _isClaimingPostMatchAd = false;
    }
  }

  void _confirmExit(BuildContext context) {
    final cubit = context.read<ArenaDuelCubit>();
    if (cubit.state.isCompleted) {
      _exitAfterMatchCompletion(context);
      return;
    }

    final isWaiting = cubit.state.isWaitingForGuest;

    ArenaQuitMatchDialog.show(
      context: context,
      isWaitingLobby: isWaiting,
      onForfeit: () async {
        _isExitingDuel = true;
        _triggerSound((s) => s.stopAudio());
        final session = cubit.state.session;
        final authState = context.read<AuthBloc>().state;
        if (session != null && authState.user != null) {
          await di.sl<ArenaRepository>().forfeitMatch(
            roomCode: session.roomCode,
            userId: authState.user!.id,
          );
        }
        if (context.mounted) {
          _popDuelRoute(context);
        }
      },
    );
  }

  void _showResultDialog(BuildContext context, ArenaDuelState state) {
    if (_isResultDialogOpen || _isExitingDuel || !mounted) return;
    _isResultDialogOpen = true;

    final authState = context.read<AuthBloc>().state;
    final currentUserId = authState.user?.id ?? '';
    final isPremiumUser = authState.user?.isPremium ?? false;
    final session = state.session;
    final rivalName = session?.opponentName(currentUserId) ?? 'Challenger';
    final rivalPhoto = session?.opponentPhotoUrl(currentUserId);
    final myName =
        session?.myName(currentUserId) ??
        (authState.user?.safeDisplayName ?? 'You');
    final myPhoto =
        session?.myPhotoUrl(currentUserId) ?? authState.user?.photoUrl;
    final totalRounds = session?.challenges.length ?? 7;
    final bonusAmount = (state.isWinner || state.isDraw)
        ? state.payoutCoins.clamp(10, 100)
        : 20;

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Arena Result',
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogCtx, _, _) {
        _resultDialogContext = dialogCtx;
        return ArenaResultDialog(
          isWinner: state.isWinner,
        isDraw: state.isDraw,
        isSpeedTieBreak: state.isSpeedTieBreak,
        speedDiffSeconds: state.speedDiffSeconds,
        myScore: state.myScore,
        rivalScore: state.rivalScore,
        myCorrectCount: state.myCorrectCount,
        rivalCorrectCount: state.rivalCorrectCount,
        myTotalTimeMs: state.myTotalTimeMs,
        rivalTotalTimeMs: state.rivalTotalTimeMs,
        rivalName: rivalName,
        rivalPhotoUrl: rivalPhoto,
        myName: myName,
        myPhotoUrl: myPhoto,
        payoutCoins: state.payoutCoins,
        roomCode: session?.roomCode ?? '',
        isAiRival: session?.isGhostRival ?? false,
        totalRounds: totalRounds,
        myDuelWins: authState.user?.duelWins ?? 0,
        rivalDuelWins: session?.opponentDuelWins(currentUserId) ?? 0,
        roundResults: state.roundResults,
        isPremium: isPremiumUser,
        initialAdBonusClaimed: _watchedPostMatchRewardedAd,
        onWatchBonusAd:
            (!isPremiumUser && di.sl.isRegistered<AdService>())
            ? () => _claimPostMatchAdBonus(context, bonusAmount)
            : null,
        onRematch: () {
          if (authState.status == AuthStatus.authenticated &&
              authState.user != null) {
            _triggerRematch(context, authState.user!, session, dialogCtx);
          }
        },
        onClose: () {
          _isResultDialogOpen = false;
          _resultDialogContext = null;
          Navigator.of(dialogCtx).pop();
          _exitAfterMatchCompletion(context);
        },
        );
      },
    ).whenComplete(() {
      _isResultDialogOpen = false;
      _resultDialogContext = null;
    });
  }

  Future<void> _triggerRematch(
    BuildContext context,
    UserEntity user,
    ArenaDuelSession? completedSession,
    BuildContext dialogCtx,
  ) async {
    final authState = context.read<AuthBloc>().state;
    final liveUser = authState.user;
    final currentUser = (liveUser != null && liveUser.coins >= user.coins)
        ? liveUser
        : user;

    if (!await ArenaNetworkHelper.ensureOnline(context)) return;
    if (!context.mounted) return;

    if (currentUser.coins < 30) {
      ArenaRefuelHelper.showRefuelDialog(
        context: context,
        user: currentUser,
        onRefuelSuccess: () {
          if (context.mounted) {
            final refreshed = context.read<AuthBloc>().state.user;
            final updatedUser = (refreshed != null && refreshed.coins >= 30)
                ? refreshed
                : currentUser.copyWith(coins: currentUser.coins + 30);
            _triggerRematch(context, updatedUser, completedSession, dialogCtx);
          }
        },
      );
      return;
    }

    if (dialogCtx.mounted && Navigator.of(dialogCtx).canPop()) {
      Navigator.of(dialogCtx).pop();
      _isResultDialogOpen = false;
    }

    // Ghost AI rematch: instant launch with same AI tier & new challenges
    if (completedSession != null && completedSession.isGhostRival) {
      try {
        final repo = di.sl<ArenaRepository>();
        final oppId = completedSession.guestId ?? 'computer_medium';
        final oppName = completedSession.opponentName(currentUser.id);
        final oppPhoto = completedSession.opponentPhotoUrl(currentUser.id);
        final oppWins = completedSession.opponentDuelWins(currentUser.id);
        final newSession = await repo.rematchGhostAi(
          currentUser: currentUser,
          previousGuestId: oppId,
          previousGuestName: oppName,
          previousGuestPhotoUrl: oppPhoto,
          previousAccuracy: completedSession.ghostAccuracy,
          previousOpponentDuelWins: oppWins,
        );
        if (context.mounted) {
          Navigator.of(
            context,
            rootNavigator: true,
          ).pushReplacement(ArenaDuelScreen.route(session: newSession));
        }
      } catch (e) {
        if (context.mounted) {
          CustomSnackBar.show(
            context: context,
            message: 'Could not start AI rematch.',
            type: CustomSnackBarType.error,
          );
          _showResultDialog(context, context.read<ArenaDuelCubit>().state);
        }
      }
      return;
    }

    // Live PvP rematch handshake
    if (completedSession != null && !completedSession.isGhostRival) {
      setState(() => _waitingForRematchAccept = true);
      try {
        await di.sl<ArenaRepository>().sendRematchRequest(
          roomCode: completedSession.roomCode,
          requesterId: currentUser.id,
          requesterName: currentUser.safeDisplayName,
        );
        if (context.mounted) {
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'arena.rematch_sent',
              fallback: 'Rematch request sent.',
            ),
            type: CustomSnackBarType.info,
          );
        }
      } catch (e) {
        if (context.mounted) {
          setState(() => _waitingForRematchAccept = false);
          CustomSnackBar.show(
            context: context,
            message: 'Failed to send rematch request.',
            type: CustomSnackBarType.error,
          );
          _showResultDialog(context, context.read<ArenaDuelCubit>().state);
        }
      }
    }
  }
}
