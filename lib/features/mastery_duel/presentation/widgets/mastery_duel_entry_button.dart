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
    final tokens = context.tokens;
    final baseColor = CategoryColors.forCategory(categoryId);
    final theme = LevelThemeHelper.getCategoryTheme(
      categoryId,
      isDark: isDark,
      isMidnight: context.isMidnight,
    );

    final games = CategoryGamesLogic.getGamesForCategory(categoryId);
    int unlockedGames = 0;
    for (final g in games) {
      if ((user.completedLevels[g.name]?.isNotEmpty ?? false)) {
        unlockedGames++;
      }
    }

    final coinColor = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final onPrimary = CategoryColors.onColor(categoryId);

    final rawName = user.displayName?.trim();
    final playerName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : context.tr('mastery_duel.entry_fallback_you', fallback: 'You');

    if (compact) {
      return Semantics(
        button: true,
        label: '1v1 vs Computer',
        child: ScaleButton(
          onTap: () => _openHub(context),
          child: Container(
            constraints: BoxConstraints(minHeight: 38.h),
            padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: BorderRadius.circular(14.r),
              boxShadow: [
                BoxShadow(
                  color: baseColor.withValues(alpha: isDark ? 0.25 : 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.swords, size: 14.r, color: onPrimary),
                SizedBox(width: 5.w),
                Text(
                  context.tr(
                    'mastery_duel.compact_cta',
                    fallback: '1v1 vs Computer',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w800,
                    color: onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final kicker = context.tr(
      'mastery_duel.entry_kicker',
      fallback: '1V1 MASTERY MATCH',
    );
    final matchTitle = context.tr(
      'mastery_duel.entry_player_vs_computer',
      args: [playerName],
      fallback: '$playerName vs Computer',
    );
    final subtitle = unlockedGames > 0
        ? context.tr(
            'mastery_duel.entry_unlocked_sub',
            args: ['$unlockedGames', '${games.length}'],
            fallback: '$unlockedGames/${games.length} ready • Completed levels • +5 coins',
          )
        : context.tr(
            'mastery_duel.entry_locked_sub',
            fallback: 'Complete 1 level to duel • Free • +5 coins',
          );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        10.h,
        AppSpacing.screen,
        4.h,
      ),
      child: Semantics(
        button: true,
        label: '$kicker: $matchTitle. $subtitle',
        child: ScaleButton(
          onTap: () => _openHub(context),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: theme.primaryColor.withValues(alpha: isDark ? 0.35 : 0.26),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46.r,
                  height: 46.r,
                  decoration: BoxDecoration(
                    color: theme.primaryColor,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    LucideIcons.swords,
                    color: onPrimary,
                    size: 22.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                                color: theme.primaryColor,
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
                              context.tr('mastery_duel.free_badge', fallback: 'FREE'),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? AppColors.emerald400
                                    : AppColors.emerald600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        matchTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w900,
                          color: tokens.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2.h),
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
                                fontWeight: FontWeight.w500,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(width: 4.w),
                          Icon(
                            LucideIcons.coins,
                            size: 12.r,
                            color: coinColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16.r,
                  color: theme.primaryColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
