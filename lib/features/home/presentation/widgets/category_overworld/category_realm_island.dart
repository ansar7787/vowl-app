import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Floating Realm Island node representing a single game on the Category Overworld Map.
/// Clean, minimal, high-definition styling with crisp borders and zero clutter.
class CategoryRealmIsland extends StatelessWidget {
  final GameSubtype subtype;
  final bool isDark;
  final bool isMidnight;
  final bool isMastered;
  final bool isAllThreeStars;
  final int completedLevels;
  final int currentLevel;
  final int totalLevels;
  final int gameplayStars;
  final int maxStars;
  final double progress;
  final VoidCallback onTap;

  const CategoryRealmIsland({
    super.key,
    required this.subtype,
    required this.isDark,
    required this.isMidnight,
    required this.isMastered,
    required this.isAllThreeStars,
    required this.completedLevels,
    required this.currentLevel,
    required this.totalLevels,
    required this.gameplayStars,
    required this.maxStars,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = LevelThemeHelper.getTheme(subtype.name, isDark: isDark);
    final baseColor = CategoryColors.forCategory(subtype.category.name);
    final accentColor = CategoryColors.accessibleAccent(
      baseColor,
      isDark: isDark,
    );
    final goldInk = isDark ? const Color(0xFFFBBF24) : AppColors.slate900;
    final goldGraphic = isDark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);
    final contentColor = tokens.textPrimary;

    final Color cardBg = tokens.surface;
    final Color borderColor = isMastered
        ? goldGraphic.withValues(alpha: isDark ? 0.65 : 0.70)
        : accentColor.withValues(alpha: isDark ? 0.45 : 0.38);

    final double borderWidth = isMastered ? 1.5 : 1.3;

    final String statusLabel = isMastered
        ? (isAllThreeStars
            ? context.tr('category_games.perfect', fallback: '100% Perfect')
            : context.tr('category_games.mastered', fallback: 'Mastered'))
        : 'Level $currentLevel of $totalLevels, $gameplayStars stars';

    return Semantics(
      button: true,
      label: '${GameHelper.toDisplayTitleCase(theme.title)}, $statusLabel',
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // ── Main Island Card (Crisp, clean border, zero splash) ───────────
          ScaleButton(
            onTap: () {
              try {
                HapticFeedback.lightImpact();
              } catch (_) {}
              onTap();
            },
            child: Container(
              width: 210.w,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: borderColor, width: borderWidth),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 10.r,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Game Realm Icon Pedestal
                  _buildIconPedestal(baseColor, accentColor, isMastered),

                  SizedBox(width: 10.w),

                  // Game Realm Info & Progress
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title
                        AutoSizeText(
                          GameHelper.toDisplayTitleCase(theme.title),
                          maxLines: 1,
                          minFontSize: 10,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w900,
                            color: contentColor,
                            letterSpacing: 0.1,
                          ),
                        ),
                        SizedBox(height: 5.h),

                        // Progress Bar
                        _buildProgressBar(
                          isAllThreeStars ? goldGraphic : accentColor,
                        ),
                        SizedBox(height: 5.h),

                        // Stars & Level Subtitle (Guarded with FittedBox to prevent any RenderFlex overflow)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  '★ $gameplayStars / $maxStars',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w800,
                                    color: isMastered ? goldInk : accentColor,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            SizedBox(width: 4.w),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerEnd,
                                child: _buildStatusPill(
                                  accentColor,
                                  baseColor,
                                  goldInk,
                                  context,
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
            ),
          ),

          // ── Mastered Crown Badge ──────────────────────────────────────────
          if (isMastered)
            PositionedDirectional(
              end: -6.w,
              top: -10.h,
              child: ExcludeSemantics(
                child: Container(
                  padding: EdgeInsets.all(5.r),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: goldGraphic.withValues(alpha: 0.4),
                        blurRadius: 6.r,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    isAllThreeStars
                        ? Icons.stars_rounded
                        : Icons.emoji_events_rounded,
                    color: Colors.white,
                    shadows: const [
                      Shadow(
                        color: AppColors.goldShadow,
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                    ],
                    size: 14.r,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIconPedestal(
    Color baseColor,
    Color accentColor,
    bool isMastered,
  ) {
    final isGoldTone =
        isMastered || subtype.category == QuestType.eliteMastery;
    final pedestalGradient = isMastered
        ? const [Color(0xFFFBBF24), Color(0xFFF59E0B)]
        : [
            accentColor,
            Color.lerp(accentColor, baseColor, isDark ? 0.25 : 0.15)!,
          ];
    return Container(
      width: 42.r,
      height: 42.r,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pedestalGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(13.r),
        boxShadow: [
          BoxShadow(
            color: (isMastered ? const Color(0xFFF59E0B) : accentColor)
                .withValues(alpha: 0.35),
            blurRadius: 8.r,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          GameHelper.getIconForSubtype(subtype),
          color: Colors.white,
          shadows: [
            Shadow(
              color: isGoldTone ? AppColors.goldShadow : Colors.black26,
              offset: const Offset(0, 1),
              blurRadius: 2.5,
            ),
          ],
          size: 20.r,
        ),
      ),
    );
  }

  Widget _buildProgressBar(Color color) {
    return Container(
      height: 5.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.slate200,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: progress <= 0 ? 0.0 : progress.clamp(0.04, 1.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.8)],
            ),
            borderRadius: BorderRadius.circular(10.r),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(
    Color accentColor,
    Color baseColor,
    Color goldInk,
    BuildContext context,
  ) {
    if (isMastered) {
      return Text(
        isAllThreeStars
            ? context.tr('category_games.perfect', fallback: '100% Perfect')
            : context.tr('category_games.mastered', fallback: 'Mastered'),
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w900,
          color: goldInk,
          letterSpacing: 0.2,
        ),
      );
    }

    // Never show locked! If not played yet, show a welcoming 'New' badge
    if (completedLevels == 0) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: isDark ? 0.20 : 0.12),
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: Text(
          context.tr('quest_archive.new_badge', fallback: 'New'),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w900,
            color: accentColor,
            letterSpacing: 0.8,
          ),
        ),
      );
    }

    return Text(
      'Lv.$currentLevel',
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 10.5.sp,
        fontWeight: FontWeight.w900,
        color: accentColor,
      ),
    );
  }
}
