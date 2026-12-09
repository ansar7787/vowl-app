import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/category_background_pieces.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/curriculum_service.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/home/presentation/widgets/category_overworld/category_overworld_map.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_entry_button.dart';

/// Category-specific hub screen displaying games, mastery progress, and level roadmaps.
class CategoryGamesPage extends StatefulWidget {
  /// Category identifier (e.g., 'speaking', 'vocabulary', 'grammar').
  final String categoryId;

  /// Creates a [CategoryGamesPage] for [categoryId].
  const CategoryGamesPage({super.key, required this.categoryId});

  @override
  State<CategoryGamesPage> createState() => _CategoryGamesPageState();
}

class _CategoryGamesPageState extends State<CategoryGamesPage> {
  late List<GameSubtype> _games;
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier(0.0);


  @override
  void initState() {
    super.initState();
    _initData();
    _scrollController.addListener(_onScroll);
  }


  void _onScroll() {
    _scrollOffset.value = _scrollController.offset;
  }


  @override
  void didUpdateWidget(CategoryGamesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryId != widget.categoryId) {
      _initData();
    }
  }

  void _initData() {
    _games = CategoryGamesLogic.getGamesForCategory(widget.categoryId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      CurriculumService.prewarmCache(_games.map((g) => g.name).toList());
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // 10/10 Optimization: Select precise state slices instead of watching entire objects
    // This prevents the page from rebuilding entirely if an unrelated state property changes.
    final isMidnight =
        (Theme.of(context).brightness == Brightness.dark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black);
    final user = context.select((AuthBloc bloc) => bloc.state.user);

    final theme = LevelThemeHelper.getCategoryTheme(
      widget.categoryId,
      isDark: isDark,
      isMidnight: isMidnight,
    );

    if (user == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: GameShimmerLoading(primaryColor: theme.primaryColor),
        ),
      );
    }

    final contentColor = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 10/10 UI Polish: Ensure the system status bar icons (battery, wifi) have correct
      // contrast over our custom MeshBackground and Glass Appbar regardless of app theme.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Stack(
          children: [
            // 1. Clean Neutral Canvas (matches Home / Games / Leaderboard / Profile)
            const MeshGradientBackground(showLetters: false),

            // 2. Thematic Category Background Pieces (icons + sparkles, no tinted wash)
            CategoryBackgroundPieces(
              category: theme.category,
              accentColor: CategoryColors.accessibleAccent(
                theme.primaryColor,
                isDark: isDark,
              ),
              isDark: isDark,
            ),

            // 2. Scrollable Content
            CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // Responsive spacer matching the slim floating AppBar
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.of(context).padding.top + 52.h,
                  ),
                ),

                // 3. All-in-1 Category Hero Card (Mastery + Embedded Duel Entry)
                SliverToBoxAdapter(
                  child: _buildMasteryDashboard(theme, user, _games, isDark),
                ),

                // 4. Category Overworld Adventure Map
                CategoryOverworldMap(
                  games: _games,
                  user: user,
                  categoryId: widget.categoryId,
                  themeColor: CategoryColors.accessibleAccent(
                    theme.primaryColor,
                    isDark: isDark,
                  ),
                  isDark: isDark,
                  isMidnight: isMidnight,
                ),
              ],
            ),

            // 5. Scroll-Reactive Floating Glass Island AppBar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildReactiveGlassAppBar(
                theme,
                user,
                _games,
                isDark,
                contentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  ({int cleared, int total, double progress}) _computeProgress(
    UserEntity user,
    List<GameSubtype> games,
  ) {
    int cleared = 0;
    int total = 0;
    for (final g in games) {
      final gameLevels = CurriculumManifest.getLevels(g.name);
      final completed = user.completedLevels[g.name]?.length ?? 0;
      cleared += completed.clamp(0, gameLevels);
      total += gameLevels;
    }
    final progress = total > 0 ? (cleared / total) : 0.0;
    return (cleared: cleared, total: total, progress: progress);
  }

  Widget _buildReactiveGlassAppBar(
    ThemeResult theme,
    UserEntity user,
    List<GameSubtype> games,
    bool isDark,
    Color contentColor,
  ) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final displayColor = CategoryColors.accessibleAccent(
      theme.primaryColor,
      isDark: isDark,
    );
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final stats = _computeProgress(user, games);

    final headerRow = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          button: true,
          label: context.tr('common.back', fallback: 'Back'),
          child: ScaleButton(
            onTap: () {
              HapticFeedback.lightImpact();
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRouter.homeRoute);
              }
            },
            child: Container(
              constraints: BoxConstraints(minWidth: 44.r, minHeight: 44.r),
              alignment: Alignment.center,
              child: ExcludeSemantics(
                child: Container(
                  padding: EdgeInsets.all(9.r),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.black.withValues(alpha: 0.04),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: (isDark ? Colors.white : Colors.black).withValues(
                        alpha: 0.10,
                      ),
                    ),
                  ),
                  child: Icon(
                    isRtl
                        ? Icons.arrow_forward_ios_rounded
                        : Icons.arrow_back_ios_new_rounded,
                    color: contentColor,
                    size: 18.r,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 8.w),

        // Centered Glass Category Capsule (always visible per standard nav bar)
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: displayColor.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: displayColor.withValues(alpha: isDark ? 0.50 : 0.40),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(theme.icon, color: displayColor, size: 15.r),
                SizedBox(width: 7.w),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.categoryId
                          .replaceAllMapped(
                            RegExp('(?<=[a-z])(?=[A-Z])'),
                            (_) => ' ',
                          )
                          .toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w900,
                        color: contentColor,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8.w),

        // Balanced Trailing Levels Pill
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 84.w, minWidth: 44.r),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: displayColor.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.tr(
                    'category_games.levels_count_short',
                    fallback: '${stats.cleared}/${stats.total}',
                    args: ['${stats.cleared}', '${stats.total}'],
                  ),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w900,
                    color: displayColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return ValueListenableBuilder<double>(
      valueListenable: _scrollOffset,
      builder: (context, offset, child) {
        // High-Performance 120 FPS Pseudo-Glass:
        // Pure hardware alpha-composited surface with zero GPU BackdropFilter pipeline stalls.
        final double scrollProgress = (offset / 100).clamp(0.0, 1.0);
        final double bgAlpha = isMidnight
            ? (scrollProgress > 0 ? 0.95 : 0.0)
            : (isDark
                  ? (scrollProgress > 0 ? 0.92 : 0.0)
                  : (scrollProgress > 0 ? 0.95 : 0.0));
        final double borderAlpha = isDark
            ? (0.12 * scrollProgress)
            : (0.15 * scrollProgress);

        return Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 6.h,
            bottom: 8.h,
            left: 16.w,
            right: 16.w,
          ),
          decoration: BoxDecoration(
            color: isMidnight
                ? AppColors.midnightSurface.withValues(alpha: bgAlpha)
                : (isDark ? AppColors.canvasDark : Colors.white).withValues(
                    alpha: bgAlpha,
                  ),
            border: Border(
              bottom: BorderSide(
                color: (isDark ? Colors.white : Colors.black).withValues(
                  alpha: borderAlpha,
                ),
                width: 1.0,
              ),
            ),
            boxShadow: [
              if (scrollProgress > 0.05)
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: (isDark ? 0.45 : 0.08) * scrollProgress,
                  ),
                  blurRadius: 12 * scrollProgress,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: child,
        );
      },
      child: headerRow,
    );
  }

  Widget _buildMasteryDashboard(
    ThemeResult theme,
    UserEntity user,
    List<GameSubtype> games,
    bool isDark,
  ) {
    final contentColor = Theme.of(context).colorScheme.onSurface;
    final displayColor = CategoryColors.accessibleAccent(
      theme.primaryColor,
      isDark: isDark,
    );

    final stats = _computeProgress(user, games);
    final clearedLevels = stats.cleared;
    final totalLevels = stats.total;
    final targetProgress = stats.progress;
    final rankText = CategoryGamesLogic.getRank(context, targetProgress);

    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final cardBorder = displayColor.withValues(alpha: isDark ? 0.50 : 0.40);
    final hasEmbeddedDuel = MasteryDuelRepository.isCategorySupported(
      widget.categoryId,
    );

    return Semantics(
          label: context.tr(
            'category_games.mastery_summary_label',
            fallback: 'Mastery Summary',
            args: [
              (targetProgress * 100).toStringAsFixed(1),
              clearedLevels.toString(),
              totalLevels.toString(),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: cardBorder, width: 1.3),
                boxShadow: [
                  BoxShadow(
                    color: displayColor.withValues(alpha: isDark ? 0.10 : 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Row 1: Big Animated % on Left | Compact Stats Strip on Right
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0.0,
                                end: targetProgress,
                              ),
                              duration: const Duration(milliseconds: 1200),
                              curve: Curves.easeOutExpo,
                              builder: (context, value, child) {
                                final percentLabel = (value * 100)
                                    .toStringAsFixed(
                                      value < 0.01 && value > 0 ? 2 : 1,
                                    );
                                return Text(
                                  '$percentLabel%',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.w900,
                                    color: displayColor,
                                  ),
                                );
                              },
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerEnd,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildInlineStat(
                                      icon: Icons.bolt_rounded,
                                      text:
                                          '${clearedLevels * 10} ${context.tr('common.xp_suffix', fallback: 'XP')}',
                                      color: displayColor,
                                      contentColor: contentColor,
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 5.w,
                                      ),
                                      child: Text(
                                        '•',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w800,
                                          color: tokens.textTertiary,
                                        ),
                                      ),
                                    ),
                                    _buildInlineStat(
                                      icon: Icons.sports_esports_rounded,
                                      text:
                                          '${games.length} ${context.tr('category_games.games', fallback: 'Games')}',
                                      color: displayColor,
                                      contentColor: contentColor,
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 5.w,
                                      ),
                                      child: Text(
                                        '•',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w800,
                                          color: tokens.textTertiary,
                                        ),
                                      ),
                                    ),
                                    _buildInlineStat(
                                      icon: Icons.stars_rounded,
                                      text: rankText,
                                      color: displayColor,
                                      contentColor: contentColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),

                        // Row 2: Slim Liquid Progress Bar
                        _buildLiquidProgressBar(
                          color: displayColor,
                          progress: targetProgress,
                        ),
                      ],
                    ),
                  ),
                  if (hasEmbeddedDuel) ...[
                    SizedBox(height: 9.h),
                    MasteryDuelEntryButton(
                      categoryId: widget.categoryId,
                      embedded: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 600.ms)
        .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildInlineStat({
    required IconData icon,
    required String text,
    required Color color,
    required Color contentColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 13.r),
        SizedBox(width: 3.w),
        Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
            color: contentColor,
          ),
        ),
      ],
    );
  }
  Widget _buildLiquidProgressBar({
    required Color color,
    required double progress,
  }) {
    return Container(
      height: 8.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: TweenAnimationBuilder<double>(
        // Avoid clamping to 0.05 at the start so empty bars look empty,
        // but ensure a tiny minimum if progress > 0
        tween: Tween<double>(
          begin: 0.0,
          end: progress <= 0.0 ? 0.0 : progress.clamp(0.02, 1.0),
        ),
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutExpo,
        builder: (context, value, child) {
          if (value == 0) return const SizedBox.shrink();
          return FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: value,
            child: child,
          );
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.6)],
            ),
            borderRadius: BorderRadius.circular(10.r),
          ),
        ),
      ),
    );
  }
}
