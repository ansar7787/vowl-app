import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Shared Buddy vs Opponent (Revo) preview stage used in [MasteryDuelEntryButton]
/// and [MasteryDuelHubPage] so both cards stay visually unified and DRY.
///
/// Always renders the user's selected buddy in its `'neutral'` expression so
/// hub previews remain clean regardless of wardrobe preview selections.
class DuelBuddyStage extends StatelessWidget {
  final String userBuddyKey;
  final String userBuddyName;
  final Map<AccessorySlot, String> userEquipped;
  final String opponentName;
  final OpponentMood opponentMood;
  final Color accentColor;
  final Color vsTextColor;
  final double avatarSize;
  final double vsBadgeSize;
  final bool isLocked;
  final bool showGradientTint;
  final bool showContainerBox;
  final bool compactInline;

  const DuelBuddyStage({
    super.key,
    required this.userBuddyKey,
    required this.userBuddyName,
    required this.userEquipped,
    this.opponentName = VowlAssets.opponentDefaultName,
    this.opponentMood = OpponentMood.determined,
    required this.accentColor,
    required this.vsTextColor,
    this.avatarSize = 54,
    this.vsBadgeSize = 36,
    this.isLocked = false,
    this.showGradientTint = true,
    this.showContainerBox = true,
    this.compactInline = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgTint = isLocked
        ? tokens.surfaceVariant
        : accentColor.withValues(alpha: isDark ? 0.14 : 0.07);
    final secondaryTint = isLocked
        ? tokens.surfaceVariant
        : AppColors.violet500.withValues(alpha: isDark ? 0.14 : 0.07);

    return Container(
      padding: showContainerBox
          ? EdgeInsets.symmetric(
              horizontal: compactInline ? 10.w : AppSpacing.cardCompact,
              vertical: compactInline ? 5.h : 10.h,
            )
          : EdgeInsets.symmetric(vertical: 2.h),
      decoration: showContainerBox
          ? BoxDecoration(
              color: showGradientTint ? null : bgTint,
              gradient: showGradientTint
                  ? LinearGradient(
                      colors: [bgTint, secondaryTint],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              borderRadius: BorderRadius.circular(compactInline ? 14.r : 18.r),
              border: Border.all(
                color: isLocked
                    ? tokens.borderSubtle
                    : accentColor.withValues(alpha: isDark ? 0.28 : 0.18),
              ),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: _StageBuddySlot(
              name: userBuddyName,
              nameColor: tokens.textPrimary,
              compactInline: compactInline,
              alignEnd: false,
              avatar: BuddyAvatar(
                buddyKey: userBuddyKey,
                emotion: 'neutral',
                equipped: userEquipped,
                size: avatarSize,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compactInline ? 6.w : AppSpacing.sm,
            ),
            child: Container(
              width: vsBadgeSize,
              height: vsBadgeSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isLocked ? tokens.surface : accentColor,
                shape: BoxShape.circle,
                border: isLocked ? Border.all(color: tokens.border) : null,
                boxShadow: isLocked
                    ? null
                    : [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.30),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Text(
                'VS',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: (vsBadgeSize * 0.34).sp,
                  fontWeight: FontWeight.w900,
                  color: isLocked ? tokens.textSecondary : vsTextColor,
                ),
              ),
            ),
          ),
          Expanded(
            child: _StageBuddySlot(
              name: opponentName,
              nameColor: tokens.textPrimary,
              compactInline: compactInline,
              alignEnd: true,
              avatar: OpponentBuddy(
                mood: opponentMood,
                size: avatarSize,
                enableMotion: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageBuddySlot extends StatelessWidget {
  final String name;
  final Color nameColor;
  final Widget avatar;
  final bool compactInline;
  final bool alignEnd;

  const _StageBuddySlot({
    required this.name,
    required this.nameColor,
    required this.avatar,
    required this.compactInline,
    required this.alignEnd,
  });

  @override
  Widget build(BuildContext context) {
    if (compactInline) {
      final label = Flexible(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w800,
            color: nameColor,
          ),
        ),
      );
      return Row(
        mainAxisAlignment:
            alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: alignEnd
            ? [label, SizedBox(width: 6.w), avatar]
            : [avatar, SizedBox(width: 6.w), label],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        SizedBox(height: 4.h),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w800,
            color: nameColor,
          ),
        ),
      ],
    );
  }
}
