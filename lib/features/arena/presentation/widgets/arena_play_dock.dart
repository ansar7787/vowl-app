import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/presentation/utils/arena_room_actions.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean, shimmer-free pinned Swiss Bento action dock for 1v1 Arena entry.
class ArenaPlayDock extends StatelessWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;
  final double bottomInset;

  const ArenaPlayDock({
    super.key,
    required this.user,
    required this.isDark,
    this.isMidnight = false,
    required this.bottomInset,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackButtons =
        MediaQuery.sizeOf(context).width < 360 || textScale >= 1.35;

    final playButton = VowlBentoButton(
      label: context.tr('arena.play_duel_cta', fallback: 'Play Duel · 30'),
      leadingIcon: LucideIcons.swords,
      minHeight: 48,
      backgroundColor: AppColors.indigo600,
      foregroundColor: Colors.white,
      onTap: () => ArenaRoomActions.startQuickMatch(context, user),
    );

    final friendButton = VowlBentoButton(
      label: context.tr('arena.friend_room_cta', fallback: 'Friend Room'),
      leadingIcon: LucideIcons.users,
      minHeight: 48,
      backgroundColor: tokens.bentoCompartment,
      foregroundColor: brandAccent,
      borderColor: tokens.border,
      onTap: () => ArenaRoomActions.showFriendChallengeSheet(context, user),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottomInset),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: tokens.divider, width: 1.0)),
      ),
      child: stackButtons
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                playButton,
                const SizedBox(height: 8),
                friendButton,
              ],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: playButton),
                  const SizedBox(width: 10),
                  Expanded(child: friendButton),
                ],
              ),
            ),
    );
  }
}
