import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/utils/arena_network_helper.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_matchmaking_faceoff_view.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_matchmaking_search_view.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

enum _MatchStage { searching, faceOff, countdown }

/// Clean Swiss Bento 1v1 Matchmaking Screen with guaranteed stake refund on
/// cancellation, VS face-off reveal, and `3..2..1` launch transition.
class ArenaMatchmakingScreen extends StatefulWidget {
  final UserEntity user;

  const ArenaMatchmakingScreen({super.key, required this.user});

  static Route<void> route({required UserEntity user}) {
    return MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ArenaMatchmakingScreen(user: user),
    );
  }

  @override
  State<ArenaMatchmakingScreen> createState() => _ArenaMatchmakingScreenState();
}

class _ArenaMatchmakingScreenState extends State<ArenaMatchmakingScreen> {
  _MatchStage _stage = _MatchStage.searching;
  ArenaDuelSession? _session;
  bool _isCanceled = false;
  bool _hasRefunded = false;

  Timer? _searchTickerTimer;
  Timer? _faceOffTimer;
  Timer? _countdownTimer;
  int _secondsElapsed = 0;
  int _messageIndex = 0;
  int _countdownNumber = 3;

  @override
  void initState() {
    super.initState();
    ArenaMatchmakingAssets.prewarm();
    if (di.sl.isRegistered<SoundService>()) {
      try {
        di.sl<SoundService>().precacheArenaSounds();
      } catch (_) {}
    }
    _searchTickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _secondsElapsed++;
        _messageIndex = (_messageIndex + 1) % ArenaMatchmakingAssets.statusMessages.length;
      });
    });
    _executeMatchmaking();
  }

  Future<void> _executeMatchmaking() async {
    if (!await ArenaNetworkHelper.ensureOnline(context)) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    try {
      final session = await di.sl<ArenaRepository>().quickMatch(
        currentUser: widget.user,
      );
      if (_isCanceled || !mounted) {
        await _refundIfCanceled();
        return;
      }
      _onRivalFound(session);
    } catch (e) {
      debugPrint('[ArenaMatchmakingScreen] Matchmaking error: $e');
      if (_isCanceled) return;
      if (mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'arena.matchmaking_failed',
            fallback:
                'Matchmaking failed. Please check your connection and try again!',
          ),
          type: CustomSnackBarType.error,
        );
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _refundIfCanceled() async {
    if (_hasRefunded) return;
    _hasRefunded = true;
    try {
      await di.sl<ArenaRepository>().refundStake(userId: widget.user.id);
    } catch (e) {
      debugPrint('[ArenaMatchmakingScreen] Refund error: $e');
    }
    if (mounted) {
      context.read<AuthBloc>().add(const AuthReloadUser());
    }
  }

  void _onRivalFound(ArenaDuelSession session) {
    _searchTickerTimer?.cancel();
    try {
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playArenaMatchFound();
      }
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().heavy();
      }
    } catch (_) {}

    setState(() {
      _session = session;
      _stage = _MatchStage.faceOff;
    });

    _faceOffTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) _startCountdown();
    });
  }

  void _startCountdown() {
    setState(() {
      _stage = _MatchStage.countdown;
      _countdownNumber = 3;
    });
    try {
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playArenaCountdown();
      }
    } catch (_) {}

    _countdownTimer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdownNumber > 1) {
        setState(() => _countdownNumber--);
      } else {
        t.cancel();
        if (_session != null) {
          Navigator.of(context, rootNavigator: true).pushReplacement(
            ArenaDuelScreen.route(
              session: _session!,
              hasPlayedPreMatchAudio: true,
            ),
          );
        }
      }
    });
  }

  Future<void> _handleCancel() async {
    if (_stage != _MatchStage.searching) return;
    _isCanceled = true;
    _searchTickerTimer?.cancel();
    try {
      await di.sl<ArenaRepository>().cancelMatchmaking(userId: widget.user.id);
    } catch (_) {}
    await _refundIfCanceled();
    if (!mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    if (nav.canPop()) {
      nav.pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRouter.gamesRoute);
    }
  }

  @override
  void dispose() {
    _isCanceled = true;
    _searchTickerTimer?.cancel();
    _faceOffTimer?.cancel();
    _countdownTimer?.cancel();
    if (_stage == _MatchStage.searching && !_hasRefunded) {
      try {
        final repo = di.sl<ArenaRepository>();
        repo.cancelMatchmaking(userId: widget.user.id);
        repo.refundStake(userId: widget.user.id);
      } catch (_) {}
    }
    super.dispose();
  }

  String get _formattedTime {
    final m = (_secondsElapsed ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsElapsed % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stage == _MatchStage.searching) _handleCancel();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                ArenaMatchmakingTopBar(
                  showCancel: _stage == _MatchStage.searching,
                  onCancel: _handleCancel,
                ),
                Expanded(
                  child: Center(
                    child: _stage == _MatchStage.searching
                        ? ArenaMatchmakingSearchingView(
                            photoUrl: widget.user.photoUrl,
                            formattedTime: _formattedTime,
                            messageIndex: _messageIndex,
                            statusText: context.tr(
                              ArenaMatchmakingAssets.statusMessages[_messageIndex].key,
                              fallback: ArenaMatchmakingAssets.statusMessages[_messageIndex].fallback,
                            ),
                          )
                        : ArenaMatchmakingFaceOffView(
                            session: _session,
                            user: widget.user,
                            isCountdown: _stage == _MatchStage.countdown,
                            countdownNumber: _countdownNumber,
                          ),
                  ),
                ),
                if (_stage == _MatchStage.searching) ...[
                  VowlBentoButton(
                    label: context.tr(
                      'arena.cancel_matchmaking',
                      fallback: 'Cancel Matchmaking',
                    ),
                    minHeight: 46,
                    backgroundColor: tokens.bentoCompartment,
                    foregroundColor: tokens.textSecondary,
                    borderColor: tokens.border,
                    onTap: _handleCancel,
                  ),
                  const SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
