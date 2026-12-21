import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

/// Compact horizontal Clean Swiss Bento Learner Passport (`<= 240` lines).
///
/// Serves as the `RepaintBoundary` capture target for sharing and unifies
/// avatar/name editing, rank title, buddy link, and single `Lv.X` XP progress.
class ProfilePassportCard extends StatelessWidget {
  final UserEntity user;
  final String? immediatePhotoUrl;
  final bool isUploading;
  final GlobalKey? repaintKey;
  final VoidCallback onEditPhoto;
  final VoidCallback onEditName;
  final VoidCallback onHaptic;

  const ProfilePassportCard({
    super.key,
    required this.user,
    required this.onEditPhoto,
    required this.onEditName,
    required this.onHaptic,
    this.immediatePhotoUrl,
    this.isUploading = false,
    this.repaintKey,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final accent = user.isPremium ? amberAccent : indigoAccent;

    const xpPerLevel = UserGameConstants.kXpPerLevel;
    final xpInLevel = user.totalExp % xpPerLevel;
    final xpProgress = (xpInLevel / xpPerLevel).clamp(0.0, 1.0);
    final rankTitle = ProfileRankHelper.resolveRankTitle(context, user.level);
    final buddyName = VowlAssets.resolveBuddyDisplayName(
      user.vowlMascot,
      customNickname: user.getBuddyNickname(user.vowlMascot),
      context: context,
    );

    final displayName =
        (user.displayName != null && user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : user.getSafeDisplayName(
            fallback: context.tr(
              'profile.default_name',
              fallback: 'Learner',
            ),
          );

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackXpFooter = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    final card = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      borderColor: user.isPremium ? amberAccent : tokens.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                button: true,
                label: context.tr('profile.edit_photo', fallback: 'Edit profile photo'),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () { onHaptic(); onEditPhoto(); },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      UserAvatar(photoUrl: immediatePhotoUrl ?? user.photoUrl, size: 56, borderRadius: 12, border: Border.all(color: accent, width: 1.5)),
                      if (isUploading)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                            child: const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))),
                          ),
                        ),
                      PositionedDirectional(
                        bottom: -3,
                        end: -3,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(7), border: Border.all(color: tokens.surface, width: 1.5)),
                          child: const Icon(Icons.camera_alt_rounded, size: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () { onHaptic(); onEditName(); },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 36),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  displayName,
                                  softWrap: true,
                                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary, letterSpacing: -0.3),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Semantics(
                          container: true,
                          button: true,
                          label: context.tr('common.edit', fallback: 'Edit'),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () { onHaptic(); onEditName(); },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                              decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(8), border: Border.all(color: tokens.border, width: 1.0)),
                              child: Icon(Icons.edit_rounded, size: 14, color: indigoAccent),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(6), border: Border.all(color: tokens.border, width: 1)),
                          child: Text(
                            '$rankTitle · Lv.${user.level}',
                            style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: accent, fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () { onHaptic(); context.push(AppRouter.vowlMascotRoute); },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(6), border: Border.all(color: tokens.border, width: 1)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                BuddyAvatar(
                                  buddyKey: VowlAssets.resolveMascotKey(
                                    user.vowlMascot,
                                  ),
                                  emotion: 'happy',
                                  equipped: user.effectiveEquippedAccessories,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    buddyName,
                                    softWrap: true,
                                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700, color: tokens.textSecondary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          const SizedBox(height: 10),
          if (stackXpFooter) ...[
            VowlProgressBar(progress: xpProgress, height: 5, activeColor: accent, trackColor: tokens.divider),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () { onHaptic(); context.push(AppRouter.levelRoute); },
                    child: Text(
                      '$xpInLevel/$xpPerLevel XP',
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () { onHaptic(); context.push(AppRouter.adventureXPRoute); },
                  child: Text(
                    '${user.totalExp} XP ›',
                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: indigoAccent, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ],
            ),
          ] else
            Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  onHaptic();
                  context.push(AppRouter.levelRoute);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '$xpInLevel/$xpPerLevel XP',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: VowlProgressBar(
                  progress: xpProgress,
                  height: 5,
                  activeColor: accent,
                  trackColor: tokens.divider,
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  onHaptic();
                  context.push(AppRouter.adventureXPRoute);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${user.totalExp} XP ›',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: indigoAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!stackXpFooter)
            const SizedBox.shrink(),
        ],
      ),
    );

    if (repaintKey == null) return card;
    return RepaintBoundary(key: repaintKey, child: card);
  }
}
