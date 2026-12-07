import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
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

/// Conditional CTA launching the category-scoped offline Mastery Duel Hub.
///
/// Renders [SizedBox.shrink] automatically for categories not yet enabled in
/// [MasteryDuelRepository.isCategorySupported].
class MasteryDuelEntryButton extends StatelessWidget {
  final String categoryId;
  final bool compact;

  const MasteryDuelEntryButton({
    super.key,
    required this.categoryId,
    this.compact = false,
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

    final coinColor = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final isGoldTone =
        LevelThemeHelper.getCategoryTheme(categoryId, isDark: isDark).category ==
        GameCategory.eliteMastery;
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

    final kicker = context.tr(
      'mastery_duel.entry_mode_kicker',
      fallback: '1v1 Arena',
    );
    final matchTitle = context.tr(
      'mastery_duel.entry_mode_title',
      fallback: 'Mastery Duel vs AI',
    );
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

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        10.h,
        AppSpacing.screen,
        2.h,
      ),
      child: Semantics(
        button: true,
        label: '$kicker: $matchTitle. $subtitle. +5 coins',
        child: ScaleButton(
          onTap: () => _openHub(context),
          child: Container(
            padding: EdgeInsets.all(AppSpacing.card),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.50 : 0.40),
                width: 1.4,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 46.r,
                  height: 46.r,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    LucideIcons.swords,
                    color: Colors.white,
                    shadows: iconShadows,
                    size: 22.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              kicker,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                                color: accentColor,
                              ),
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.emerald500.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              context.tr(
                                'mastery_duel.free_badge',
                                fallback: 'Free',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppColors.emerald400
                                    : AppColors.emerald600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        matchTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.5.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                          color: tokens.textPrimary,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w600,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5.w),
                            child: Text(
                              '•',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w700,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                          Icon(
                            LucideIcons.coins,
                            size: 12.r,
                            color: coinColor,
                          ),
                          SizedBox(width: 3.w),
                          Text(
                            '+5',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.goldLight
                                  : AppColors.goldInk,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10.w),
                Container(
                  width: 32.r,
                  height: 32.r,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.16 : 0.10),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentColor.withValues(
                        alpha: isDark ? 0.35 : 0.25,
                      ),
                      width: 1.0,
                    ),
                  ),
                  child: Icon(
                    isRtl
                        ? Icons.arrow_back_ios_new_rounded
                        : Icons.arrow_forward_ios_rounded,
                    size: 13.r,
                    color: accentColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
