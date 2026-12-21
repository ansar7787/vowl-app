import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Clean Swiss Bento Head-to-Head Host Ready vs Challenger Waiting card.
class ArenaLobbySplitCard extends StatelessWidget {
  final UserEntity? hostUser;
  final Animation<double> radarAnimation;

  const ArenaLobbySplitCard({
    super.key,
    required this.hostUser,
    required this.radarAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  UserAvatar(photoUrl: hostUser?.photoUrl, size: 50),
                  const SizedBox(height: 8),
                  Text(
                    hostUser?.safeDisplayName ?? 'Host',
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.successContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Ready',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.brandTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'VS',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: brandAccent,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RepaintBoundary(
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: radarAnimation,
                            builder: (_, _) {
                              final s = 0.85 + (radarAnimation.value * 0.30);
                              final opacity = (1.0 - radarAnimation.value)
                                  .clamp(0.0, 1.0);
                              return Container(
                                width: 50 * s,
                                height: 50 * s,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: brandAccent.withValues(
                                      alpha: opacity * 0.45,
                                    ),
                                    width: 1.5,
                                  ),
                                ),
                              );
                            },
                          ),
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tokens.bentoCompartment,
                              border: Border.all(
                                color: brandAccent.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Icon(
                              LucideIcons.userPlus,
                              size: 18,
                              color: brandAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Challenger',
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.rewardContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Waiting...',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: goldAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean Swiss Bento Room Code display & Copy/Share action card for
/// [ArenaLobbyWaitingScreen].
class ArenaLobbyRoomCodeCard extends StatelessWidget {
  final String roomCode;
  final UserEntity? hostUser;

  const ArenaLobbyRoomCodeCard({
    super.key,
    required this.roomCode,
    required this.hostUser,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            'ROOM CODE',
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: tokens.textTertiary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            roomCode,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: brandAccent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Share this code or invite card with your friend to start.',
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: VowlBentoButton(
                    label: 'Copy Code',
                    leadingIcon: LucideIcons.copy,
                    minHeight: 44,
                    backgroundColor: tokens.bentoCompartment,
                    foregroundColor: brandAccent,
                    borderColor: brandAccent.withValues(alpha: 0.35),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: roomCode));
                      CustomSnackBar.show(
                        context: context,
                        message: 'Room code copied to clipboard.',
                        type: CustomSnackBarType.success,
                        duration: const Duration(seconds: 2),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: VowlBentoButton(
                    label: 'Share Card',
                    leadingIcon: LucideIcons.share2,
                    minHeight: 44,
                    backgroundColor: AppColors.indigo600,
                    foregroundColor: Colors.white,
                    onTap: () {
                      if (hostUser == null) return;
                      ShareCardPreviewModal.show(
                        context: context,
                        data: ShareCardData.fromDuelInvite(
                          userName: hostUser!.safeDisplayName,
                          userPhotoUrl: hostUser!.photoUrl,
                          roomCode: roomCode,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
