import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_lobby_split_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_quit_match_dialog.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean Swiss Bento 1v1 Arena Private Room Waiting Lobby with real-time guest
/// listener, Copy/Share Challenge Card actions, and guaranteed 30-coin refund.
class ArenaLobbyWaitingScreen extends StatefulWidget {
  final ArenaDuelSession session;

  const ArenaLobbyWaitingScreen({super.key, required this.session});

  static Route<void> route({required ArenaDuelSession session}) {
    return MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ArenaLobbyWaitingScreen(session: session),
    );
  }

  @override
  State<ArenaLobbyWaitingScreen> createState() =>
      _ArenaLobbyWaitingScreenState();
}

class _ArenaLobbyWaitingScreenState extends State<ArenaLobbyWaitingScreen>
    with SingleTickerProviderStateMixin {
  StreamSubscription<ArenaDuelSession>? _roomSub;
  late final AnimationController _radarController;
  late final Animation<double> _radarAnimation;
  bool _isCanceling = false;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _radarAnimation = CurvedAnimation(
      parent: _radarController,
      curve: Curves.easeInOut,
    );

    if (di.sl.isRegistered<SoundService>()) {
      try {
        di.sl<SoundService>().precacheArenaSounds();
      } catch (_) {}
    }

    _roomSub = di.sl<ArenaRepository>()
        .listenToRoom(widget.session.roomCode)
        .listen((updated) {
          if (updated.guestId != null && updated.status == 'in_progress') {
            _onChallengerJoined(updated);
          }
        });
  }

  void _onChallengerJoined(ArenaDuelSession activeSession) {
    if (!mounted) return;
    try {
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playArenaMatchFound();
      }
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().heavy();
      }
    } catch (_) {}

    CustomSnackBar.show(
      context: context,
      message:
          '${activeSession.guestName ?? "Challenger"} joined. Match starting...',
      type: CustomSnackBarType.success,
      duration: const Duration(seconds: 2),
    );

    Navigator.of(context, rootNavigator: true).pushReplacement(
      ArenaDuelScreen.route(
        session: activeSession,
        hasPlayedPreMatchAudio: true,
      ),
    );
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _radarController.dispose();
    super.dispose();
  }

  Future<void> _handleCancelRoom() async {
    if (_isCanceling) return;
    final shouldForfeit = await ArenaQuitMatchDialog.show(
      context: context,
      isWaitingLobby: true,
      onForfeit: () {},
    );
    if (shouldForfeit != true || !mounted) return;

    setState(() => _isCanceling = true);
    try {
      final user = context.read<AuthBloc>().state.user;
      if (user != null) {
        await di.sl<ArenaRepository>().forfeitMatch(
          roomCode: widget.session.roomCode,
          userId: user.id,
        );
      }
      if (mounted) {
        context.read<AuthBloc>().add(const AuthReloadUser());
        CustomSnackBar.show(
          context: context,
          message: 'Room dissolved. 30 coins have been refunded.',
          type: CustomSnackBarType.info,
        );
      }
    } catch (e) {
      debugPrint('[ArenaLobbyWaitingScreen] Cancel room error: $e');
    }

    if (!mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    if (nav.canPop()) {
      nav.pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRouter.gamesRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final user = context.watch<AuthBloc>().state.user;
    final roomCode = widget.session.roomCode.toUpperCase();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleCancelRoom();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Material(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _handleCancelRoom,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Icon(
                            LucideIcons.x,
                            size: 18,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Private Duel Lobby',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.rewardContainer,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: (context.isDark
                                  ? AppColors.amber400
                                  : AppColors.amber600)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const VowlCoinIcon(size: 13),
                          const SizedBox(width: 5),
                          Text(
                            '30 · Win 50',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ArenaLobbySplitCard(
                  hostUser: user,
                  radarAnimation: _radarAnimation,
                ),
                const SizedBox(height: 16),
                ArenaLobbyRoomCodeCard(
                  roomCode: roomCode,
                  hostUser: user,
                ),
                const Spacer(),
                VowlBentoButton(
                  label: 'Close Room & Refund (30 coins)',
                  minHeight: 46,
                  backgroundColor: tokens.errorContainer,
                  foregroundColor: tokens.error,
                  borderColor: tokens.error.withValues(alpha: 0.35),
                  loadingChild: _isCanceling
                      ? VowlMicroLoader(size: 16, color: tokens.error)
                      : null,
                  onTap: _isCanceling ? null : _handleCancelRoom,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
