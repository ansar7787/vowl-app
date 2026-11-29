import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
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
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Shared navigation and modal actions for launching Quick Match, joining by
/// room code, and creating private Friend Invite rooms from any Arena surface.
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
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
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
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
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

      if (context.mounted) {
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
      }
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
    if (!await ArenaNetworkHelper.ensureOnline(context)) return;
    if (!context.mounted) return;

    _withEntryCoins(
      context,
      fallbackUser,
      onReady: (readyUser) => _openJoinRoomDialog(context, readyUser),
    );
  }

  static void _openJoinRoomDialog(
    BuildContext context,
    UserEntity liveUser,
  ) {

    final controller = TextEditingController();
    bool isJoining = false;
    final clipboardCandidateNotifier = ValueNotifier<String?>(null);
    bool isDialogDisposed = false;

    Clipboard.getData(Clipboard.kTextPlain)
        .then((clip) {
          if (isDialogDisposed) return;
          final text = clip?.text;
          if (text != null && text.trim().isNotEmpty) {
            final extracted = extractDuelRoomCode(text);
            if (extracted.length >= 4 &&
                extracted.length <= 16 &&
                !extracted.contains(' ')) {
              clipboardCandidateNotifier.value = extracted;
            }
          }
        })
        .catchError((_) {});

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final isMidnight =
              isDark && Theme.of(ctx).scaffoldBackgroundColor == Colors.black;
          final cardBg = isMidnight
              ? AppColors.midnightSurface
              : (isDark ? const Color(0xFF131A29) : Colors.white);
          final textPrimary = isDark ? Colors.white : AppColors.slate900;
          final textSecondary = isDark
              ? AppColors.slate400
              : AppColors.slate600;
          final borderCol = isDark
              ? AppColors.indigo500.withValues(alpha: 0.22)
              : AppColors.indigo500.withValues(alpha: 0.16);

          Future<void> submitJoin() async {
            if (isJoining) return;
            final code = extractDuelRoomCode(controller.text);
            if (code.isEmpty) return;

            if (!await ArenaNetworkHelper.ensureOnline(context)) {
              setDialogState(() => isJoining = false);
              return;
            }
            if (!context.mounted) return;

            setDialogState(() => isJoining = true);
            try {
              final currentUser =
                  context.read<AuthBloc>().state.user ?? liveUser;
              final repo = di.sl<ArenaRepository>();
              final session = await repo.joinRoom(
                roomCode: code,
                currentUser: currentUser,
              );
              if (dialogCtx.mounted) {
                Navigator.of(dialogCtx).pop();
              }
              if (context.mounted) {
                Navigator.of(
                  context,
                  rootNavigator: true,
                ).push(ArenaDuelScreen.route(session: session));
              }
            } catch (e) {
              setDialogState(() => isJoining = false);
              if (context.mounted) {
                final errorMsg = e
                    .toString()
                    .replaceFirst('Exception: ', '')
                    .trim();
                CustomSnackBar.show(
                  context: context,
                  message: errorMsg.isNotEmpty
                      ? errorMsg
                      : context.tr(
                          'arena.join_room_error',
                          fallback: 'Could not join duel room.',
                        ),
                  type: CustomSnackBarType.error,
                );
              }
            }
          }

          return Dialog(
            backgroundColor: cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24.r),
              side: BorderSide(color: borderCol, width: 1.0),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.cardSpacious),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: AppColors.indigo500.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          LucideIcons.swords,
                          color: AppColors.indigo500,
                          size: 18.sp,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          context.tr(
                            'arena.join_duel_title',
                            fallback: 'Join 1v1 Duel',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          LucideIcons.x,
                          size: 18.sp,
                          color: textSecondary,
                        ),
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                      ),
                    ],
                  ),

                  SizedBox(height: 12.h),

                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amber500.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: AppColors.amber500.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.coins,
                          size: 13.r,
                          color: AppColors.amber500,
                        ),
                        SizedBox(width: 5.w),
                        Expanded(
                          child: Text(
                            context.tr(
                              'arena.entry_stakes_label',
                              fallback:
                                  'Entry: 30 coins · Win: 50 coins + 5 XP',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.amber500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 14.h),

                  Text(
                    context.tr(
                      'arena.enter_room_code_prompt',
                      fallback: 'Enter the room code shared by your challenger:',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      color: textSecondary,
                    ),
                  ),

                  SizedBox(height: 10.h),

                  ValueListenableBuilder<String?>(
                    valueListenable: clipboardCandidateNotifier,
                    builder: (context, clipboardCandidate, _) {
                      if (clipboardCandidate == null ||
                          controller.text.isNotEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () {
                            controller.text = clipboardCandidate;
                            setDialogState(() {});
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            margin: EdgeInsets.only(bottom: 8.h),
                            decoration: BoxDecoration(
                              color: AppColors.indigo500.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(
                                color: AppColors.indigo500.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.clipboardPaste,
                                  size: 12.r,
                                  color: AppColors.indigo500,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  'Paste "$clipboardCandidate"',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.indigo500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => submitJoin(),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: textPrimary,
                    ),
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      hintText: 'e.g. VOWL-DUEL-482913',
                      hintStyle: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: textSecondary.withValues(alpha: 0.6),
                      ),
                      prefixIcon: Icon(
                        LucideIcons.keyRound,
                        size: 16.r,
                        color: isDark
                            ? AppColors.indigo400
                            : AppColors.indigo600,
                      ),
                      suffixIcon: controller.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                LucideIcons.x,
                                size: 14.r,
                                color: textSecondary,
                              ),
                              onPressed: () {
                                controller.clear();
                                setDialogState(() {});
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF070A12)
                          : const Color(0xFFF1F5F9),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide(color: borderCol),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide(color: borderCol),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(
                          color: AppColors.indigo500,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 18.h),

                  ElevatedButton(
                    onPressed: isJoining ? null : submitJoin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.indigo500,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, 44.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      elevation: 0,
                    ),
                    child: isJoining
                        ? const VowlMicroLoader(color: Colors.white, size: 16)
                        : Text(
                            context.tr(
                              'arena.enter_duel_cta',
                              fallback: 'Join Match (30 coins)',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),

                  SizedBox(height: 8.h),

                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: Text(
                      context.tr('arena.cancel', fallback: 'Cancel'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      isDialogDisposed = true;
      clipboardCandidateNotifier.dispose();
      controller.dispose();
    });
  }
}
