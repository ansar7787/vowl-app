import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/wardrobe_slot_strip.dart';

/// Compact asymmetric 2-column Live Companion Studio card: tap the Buddy on the
/// left to cycle expressions; manage nickname, Reset Look, and 4 slots right.
class BuddyStudioStageCard extends StatelessWidget {
  final UserEntity user;
  final String previewEmotion;
  final VoidCallback onCycleEmotion;
  final VoidCallback onRenameTap;
  final VoidCallback onResetLook;
  final void Function(AccessorySlot slot, String? equippedId) onSlotTap;

  const BuddyStudioStageCard({
    super.key,
    required this.user,
    required this.previewEmotion,
    required this.onCycleEmotion,
    required this.onRenameTap,
    required this.onResetLook,
    required this.onSlotTap,
  });

  String? _reactionLabel(String emotion) {
    switch (emotion) {
      case 'happy':
        return 'Happy';
      case 'closed':
        return 'Resting';
      case 'sad':
        return 'Sad';
      case 'worried':
        return 'Curious';
      case 'thinking':
        return 'Thinking';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final buddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final buddyName = VowlAssets.resolveBuddyDisplayName(
      buddyKey,
      customNickname: user.getBuddyNickname(buddyKey),
      context: context,
    );
    final buddyTrait = VowlAssets.getMascotTrait(buddyKey, context: context);
    final equipped = user.effectiveEquippedAccessories;
    final reaction = _reactionLabel(previewEmotion);

    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackStage = width < 330 || textScale >= 1.45;

    final avatarStage = Semantics(
      button: true,
      label: 'Tap $buddyName to react',
      child: Material(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onCycleEmotion,
          child: Container(
            width: stackStage ? double.infinity : 104,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: reaction != null
                    ? brandAccent.withValues(alpha: 0.45)
                    : tokens.borderSubtle,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RepaintBoundary(
                  child: BuddyAvatar(
                    buddyKey: buddyKey,
                    emotion: previewEmotion,
                    equipped: equipped,
                    size: 76,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reaction ?? 'Tap to react',
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: reaction != null
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: reaction != null
                        ? brandAccent
                        : tokens.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final controlsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    buddyName,
                    softWrap: true,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  BuddyEditChip(onTap: onRenameTap),
                ],
              ),
            ),
            if (equipped.isNotEmpty)
              Material(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onResetLook,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.restart_alt_rounded,
                          size: 13,
                          color: tokens.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Reset',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.brandTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${equipped.length}/4',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: brandAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          buddyTrait,
          softWrap: true,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        WardrobeSlotStrip(equipped: equipped, onSlotTap: onSlotTap),
      ],
    );

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(12),
      child: stackStage
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                avatarStage,
                const SizedBox(height: 12),
                controlsColumn,
              ],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  avatarStage,
                  const SizedBox(width: 12),
                  Expanded(child: controlsColumn),
                ],
              ),
            ),
    );
  }
}
