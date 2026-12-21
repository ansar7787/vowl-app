import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_lobby_waiting_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_matchmaking_screen.dart';
import 'package:vowl/features/arena/presentation/utils/arena_network_helper.dart';
import 'package:vowl/features/arena/presentation/utils/arena_refuel_helper.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_challenge_friend_sheet.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Shared navigation and modal actions for starting Quick Match, creating a
/// Private Invite Room, and joining by room code from any Arena surface.
class ArenaRoomActions {
  ArenaRoomActions._();

  static String extractDuelRoomCode(String raw) {
    var code = raw.trim().toUpperCase();
    if (code.contains('/DUEL/')) {
      code = code
          .split('/DUEL/')
          .last
          .split('?')
          .first
          .split('#')
          .first
          .split('/')
          .first
          .trim();
    } else if (code.contains('CODE=')) {
      code = code.split('CODE=').last.split('&').first.split('#').first.trim();
    }
    return code;
  }

  static void _hapticSelection() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  static void _withEntryCoins(
    BuildContext context,
    UserEntity fallbackUser, {
    required void Function(UserEntity readyUser) onReady,
  }) {
    final liveUser = context.read<AuthBloc>().state.user ?? fallbackUser;
    if (liveUser.coins >= 30) {
      onReady(liveUser);
      return;
    }

    ArenaRefuelHelper.showRefuelDialog(
      context: context,
      user: liveUser,
      onRefuelSuccess: () {
        if (!context.mounted) return;
        final refreshed = context.read<AuthBloc>().state.user;
        final updatedUser = (refreshed != null && refreshed.coins >= 30)
            ? refreshed
            : liveUser.copyWith(coins: liveUser.coins + 30);
        onReady(updatedUser);
      },
    );
  }

  static Future<void> startQuickMatch(
    BuildContext context,
    UserEntity fallbackUser,
  ) async {
    _hapticSelection();
    if (!await ArenaNetworkHelper.ensureOnline(context)) return;
    if (!context.mounted) return;

    _withEntryCoins(
      context,
      fallbackUser,
      onReady: (readyUser) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).push(ArenaMatchmakingScreen.route(user: readyUser));
      },
    );
  }

  static Future<void> createDuelInvite(
    BuildContext context,
    UserEntity fallbackUser,
  ) async {
    _hapticSelection();
    if (!await ArenaNetworkHelper.ensureOnline(context)) return;
    if (!context.mounted) return;

    _withEntryCoins(
      context,
      fallbackUser,
      onReady: (readyUser) => _launchDuelInvite(context, readyUser),
    );
  }

  static Future<void> _launchDuelInvite(
    BuildContext context,
    UserEntity liveUser,
  ) async {
    try {
      final repo = di.sl<ArenaRepository>();
      final session = await repo.createRoomCode(currentUser: liveUser);
      if (!context.mounted) return;

      Navigator.of(
        context,
        rootNavigator: true,
      ).push(ArenaLobbyWaitingScreen.route(session: session));

      ShareCardPreviewModal.show(
        context: context,
        data: ShareCardData.fromDuelInvite(
          userName: liveUser.safeDisplayName,
          userPhotoUrl: liveUser.photoUrl,
          roomCode: session.roomCode,
        ),
      );
    } catch (e) {
      debugPrint('[ArenaRoomActions] Create duel invite error: $e');
      if (context.mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'arena.create_invite_error',
            fallback: 'Could not create invite room. Please try again!',
          ),
          type: CustomSnackBarType.error,
        );
      }
    }
  }

  static Future<void> showJoinRoomDialog(
    BuildContext context,
    UserEntity fallbackUser,
  ) async {
    await showFriendChallengeSheet(context, fallbackUser);
  }

  static Future<void> showFriendChallengeSheet(
    BuildContext context,
    UserEntity fallbackUser,
  ) async {
    _hapticSelection();
    if (!await ArenaNetworkHelper.ensureOnline(context)) return;
    if (!context.mounted) return;

    _withEntryCoins(
      context,
      fallbackUser,
      onReady: (readyUser) {
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: context.tokens.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (sheetCtx) => ArenaChallengeFriendSheet(
            extractCode: extractDuelRoomCode,
            onCreateRoom: () async {
              if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
              if (context.mounted) await _launchDuelInvite(context, readyUser);
            },
            onJoinRoom: (code) async {
              final navigator = Navigator.of(context, rootNavigator: true);
              final joinErrMsg = context.tr(
                'arena.join_room_error',
                fallback: 'Could not join duel room.',
              );
              if (!await ArenaNetworkHelper.ensureOnline(context)) {
                return 'Check your internet connection and try again.';
              }
              if (!context.mounted) return null;
              try {
                final currentUser =
                    context.read<AuthBloc>().state.user ?? readyUser;
                final session = await di.sl<ArenaRepository>().joinRoom(
                  roomCode: code,
                  currentUser: currentUser,
                );
                if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                if (context.mounted) {
                  navigator.push(ArenaDuelScreen.route(session: session));
                }
                return null;
              } catch (e) {
                final msg = e.toString().replaceFirst('Exception: ', '').trim();
                return msg.isNotEmpty ? msg : joinErrMsg;
              }
            },
          ),
        );
      },
    );
  }
}
