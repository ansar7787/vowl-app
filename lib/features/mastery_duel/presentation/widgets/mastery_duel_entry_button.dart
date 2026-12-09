import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/duel_buddy_stage.dart';

/// Conditional CTA launching the category-scoped offline Mastery Duel Hub.
///
/// Renders [SizedBox.shrink] automatically for categories not yet enabled in
/// [MasteryDuelRepository.isCategorySupported].
class MasteryDuelEntryButton extends StatelessWidget {
  final String categoryId;
  final bool compact;
  final bool embedded;

  const MasteryDuelEntryButton({
    super.key,
    required this.categoryId,
    this.compact = false,
    this.embedded = false,
  });

  void _openHub(BuildContext context) {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    final normalized = CategoryGamesLogic.normalizeCategoryKey(categoryId);
    context.push(
      '${AppRouter.masteryDuelRoute}?categoryId=${Uri.encodeComponent(normalized)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!MasteryDuelRepository.isCategorySupported(categoryId)) {
      return const SizedBox.shrink();
    }

    final user = context.select((AuthBloc bloc) => bloc.state.user);
    if (user == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final tokens = context.tokens;
    final catTheme = LevelThemeHelper.getCategoryTheme(
      categoryId,
      isDark: isDark,
    );
    final baseColor = CategoryColors.forCategory(categoryId);
    final accentColor = CategoryColors.accessibleAccent(
      baseColor,
      isDark: isDark,
    );

    final games = CategoryGamesLogic.getGamesForCategory(categoryId);
    int unlockedGames = 0;
    for (final g in games) {
      if ((user.completedLevels[g.name]?.isNotEmpty ?? false)) {
        unlockedGames++;
      }
    }

    final isGoldTone = catTheme.category == GameCategory.eliteMastery;
    final iconShadows = [
      Shadow(
        color: isGoldTone || isDark ? AppColors.goldShadow : Colors.black26,
        offset: const Offset(0, 1),
        blurRadius: 2.5,
      ),
    ];

    if (compact) {
      final compactLabel = context.tr(
        'mastery_duel.compact_duel_cta',
        fallback: '1v1 Duel',
      );
      return Semantics(
        button: true,
        label: compactLabel,
        child: ScaleButton(
          onTap: () => _openHub(context),
          child: Container(
            constraints: BoxConstraints(minHeight: 38.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.swords,
                  size: 14.r,
                  color: Colors.white,
                  shadows: iconShadows,
                ),
                SizedBox(width: 6.w),
                Text(
                  compactLabel,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    shadows: iconShadows,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final subtitle = unlockedGames > 0
        ? context.tr(
            'mastery_duel.entry_mode_unlocked_sub',
            args: ['$unlockedGames', '${games.length}'],
            fallback: '$unlockedGames/${games.length} modes ready',
          )
        : context.tr(
            'mastery_duel.entry_mode_locked_sub',
            fallback: 'Complete 1 level to unlock',
          );
    final coinWinLabel = context.tr(
      'mastery_duel.coin_win_short',
      args: ['${MasteryDuelRepository.winCoinReward}'],
      fallback: '${MasteryDuelRepository.winCoinReward} coin win',
    );

    final userBuddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final userBuddyName = VowlAssets.resolveBuddyDisplayName(
      user.vowlMascot,
      customNickname: user.getBuddyNickname(),
      context: context,
    );
    final equipped = user.effectiveEquippedAccessories;
    const opponentName = VowlAssets.opponentDefaultName;
    final opponentMood = unlockedGames > 0
        ? OpponentMood.determined
        : OpponentMood.neutral;

    final innerRows = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Row 1: Full-Width Symmetrical Buddy vs Revo Stage (no side icons/arrows offsetting either buddy)
        DuelBuddyStage(
          userBuddyKey: userBuddyKey,
          userBuddyName: userBuddyName,
          userEquipped: equipped,
          opponentName: opponentName,
          opponentMood: opponentMood,
          accentColor: accentColor,
          vsTextColor: CategoryColors.onColor(categoryId),
          avatarSize: embedded ? 30.r : 32.r,
          vsBadgeSize: embedded ? 22.r : 24.r,
          isLocked: unlockedGames == 0,
          showGradientTint: !embedded,
          showContainerBox: !embedded,
          compactInline: true,
        ),
        SizedBox(height: embedded ? 6.h : 7.h),

        // Row 2: Status + Coin Win Pill + Trailing Chevron
        Row(
          children: [
            Icon(
              unlockedGames > 0
                  ? (embedded ? LucideIcons.swords : catTheme.icon)
                  : Icons.lock_outline_rounded,
              size: 13.r,
              color: unlockedGames > 0 ? accentColor : tokens.textSecondary,
            ),
            SizedBox(width: 5.w),
            Expanded(
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: unlockedGames > 0
                      ? tokens.textPrimary
                      : tokens.textSecondary,
                ),
              ),
            ),
            SizedBox(width: 6.w),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 7.w,
                vertical: 2.5.h,
              ),
              decoration: BoxDecoration(
                color: (isDark ? AppColors.goldLight : AppColors.goldSolid)
                    .withValues(alpha: isDark ? 0.18 : 0.11),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VowlCoinIcon(size: 12.r),
                  SizedBox(width: 3.w),
                  Text(
                    coinWinLabel,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.goldLight
                          : AppColors.goldInk,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 5.w),
            Icon(
              isRtl
                  ? Icons.arrow_back_ios_new_rounded
                  : Icons.arrow_forward_ios_rounded,
              size: 12.r,
              color: accentColor,
            ),
          ],
        ),
      ],
    );

    if (embedded) {
      return Semantics(
        button: true,
        label: '$userBuddyName vs $opponentName. $subtitle. $coinWinLabel.',
        child: ScaleButton(
          onTap: () => _openHub(context),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.12 : 0.06),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.28 : 0.20),
              ),
            ),
            child: innerRows,
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        8.h,
        AppSpacing.screen,
        2.h,
      ),
      child: Semantics(
        button: true,
        label:
            '$userBuddyName vs $opponentName. $subtitle. $coinWinLabel.',
        child: ScaleButton(
          onTap: () => _openHub(context),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 9.h),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.50 : 0.40),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: isDark ? 0.10 : 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: innerRows,
          ),
        ),
      ),
    );
  }
}
