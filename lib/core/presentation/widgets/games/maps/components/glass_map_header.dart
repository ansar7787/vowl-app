import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// A premium glassmorphic header widget displaying the active game category, level tier, and current coins.
class GlassMapHeader extends StatelessWidget {
  final ThemeResult theme;
  final UserEntity? user;
  final bool isDark;
  final String gameType;

  const GlassMapHeader({
    super.key,
    required this.theme,
    required this.user,
    required this.isDark,
    required this.gameType,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final gameTheme = LevelThemeHelper.of(context, gameType);
    final coins = user?.coins ?? 0;
    final accentColor = CategoryColors.accessibleAccent(
      theme.primaryColor,
      isDark: isDark,
    );
    final coinInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final isAmberGold = theme.category == GameCategory.eliteMastery;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
      child: Container(
        padding: EdgeInsets.all(20.r),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(32.r),
          border: Border.all(
            color: accentColor.withValues(alpha: isDark ? 0.55 : 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
              blurRadius: 12.r,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Floating Game Icon (always crisp white icon matching all categories)
            ExcludeSemantics(
              child: Container(
                width: 64.r,
                height: 64.r,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.32),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(
                  gameTheme.icon,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: isAmberGold ? AppColors.goldShadow : Colors.black26,
                      offset: const Offset(0, 1),
                      blurRadius: 3,
                    ),
                  ],
                  size: 32.r,
                ),
              ).animate().scale(delay: 200.ms, curve: Curves.elasticOut),
            ),
            SizedBox(width: 20.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AutoSizeText(
                    theme.title.toUpperCase(),
                    maxLines: 1,
                    minFontSize: 8,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  AutoSizeText(
                    gameTheme.title,
                    maxLines: 2,
                    minFontSize: 14,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : AppColors.slate900,
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  // Coins Mini-Pill
                  Semantics(
                    label: context.tr(
                      'home.coins_value_label',
                      args: [coins.toString()],
                      fallback: '$coins coins',
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.paid_rounded,
                              color: coinInk,
                              size: 10.r,
                            ),
                            SizedBox(width: 4.w),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                context.tr(
                                  'games.coins_count',
                                  args: [coins.toString()],
                                  fallback: '$coins COINS',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w900,
                                  color: coinInk,
                                ),
                              ),
                            ),
                          ],
                        ),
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
