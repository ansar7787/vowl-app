import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:haptic_feedback/haptic_feedback.dart';

import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/features/arena/presentation/utils/arena_room_actions.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/home/presentation/widgets/category_overworld/category_overworld_map.dart';
import 'package:vowl/features/games/presentation/widgets/overworld_realms_sliver.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_entry_button.dart';

// ---------------------------------------------------------------------------
// Main GamesScreen (Quest Hub & Arena)
// ---------------------------------------------------------------------------

/// 10/10 Games Hub screen featuring 1-tap quick resume, 1v1 PvP staking arena,
/// motivational curriculum mastery tiers, instant keyword search, and responsive 2-column quest cards.
class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  QuestType? _selectedCategory; // null = 'All'
  String _searchQuery = '';
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _triggerHaptic() {
    try {
      Haptics.vibrate(HapticsType.light);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isMidnight =
        (Theme.of(context).brightness == Brightness.dark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state.status == AuthStatus.authenticated
              ? state.user
              : null;

          if (user == null) return const _QuestHubShimmer();

          return Stack(
            children: [
              const MeshGradientBackground(showLetters: false),
              RefreshIndicator(
                onRefresh: () async {
                  context.read<AuthBloc>().add(const AuthRefreshUser());
                },
                color: AppColors.blue500,
                backgroundColor: context.tokens.surface,
                child: CustomScrollView(
                  controller: di.sl<ScrollController>(instanceName: 'games'),
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    _GamesAppBar(isDark: isDark, user: user),
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. 1v1 PvP Staking Arena (Flagship First-Slot Card)
                          _PvPArenaCard(user: user, isDark: isDark),

                          // 2. Quick Resume Hero Card (1-Tap Direct Play)
                          _QuickResumeHeroCard(user: user, isDark: isDark),

                          // 3. Curriculum Mastery Tier Card (Replaces 0.1% bar)
                          _CurriculumMasteryCard(user: user, isDark: isDark),

                          // 4. Category Filter Dock & Search
                          _CategoryFilterDock(
                            selectedCategory: _selectedCategory,
                            searchController: _searchController,
                            searchQuery: _searchQuery,
                            isDark: isDark,
                            onCategorySelected: (cat) {
                              _triggerHaptic();
                              setState(() => _selectedCategory = cat);
                            },
                            onSearchChanged: (q) {
                              setState(
                                () => _searchQuery = q.trim().toLowerCase(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      _QuestSearchSliver(
                        user: user,
                        isDark: isDark,
                        selectedCategory: _selectedCategory,
                        searchQuery: _searchQuery,
                      )
                    else if (_selectedCategory != null) ...[
                      SliverToBoxAdapter(
                        child: _ActiveRealmHeaderBanner(
                          category: _selectedCategory!,
                          user: user,
                          isDark: isDark,
                          isMidnight: isMidnight,
                        ),
                      ),
                      CategoryOverworldMap(
                        games: CategoryGamesLogic.getGamesForCategory(
                          _selectedCategory!.name,
                        ),
                        user: user,
                        categoryId: _selectedCategory!.name,
                        themeColor: GameHelper.getCategoryColor(
                          _selectedCategory!.name,
                        ),
                        isDark: isDark,
                        isMidnight: isMidnight,
                        bottomPadding:
                            120.h + MediaQuery.paddingOf(context).bottom,
                      ),
                    ] else
                      OverworldRealmsSliver(
                        user: user,
                        isDark: isDark,
                        isMidnight: isMidnight,
                        onRealmSelected: (cat) {
                          _triggerHaptic();
                          setState(() => _selectedCategory = cat);
                          if (di.sl.isRegistered<ScrollController>(
                            instanceName: 'games',
                          )) {
                            final ctrl = di.sl<ScrollController>(
                              instanceName: 'games',
                            );
                            if (ctrl.hasClients && ctrl.offset > 400.h) {
                              ctrl.animateTo(
                                340.h,
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          }
                        },
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Sticky Glass App Bar with Live Coin & Streak Stats
// ---------------------------------------------------------------------------

class _GamesAppBar extends StatelessWidget {
  final bool isDark;
  final UserEntity user;

  const _GamesAppBar({
    required this.isDark,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isMidnight = context.isMidnight;
    final pillBg = isMidnight
        ? tokens.surface
        : tokens.surface.withValues(alpha: 0.94);
    final pillBorder = tokens.border;
    final hubIconColor = isDark ? AppColors.blue300 : const Color(0xFF1D4ED8);
    final coinIconColor =
        isDark ? AppColors.goldLight : AppColors.goldSolid;
    final streakIconColor = isDark
        ? const Color(0xFFF87171)
        : const Color(0xFFDC2626);

    return SliverAppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      pinned: true,
      centerTitle: true,
      expandedHeight: 110.h,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        centerTitle: true,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title Pill
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 7.h,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: pillBorder, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.3 : 0.06,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all(5.r),
                        decoration: BoxDecoration(
                          color: hubIconColor.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.sports_esports_rounded,
                          color: hubIconColor,
                          size: 14.r,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        context.tr(
                          'games.quest_hub',
                          fallback: 'Quest Hub',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w900,
                          color: tokens.textPrimary,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 8.w),

                // Live Coins Pill (Tap opens Treasury / Quest Coins screen)
                Semantics(
                  button: true,
                  label: context.tr(
                    'home.coins_value_label',
                    args: ['${user.coins}'],
                    fallback: '${user.coins} coins',
                  ),
                  child: ScaleButton(
                    onTap: () {
                      try {
                        Haptics.vibrate(HapticsType.light);
                      } catch (_) {}
                      context.push(AppRouter.questCoinsRoute);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: pillBorder, width: 1.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.coins,
                            color: coinIconColor,
                            size: 14.r,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            '${user.coins}',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w900,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(width: 6.w),

                // Live Streak Pill (Tap opens Streak Calendar)
                Semantics(
                  button: true,
                  label: context.tr(
                    'adventure.motivation_streak',
                    args: ['${user.currentStreak}'],
                    fallback: '${user.currentStreak}-day streak',
                  ),
                  child: ScaleButton(
                    onTap: () {
                      try {
                        Haptics.vibrate(HapticsType.light);
                      } catch (_) {}
                      context.push(AppRouter.streakRoute);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: pillBorder, width: 1.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            color: streakIconColor,
                            size: 15.r,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            '${user.currentStreak}',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w900,
                              color: tokens.textPrimary,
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
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Quick Resume Hero Card (Kills 5-Tap Friction with 1-Tap Play)
// ---------------------------------------------------------------------------

int _countValidCleared(List<int> completed, int maxLevels) {
  if (maxLevels <= 0 || completed.isEmpty) return 0;
  return completed.where((l) => l >= 1 && l <= maxLevels).toSet().length;
}

int _resolveNextQuestLevel(List<int> completed, int maxLevels) {
  if (maxLevels <= 0 || completed.isEmpty) return 1;
  final valid = completed.where((l) => l >= 1 && l <= maxLevels).toSet();
  if (valid.isEmpty) return 1;
  final highest = valid.reduce(math.max);
  if (highest < maxLevels) return highest + 1;
  for (int level = 1; level <= maxLevels; level++) {
    if (!valid.contains(level)) return level;
  }
  return maxLevels;
}

class _QuickResumeInfo {
  final GameSubtype subtype;
  final String category;
  final int activeLevel;
  final int maxLevels;
  final double progress;

  const _QuickResumeInfo({
    required this.subtype,
    required this.category,
    required this.activeLevel,
    required this.maxLevels,
    required this.progress,
  });

  static _QuickResumeInfo resolve(UserEntity user) {
    GameSubtype? bestSubtype;
    int highestCleared = -1;

    // 1. Honor the most recent unmastered quest from user.recentActivities
    for (final activity in user.recentActivities) {
      if (activity['type'] != 'quest') continue;
      final gameTypeRaw = (activity['gameType'] as String?)?.trim();
      if (gameTypeRaw == null || gameTypeRaw.isEmpty) continue;
      final normalized = gameTypeRaw.toLowerCase();

      GameSubtype? candidate;
      for (final s in GameSubtype.values) {
        if (!s.isLegacy && s.name.toLowerCase() == normalized) {
          candidate = s;
          break;
        }
      }
      if (candidate == null) continue;

      final maxL = CurriculumManifest.getLevels(candidate.name);
      final completed = user.completedLevels[candidate.name] ?? const <int>[];
      final validCleared = _countValidCleared(completed, maxL);
      if (maxL > 0 && validCleared < maxL) {
        bestSubtype = candidate;
        break;
      }
    }

    // 2. Otherwise prioritize an in-progress game (started but not mastered)
    if (bestSubtype == null) {
      for (final type in QuestType.values) {
        for (final s in type.subtypes) {
          if (s.isLegacy) continue;
          final maxL = CurriculumManifest.getLevels(s.name);
          final completed = user.completedLevels[s.name] ?? const <int>[];
          final cleared = _countValidCleared(completed, maxL);
          if (maxL > 0 &&
              cleared > 0 &&
              cleared < maxL &&
              cleared > highestCleared) {
            highestCleared = cleared;
            bestSubtype = s;
          }
        }
      }
    }

    // 3. Fallback: Any started game (only when user has completed levels)
    if (bestSubtype == null) {
      for (final type in QuestType.values) {
        for (final s in type.subtypes) {
          if (s.isLegacy) continue;
          final maxL = CurriculumManifest.getLevels(s.name);
          final completed = user.completedLevels[s.name] ?? const <int>[];
          final cleared = _countValidCleared(completed, maxL);
          if (cleared > 0 && cleared > highestCleared) {
            highestCleared = cleared;
            bestSubtype = s;
          }
        }
      }
    }

    // 4. Default for brand new learners
    bestSubtype ??= GameSubtype.sentenceBuilder;

    final rawMax = CurriculumManifest.getLevels(bestSubtype.name);
    final effectiveMax = rawMax > 0 ? rawMax : 20;
    final completed = user.completedLevels[bestSubtype.name] ?? const <int>[];
    final validCleared = _countValidCleared(completed, effectiveMax);
    final activeLevel = _resolveNextQuestLevel(
      completed,
      effectiveMax,
    ).clamp(1, effectiveMax);
    final progress = (validCleared / effectiveMax).clamp(0.0, 1.0);
    final category = GameHelper.getCategoryForSubtype(bestSubtype);

    return _QuickResumeInfo(
      subtype: bestSubtype,
      category: category,
      activeLevel: activeLevel,
      maxLevels: effectiveMax,
      progress: progress,
    );
  }
}

class _QuickResumeHeroCard extends StatelessWidget {
  final UserEntity user;
  final bool isDark;

  const _QuickResumeHeroCard({required this.user, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final info = _QuickResumeInfo.resolve(user);
    final metadata = GameHelper.getGameMetadata(info.subtype, isDark: isDark);
    final baseColor = CategoryColors.forCategory(info.category);
    final accentColor = CategoryColors.accessibleAccent(
      baseColor,
      isDark: isDark,
    );
    final ctaTextColor = CategoryColors.onColor(info.category);
    final isTollGate = TollGateHelper.isTollGate(
      user: user,
      gameType: info.subtype.name,
      level: info.activeLevel,
    );

    final ctaLabel = isTollGate
        ? context.tr('toll_gate.unlock_short', fallback: 'UNLOCK')
        : (info.progress > 0
              ? context.tr('game.continue_button', fallback: 'PLAY')
              : context.tr('games.start_play', fallback: 'PLAY'));

    final cardBg = tokens.surface;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        8.h,
        AppSpacing.screen,
        8.h,
      ),
      child: Semantics(
        button: true,
        label:
            '${metadata.title}, ${context.tr('games.level_label_short', args: [info.activeLevel.toString()], fallback: 'Level ${info.activeLevel}')} / ${info.maxLevels}',
        child: ScaleButton(
          onTap: () {
            try {
              Haptics.vibrate(HapticsType.light);
            } catch (_) {}
            context.push(
              '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(info.category)}&gameType=${Uri.encodeQueryComponent(info.subtype.name)}',
            );
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    baseColor.withValues(alpha: isDark ? 0.16 : 0.06),
                    cardBg,
                  ),
                  cardBg,
                ],
              ),
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.34 : 0.24),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: baseColor.withValues(alpha: isDark ? 0.14 : 0.07),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22.r),
              child: Stack(
                children: [
                  // Subtle ambient glow behind the top-end circle
                  PositionedDirectional(
                    end: -15.w,
                    top: -15.h,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 110.r,
                        height: 110.r,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: baseColor.withValues(
                            alpha: isDark ? 0.14 : 0.08,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(AppSpacing.cardSpacious),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Row: Info on Start, Resumed Game Icon in Top-End Circle
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // QUICK RESUME Tag
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.w,
                                      vertical: 3.5.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: baseColor.withValues(
                                        alpha: isDark ? 0.22 : 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          LucideIcons.playCircle,
                                          size: 12.r,
                                          color: accentColor,
                                        ),
                                        SizedBox(width: 4.w),
                                        Flexible(
                                          child: Text(
                                            context.tr(
                                              'games.quick_resume',
                                              fallback: 'QUICK RESUME',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 10.5.sp,
                                              fontWeight: FontWeight.w900,
                                              color: accentColor,
                                              letterSpacing: 0.9,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 8.h),
                                  // Game Title
                                  Text(
                                    metadata.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.w900,
                                      color: tokens.textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  // Category Name
                                  Text(
                                    metadata.categoryName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                      color: accentColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 12.w),
                            // Top-end circular design displaying the resumed game icon
                            Container(
                              width: 48.r,
                              height: 48.r,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: baseColor.withValues(
                                  alpha: isDark ? 0.22 : 0.12,
                                ),
                                border: Border.all(
                                  color: accentColor.withValues(
                                    alpha: isDark ? 0.40 : 0.25,
                                  ),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: baseColor.withValues(
                                      alpha: isDark ? 0.20 : 0.10,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Icon(
                                  metadata.icon,
                                  color: accentColor,
                                  size: 24.r,
                                ),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 16.h),

                        // Bottom Row: Level text on top, Progress bar underneath & 1-Tap Play CTA
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Progress count placed on top of the progress bar
                                  Text(
                                    '${context.tr('games.level_label_short', args: [info.activeLevel.toString()], fallback: 'Level ${info.activeLevel}')} / ${info.maxLevels}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                  SizedBox(height: 6.h),
                                  // Progress bar underneath the text
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4.r),
                                    child: LinearProgressIndicator(
                                      value: info.progress <= 0
                                          ? 0.0
                                          : info.progress.clamp(0.04, 1.0),
                                      minHeight: 6.h,
                                      backgroundColor: isDark
                                          ? Colors.white.withValues(alpha: 0.12)
                                          : AppColors.slate200,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 16.w),
                            // 1-Tap Play / Toll Gate Unlock Button
                            Semantics(
                              button: true,
                              label: '$ctaLabel ${metadata.title}',
                              child: ScaleButton(
                                onTap: () {
                                  try {
                                    Haptics.vibrate(HapticsType.medium);
                                  } catch (_) {}
                                  if (TollGateHelper.handleTollGateIfNeeded(
                                    context: context,
                                    user: user,
                                    gameType: info.subtype.name,
                                    level: info.activeLevel,
                                  )) {
                                    return;
                                  }
                                  context.push(
                                    '/game?category=${Uri.encodeQueryComponent(info.category)}&gameType=${Uri.encodeQueryComponent(info.subtype.name)}&level=${info.activeLevel}',
                                  );
                                },
                                child: Container(
                                  constraints: BoxConstraints(minHeight: 40.h),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16.w,
                                    vertical: 9.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isTollGate
                                          ? const [
                                              Color(0xFFFBBF24),
                                              Color(0xFFF59E0B),
                                            ]
                                          : info.category == 'eliteMastery'
                                          ? const [
                                              Color(0xFFFBBF24),
                                              Color(0xFFF59E0B),
                                            ]
                                          : [
                                              baseColor,
                                              CategoryColors.darkVariant(
                                                info.category,
                                              ),
                                            ],
                                    ),
                                    borderRadius: BorderRadius.circular(14.r),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            (isTollGate
                                                    ? AppColors.amber500
                                                    : baseColor)
                                                .withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isTollGate)
                                        Icon(
                                          Icons.lock_rounded,
                                          color: AppColors.slate900,
                                          size: 16.r,
                                        )
                                      else
                                        Transform.flip(
                                          flipX: isRtl,
                                          child: Icon(
                                            Icons.play_arrow_rounded,
                                            color:
                                                info.category == 'eliteMastery'
                                                ? AppColors.slate900
                                                : ctaTextColor,
                                            size: 16.r,
                                          ),
                                        ),
                                      SizedBox(width: 4.w),
                                      Text(
                                        ctaLabel,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w900,
                                          color:
                                              (isTollGate ||
                                                  info.category ==
                                                      'eliteMastery')
                                              ? AppColors.slate900
                                              : ctaTextColor,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      if (isTollGate) ...[
                                        SizedBox(width: 4.w),
                                        Icon(
                                          Icons.vpn_key_rounded,
                                          color: AppColors.slate900,
                                          size: 14.r,
                                        ),
                                      ],
                                    ],
                                  ),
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
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. 1v1 PvP Staking Arena (Full-Width Flagship Card, Reduced Height)
// ---------------------------------------------------------------------------

class _PvPArenaCard extends StatefulWidget {
  final UserEntity user;
  final bool isDark;

  const _PvPArenaCard({required this.user, required this.isDark});

  @override
  State<_PvPArenaCard> createState() => _PvPArenaCardState();
}

class _PvPArenaCardState extends State<_PvPArenaCard> {
  bool _isLoading = false;

  DateTime? _lastMatchTapTime;

  Future<void> _startQuickMatch() async {
    final now = DateTime.now();
    if (_lastMatchTapTime != null &&
        now.difference(_lastMatchTapTime!) <
            const Duration(milliseconds: 750)) {
      return;
    }
    _lastMatchTapTime = now;

    if (_isLoading) return;
    await ArenaRoomActions.startQuickMatch(context, widget.user);
  }

  Future<void> _showJoinRoomDialog() =>
      ArenaRoomActions.showJoinRoomDialog(context, widget.user);

  Future<void> _createDuelInvite() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await ArenaRoomActions.createDuelInvite(context, widget.user);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final cardBorder = widget.isDark
        ? AppColors.indigo400.withValues(alpha: 0.25)
        : AppColors.indigo500.withValues(alpha: 0.18);
    final secondaryBg = widget.isDark
        ? AppColors.indigo950.withValues(alpha: 0.40)
        : AppColors.indigo50.withValues(alpha: 0.80);
    final secondaryBorder = widget.isDark
        ? AppColors.indigo400.withValues(alpha: 0.28)
        : AppColors.indigo500.withValues(alpha: 0.22);
    final secondaryTextColor = widget.isDark
        ? Colors.white
        : const Color(0xFF4338CA);
    final secondaryIconColor = widget.isDark
        ? const Color(0xFFA5B4FC)
        : AppColors.indigo600;
    final winColor = widget.isDark
        ? AppColors.goldLight
        : AppColors.goldInk;
    final xpColor = widget.isDark
        ? const Color(0xFFA5B4FC)
        : AppColors.indigo600;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        4.h,
        AppSpacing.screen,
        8.h,
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                AppColors.indigo500.withValues(
                  alpha: widget.isDark ? 0.16 : 0.065,
                ),
                cardBg,
              ),
              cardBg,
            ],
          ),
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: cardBorder, width: 1.0),
          boxShadow: widget.isDark
              ? null
              : [
                  BoxShadow(
                    color: AppColors.indigo500.withValues(alpha: 0.07),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22.r),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -10.w,
                top: -10.h,
                child: ExcludeSemantics(
                  child: Container(
                    width: 80.r,
                    height: 80.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.indigo500.withValues(
                        alpha: widget.isDark ? 0.10 : 0.05,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(14.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Swords Icon + Title & Badges + Subtitle
                    Row(
                      children: [
                        Container(
                          width: 44.r,
                          height: 44.r,
                          decoration: BoxDecoration(
                            color: AppColors.indigo500.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.indigo500.withValues(
                                alpha: 0.25,
                              ),
                              width: 1.0,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              LucideIcons.swords,
                              color: secondaryIconColor,
                              size: 22.r,
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 6.w,
                                      runSpacing: 4.h,
                                      children: [
                                        Text(
                                          context.tr(
                                            'games.pvp_title',
                                            fallback: '1v1 Duel',
                                          ),
                                          maxLines: 2,
                                          softWrap: true,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.w900,
                                            color: tokens.textPrimary,
                                          ),
                                        ),
                                        ArenaRankBadge.fromWins(
                                          duelWins: widget.user.duelWins,
                                          isDark: widget.isDark,
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Flexible(
                                    flex: 0,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 7.w,
                                        vertical: 2.5.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.isDark
                                            ? AppColors.goldSolid.withValues(
                                                alpha: 0.16,
                                              )
                                            : const Color(0xFFFEF9C3),
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                        border: Border.all(
                                          color: widget.isDark
                                              ? winColor.withValues(alpha: 0.35)
                                              : AppColors.goldSolid.withValues(
                                                  alpha: 0.55,
                                                ),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'WIN 50',
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 10.5.sp,
                                              fontWeight: FontWeight.w900,
                                              color: winColor,
                                            ),
                                          ),
                                          SizedBox(width: 3.w),
                                          Icon(
                                            LucideIcons.coins,
                                            size: 11.sp,
                                            color: widget.isDark
                                                ? AppColors.goldLight
                                                : AppColors.goldSolid,
                                          ),
                                          Text(
                                            ' +5 XP',
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 10.5.sp,
                                              fontWeight: FontWeight.w800,
                                              color: xpColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 3.h),
                              Text(
                                context.tr(
                                  'games.pvp_subtitle',
                                  fallback:
                                      '30 coins entry · 7-round live pentathlon duel',
                                ),
                                maxLines: 2,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w500,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 12.h),

                    // Bottom Row: 3 Action Buttons Placed Underneath
                    Row(
                      children: [
                        // 1. Primary Quick Match Battle CTA
                        Expanded(
                          flex: 5,
                          child: Semantics(
                            button: true,
                            label: 'Battle 30 coins 1v1 Duel',
                            child: ScaleButton(
                              onTap: _isLoading ? null : _startQuickMatch,
                              child: Container(
                                constraints: BoxConstraints(minHeight: 40.h),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.indigo600,
                                      Color(0xFF4338CA),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.indigo600.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: _isLoading
                                    ? const VowlMicroLoader(
                                        color: Colors.white,
                                        size: 14,
                                      )
                                    : FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6.w,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                LucideIcons.swords,
                                                size: 14.r,
                                                color: Colors.white,
                                              ),
                                              SizedBox(width: 5.w),
                                              Text(
                                                'Battle 30',
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 11.5.sp,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                  letterSpacing: 0.2,
                                                ),
                                              ),
                                              SizedBox(width: 4.w),
                                              Icon(
                                                LucideIcons.coins,
                                                size: 12.r,
                                                color: AppColors.gold,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // 2. Join Code Button
                        Expanded(
                          flex: 4,
                          child: Semantics(
                            button: true,
                            label: 'Join 1v1 Duel by Code',
                            child: ScaleButton(
                              onTap: _showJoinRoomDialog,
                              child: Container(
                                constraints: BoxConstraints(minHeight: 40.h),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: secondaryBg,
                                  borderRadius: BorderRadius.circular(10.r),
                                  border: Border.all(color: secondaryBorder),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6.w,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          LucideIcons.keyRound,
                                          size: 13.r,
                                          color: secondaryIconColor,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          'Join Code',
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w700,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // 3. Invite Friend Button
                        Expanded(
                          flex: 3,
                          child: Semantics(
                            button: true,
                            label: 'Invite friend to 1v1 Duel',
                            child: ScaleButton(
                              onTap: _isLoading ? null : _createDuelInvite,
                              child: Container(
                                constraints: BoxConstraints(minHeight: 40.h),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: secondaryBg,
                                  borderRadius: BorderRadius.circular(10.r),
                                  border: Border.all(color: secondaryBorder),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6.w,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          LucideIcons.userPlus,
                                          size: 13.r,
                                          color: secondaryIconColor,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          'Invite',
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w700,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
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
    );
  }
}


// ---------------------------------------------------------------------------
// 5. Curriculum Mastery Card (Replaces the Demoralizing 0.1% Bar)
// ---------------------------------------------------------------------------

class _CurriculumMasteryCard extends StatelessWidget {
  final UserEntity user;
  final bool isDark;

  const _CurriculumMasteryCard({required this.user, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Calculate valid non-legacy syllabus levels cleared cleanly (deduplicated)
    int totalCleared = 0;
    for (final type in QuestType.values) {
      for (final s in type.subtypes) {
        if (s.isLegacy) continue;
        final maxL = CurriculumManifest.getLevels(s.name);
        final completed = user.completedLevels[s.name] ?? const <int>[];
        totalCleared += _countValidCleared(completed, maxL);
      }
    }

    // Determine current authentic Vowl mastery tier with WCAG-AA contrast colors
    final String tierName;
    final String badgeEmoji;
    final Color tierColor;
    final int tierMin;
    final int tierMax;
    final String nextTierName;
    final String nextTierEmoji;

    if (totalCleared < 25) {
      tierName = context.tr('adventure.tier_beginner', fallback: 'Beginner');
      badgeEmoji = '🥉';
      tierColor = isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C);
      tierMin = 0;
      tierMax = 25;
      nextTierName = context.tr('adventure.tier_novice', fallback: 'Novice');
      nextTierEmoji = '🥈';
    } else if (totalCleared < 75) {
      tierName = context.tr('adventure.tier_novice', fallback: 'Novice');
      badgeEmoji = '🥈';
      tierColor = isDark ? AppColors.slate200 : AppColors.slate600;
      tierMin = 25;
      tierMax = 75;
      nextTierName = context.tr('adventure.tier_adept', fallback: 'Adept');
      nextTierEmoji = '🥇';
    } else if (totalCleared < 150) {
      tierName = context.tr('adventure.tier_adept', fallback: 'Adept');
      badgeEmoji = '🥇';
      tierColor = isDark ? AppColors.goldLight : AppColors.goldSolid;
      tierMin = 75;
      tierMax = 150;
      nextTierName = context.tr('adventure.tier_expert', fallback: 'Expert');
      nextTierEmoji = '💎';
    } else if (totalCleared < 300) {
      tierName = context.tr('adventure.tier_expert', fallback: 'Expert');
      badgeEmoji = '💎';
      tierColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);
      tierMin = 150;
      tierMax = 300;
      nextTierName = context.tr('adventure.tier_master', fallback: 'Master');
      nextTierEmoji = '👑';
    } else {
      tierName = context.tr('adventure.tier_master', fallback: 'Master');
      badgeEmoji = '👑';
      tierColor = isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);
      tierMin = 300;
      tierMax = 500;
      nextTierName = '500';
      nextTierEmoji = '👑';
    }

    final bool isGoldTier = totalCleared >= 75 && totalCleared < 150;
    final tierTextColor = (!isDark && isGoldTier)
        ? AppColors.goldInk
        : tierColor;
    final tierChevronColor = (!isDark && isGoldTier)
        ? AppColors.goldSolid
        : tierColor;

    final levelsInTier = (totalCleared - tierMin).clamp(0, tierMax - tierMin);
    final tierSpan = tierMax - tierMin;
    final progress = tierSpan <= 0
        ? 1.0
        : (levelsInTier <= 0 ? 0.0 : (levelsInTier / tierSpan).clamp(0.04, 1.0));
    final toNext = tierMax - totalCleared;

    final cardBg = tokens.surface;
    final borderColor = tokens.border;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        4.h,
        AppSpacing.screen,
        8.h,
      ),
      child: Semantics(
        button: true,
        label: '$tierName Tier, $totalCleared levels',
        child: ScaleButton(
          onTap: () {
            try {
              Haptics.vibrate(HapticsType.light);
            } catch (_) {}
            context.push(AppRouter.trophyRoomRoute);
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Row(
              children: [
                Container(
                  width: 38.r,
                  height: 38.r,
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: isDark ? 0.20 : 0.12),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  alignment: Alignment.center,
                  child: Text(badgeEmoji, style: TextStyle(fontSize: 18.sp)),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      '$tierName Tier',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w900,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  '($totalCleared lvls)',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Text(
                                      toNext > 0
                                          ? '$toNext to $nextTierName $nextTierEmoji'
                                          : 'Mastered! 👑',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 10.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: tierTextColor,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 2.w),
                                Icon(
                                  isRtl
                                      ? Icons.chevron_left_rounded
                                      : Icons.chevron_right_rounded,
                                  size: 14.r,
                                  color: tierChevronColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3.r),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5.h,
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : AppColors.slate200,
                          valueColor: AlwaysStoppedAnimation<Color>(tierColor),
                        ),
                      ),
                    ],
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

// ---------------------------------------------------------------------------
// 6. Category Filter Dock & Inline Search Bar
// ---------------------------------------------------------------------------

class _CategoryFilterDock extends StatelessWidget {
  final QuestType? selectedCategory;
  final TextEditingController searchController;
  final String searchQuery;
  final bool isDark;
  final ValueChanged<QuestType?> onCategorySelected;
  final ValueChanged<String> onSearchChanged;

  const _CategoryFilterDock({
    required this.selectedCategory,
    required this.searchController,
    required this.searchQuery,
    required this.isDark,
    required this.onCategorySelected,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final categories = QuestType.values;
    final blueAccent = isDark ? AppColors.blue300 : const Color(0xFF1D4ED8);
    final selectedAccent = selectedCategory != null
        ? CategoryColors.accessibleAccent(
            CategoryColors.forCategory(selectedCategory!.name),
            isDark: isDark,
          )
        : blueAccent;

    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title & Search Field with optional Category Deep Dive
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    selectedCategory != null
                        ? context
                              .tr(
                                'games.${selectedCategory!.serializedName}.title',
                                fallback: selectedCategory!.name.toUpperCase(),
                              )
                              .toUpperCase()
                        : context.tr(
                            'quest_archive.title',
                            fallback: 'QUEST ARCHIVE',
                          ),
                    maxLines: 2,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                if (selectedCategory != null)
                  Semantics(
                    button: true,
                    label: context.tr('common.see_all', fallback: 'VIEW ALL'),
                    child: ScaleButton(
                      onTap: () {
                        try {
                          Haptics.vibrate(HapticsType.light);
                        } catch (_) {}
                        context.push(
                          '${AppRouter.categoryGamesRoute}?category=${selectedCategory!.name}',
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: selectedAccent.withValues(
                            alpha: isDark ? 0.16 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: selectedAccent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.tr(
                                'common.see_all',
                                fallback: 'VIEW ALL',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w800,
                                color: selectedAccent,
                                letterSpacing: 0.6,
                              ),
                            ),
                            SizedBox(width: 3.w),
                            Icon(
                              isRtl
                                  ? LucideIcons.chevronLeft
                                  : LucideIcons.chevronRight,
                              size: 12.r,
                              color: selectedAccent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  // 100+ Games Flagship Counter Badge (1-Tap Navigates to Quest Archive Screen)
                  Semantics(
                    button: true,
                    label: '100+ Games',
                    child: ScaleButton(
                      onTap: () {
                        try {
                          Haptics.vibrate(HapticsType.light);
                        } catch (_) {}
                        context.push(AppRouter.libraryRoute);
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: blueAccent.withValues(
                            alpha: isDark ? 0.16 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: blueAccent.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sports_esports_rounded,
                              size: 13.r,
                              color: blueAccent,
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              '100+ Games',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w900,
                                color: blueAccent,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(width: 3.w),
                            Icon(
                              isRtl
                                  ? LucideIcons.chevronLeft
                                  : LucideIcons.chevronRight,
                              size: 12.r,
                              color: blueAccent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          SizedBox(height: 10.h),

          // Quick Search Input - Clean, World-Class Standard Native Field
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: tokens.surface,
                hintText: context.tr(
                  'quest_archive.search_hint',
                  fallback: 'Search quests...',
                ),
                hintStyle: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: tokens.textSecondary,
                ),
                prefixIcon: Icon(
                  LucideIcons.search,
                  size: 18.r,
                  color: tokens.textSecondary,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: context.tr('common.clear', fallback: 'Clear'),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18.r,
                          color: tokens.textSecondary,
                        ),
                        splashRadius: 18.r,
                        onPressed: () {
                          searchController.clear();
                          onSearchChanged('');
                        },
                      )
                    : null,
                contentPadding: EdgeInsets.symmetric(
                  vertical: 12.h,
                  horizontal: 16.w,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: BorderSide(color: tokens.border, width: 1.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: BorderSide(color: blueAccent, width: 1.5),
                ),
              ),
            ),
          ),

          SizedBox(height: 8.h),

          // Horizontal Category Tab Pills - Full Bleed Edge-to-Edge Scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Row(
              children: [
                // "All" Pill (100 games across all 9 categories)
                _FilterPill(
                  label: context.tr(
                    'categories.all',
                    fallback: 'All (${GameSubtype.values.length})',
                  ),
                  icon: Icons.auto_awesome_mosaic_rounded,
                  isSelected: selectedCategory == null,
                  color: const Color(0xFF1D4ED8),
                  onSelectedColor: Colors.white,
                  isDark: isDark,
                  onTap: () => onCategorySelected(null),
                ),
                SizedBox(width: 8.w),
                // Category Pills
                ...categories.map((type) {
                  final isSelected = selectedCategory == type;
                  final color = CategoryColors.forCategory(type.name);
                  final onColor = CategoryColors.onColor(type.name);
                  final icon = GameHelper.getIconForCategory(type);
                  final title = context.tr(
                    'games.${type.serializedName}.title',
                    fallback:
                        type.name[0].toUpperCase() + type.name.substring(1),
                  );

                  return Padding(
                    padding: EdgeInsetsDirectional.only(end: 8.w),
                    child: _FilterPill(
                      label: title,
                      icon: icon,
                      isSelected: isSelected,
                      color: color,
                      onSelectedColor: onColor,
                      isDark: isDark,
                      onTap: () => onCategorySelected(type),
                    ),
                  );
                }),
              ],
            ),
          ),
          SizedBox(height: 14.h),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final Color onSelectedColor;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.color,
    required this.onSelectedColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pillBg = isSelected ? color : tokens.surface;
    final pillBorder = isSelected ? color : tokens.border;

    return Builder(
      builder: (pillCtx) {
        return Semantics(
          button: true,
          selected: isSelected,
          label: label,
          child: ScaleButton(
            onTap: () {
              Scrollable.ensureVisible(
                pillCtx,
                alignment: 0.5,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              );
              onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 12.w : 10.w,
                vertical: 7.h,
              ),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: pillBorder, width: 1.0),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 13.r,
                    color: isSelected ? onSelectedColor : tokens.textSecondary,
                  ),
                  SizedBox(width: 5.w),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: isSelected
                          ? FontWeight.w900
                          : FontWeight.w700,
                      color: isSelected ? onSelectedColor : tokens.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 7. Active Realm Header Banner & Interactive Search Sliver
// ---------------------------------------------------------------------------

class _ActiveRealmHeaderBanner extends StatelessWidget {
  final QuestType category;
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;

  const _ActiveRealmHeaderBanner({
    required this.category,
    required this.user,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = LevelThemeHelper.getCategoryTheme(
      category.name,
      isDark: isDark,
      isMidnight: isMidnight,
    );
    final stats = CategoryGamesLogic.getCategoryStats(user, category.name);
    final baseColor = CategoryColors.forCategory(category.name);
    final accentColor = CategoryColors.accessibleAccent(
      baseColor,
      isDark: isDark,
    );
    final cardBg = tokens.surface;

    final titleText = context.tr(
      'games.${category.serializedName}.title',
      fallback: theme.title,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        10.h,
        AppSpacing.screen,
        4.h,
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: accentColor.withValues(alpha: isDark ? 0.28 : 0.22),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: baseColor.withValues(alpha: isDark ? 0.20 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(theme.icon, color: accentColor, size: 18.r),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 4.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        titleText.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: tokens.textPrimary,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: baseColor.withValues(
                            alpha: isDark ? 0.20 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          '${stats.completedLevels}/${CategoryGamesLogic.formatNumber(stats.totalLevels)} Levels',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${stats.earnedStars} ⭐ earned • Tap any level to play',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            MasteryDuelEntryButton(categoryId: category.name, compact: true),
          ],
        ),
      ),
    );
  }
}

class _QuestSearchSliver extends StatelessWidget {
  final UserEntity user;
  final bool isDark;
  final QuestType? selectedCategory;
  final String searchQuery;

  const _QuestSearchSliver({
    required this.user,
    required this.isDark,
    required this.selectedCategory,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    // Gather matching subtypes
    final List<GameSubtype> filtered = [];

    final categoriesToScan = selectedCategory != null
        ? [selectedCategory!]
        : QuestType.values;

    for (final type in categoriesToScan) {
      for (final s in type.subtypes) {
        if (s.isLegacy) continue;

        if (searchQuery.isNotEmpty) {
          final metadata = GameHelper.getGameMetadata(s, isDark: isDark);
          final matchesTitle = metadata.title.toLowerCase().contains(
            searchQuery,
          );
          final matchesCat = metadata.categoryName.toLowerCase().contains(
            searchQuery,
          );
          final matchesName = s.name.toLowerCase().contains(searchQuery);
          if (!matchesTitle && !matchesCat && !matchesName) continue;
        }

        filtered.add(s);
      }
    }

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: 48.h,
          ),
          child: Center(
            child: Column(
              children: [
                Icon(
                  LucideIcons.searchX,
                  size: 36.r,
                  color: tokens.textSecondary,
                ),
                SizedBox(height: 8.h),
                Text(
                  context.tr(
                    'quest_archive.no_results',
                    fallback: 'No matching quests found',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  context.tr(
                    'quest_archive.no_results_sub',
                    fallback: 'Try a different search or category',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final extraScaleHeight = math.max(0.0, textScale - 1.0) * 72.h;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        8.h,
        AppSpacing.screen,
        120.h + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10.w,
          mainAxisSpacing: 10.h,
          mainAxisExtent: 178.h + extraScaleHeight,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final subtype = filtered[index];
            return _QuestGridCard(subtype: subtype, user: user, isDark: isDark);
          },
          childCount: filtered.length,
        ),
      ),
    );
  }
}

class _QuestGridCard extends StatelessWidget {
  final GameSubtype subtype;
  final UserEntity user;
  final bool isDark;

  const _QuestGridCard({
    required this.subtype,
    required this.user,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final metadata = GameHelper.getGameMetadata(subtype, isDark: isDark);
    final category = GameHelper.getCategoryForSubtype(subtype);
    final baseColor = CategoryColors.forCategory(category);
    final accentColor = CategoryColors.accessibleAccent(
      baseColor,
      isDark: isDark,
    );

    final rawMax = CurriculumManifest.getLevels(subtype.name);
    final maxLevels = rawMax > 0 ? rawMax : 20;
    final completed = user.completedLevels[subtype.name] ?? const <int>[];
    final levelsCleared = _countValidCleared(completed, maxLevels);
    final isMastered = levelsCleared >= maxLevels;
    final currentLevel = _resolveNextQuestLevel(
      completed,
      maxLevels,
    ).clamp(1, maxLevels);
    final isNew =
        levelsCleared == 0 && !user.categoryStats.containsKey(subtype.name);
    final isTollGate = TollGateHelper.isTollGate(
      user: user,
      gameType: subtype.name,
      level: currentLevel,
    );
    final tollGateInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final tollGateGraphic =
        isDark ? AppColors.goldLight : AppColors.goldSolid;

    return Semantics(
      button: true,
      label: '${metadata.title}, ${metadata.categoryName}',
      child: ScaleButton(
        // Tapping card body opens level roadmap
        onTap: () {
          context.push(
            '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(category)}&gameType=${Uri.encodeQueryComponent(subtype.name)}',
          );
        },
        child: Container(
          padding: EdgeInsets.all(12.r),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: tokens.border, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top row: Icon + Level Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: baseColor.withValues(alpha: isDark ? 0.20 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(metadata.icon, color: accentColor, size: 18.r),
                  ),
                  Flexible(
                    child: _buildCardBadge(
                      context,
                      isNew,
                      isMastered,
                      currentLevel,
                      levelsCleared,
                      accentColor,
                      baseColor,
                    ),
                  ),
                ],
              ),

              // Middle: Title & Category
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metadata.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      metadata.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom CTA: Direct Play Button (1-Tap Entry / Toll Gate Unlock!)
              Semantics(
                button: true,
                label: isTollGate
                    ? '${context.tr('toll_gate.unlock_short', fallback: 'UNLOCK')} ${metadata.title}'
                    : 'PLAY ${metadata.title}',
                child: ScaleButton(
                  onTap: () {
                    try {
                      Haptics.vibrate(HapticsType.light);
                    } catch (_) {}
                    if (TollGateHelper.handleTollGateIfNeeded(
                      context: context,
                      user: user,
                      gameType: subtype.name,
                      level: currentLevel,
                    )) {
                      return;
                    }
                    context.push(
                      '/game?category=${Uri.encodeQueryComponent(category)}&gameType=${Uri.encodeQueryComponent(subtype.name)}&level=$currentLevel',
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    constraints: BoxConstraints(minHeight: 34.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 5.h,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isTollGate
                          ? (isDark
                                ? AppColors.amber500.withValues(alpha: 0.22)
                                : AppColors.amber100)
                          : baseColor.withValues(alpha: isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isTollGate
                            ? (isDark
                                  ? tollGateInk.withValues(alpha: 0.45)
                                  : AppColors.amber500)
                            : accentColor.withValues(alpha: 0.35),
                        width: 1.0,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isTollGate)
                            Icon(
                              Icons.lock_rounded,
                              color: tollGateGraphic,
                              size: 13.r,
                            )
                          else
                            Transform.flip(
                              flipX: isRtl,
                              child: Icon(
                                Icons.play_arrow_rounded,
                                color: accentColor,
                                size: 15.r,
                              ),
                            ),
                          SizedBox(width: 3.w),
                          Text(
                            isTollGate
                                ? context.tr(
                                    'toll_gate.unlock_short',
                                    fallback: 'UNLOCK',
                                  )
                                : 'PLAY',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w900,
                              color: isTollGate ? tollGateInk : accentColor,
                              letterSpacing: 0.8,
                            ),
                          ),
                          if (isTollGate) ...[
                            SizedBox(width: 3.w),
                            Icon(
                              Icons.vpn_key_rounded,
                              color: tollGateGraphic,
                              size: 12.r,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardBadge(
    BuildContext context,
    bool isNew,
    bool isMastered,
    int currentLevel,
    int levelsCleared,
    Color accentColor,
    Color baseColor,
  ) {
    if (isNew) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: isDark ? 0.22 : 0.12),
          borderRadius: BorderRadius.circular(6.r),
          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
        ),
        child: Text(
          context.tr('quest_archive.new_badge', fallback: 'NEW'),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w900,
            color: accentColor,
          ),
        ),
      );
    }

    if (isMastered) {
      return Container(
        padding: EdgeInsets.all(4.r),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
          ),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check_rounded, color: AppColors.slate900, size: 12.r),
      );
    }

    // Tier badge colors with sunlit Light-mode pills (zero brown text)
    final bool isGoldTier = levelsCleared >= 100;
    final bool isOrangeTier =
        !isGoldTier && levelsCleared < 50 && levelsCleared >= 25;
    Color ringColor = accentColor;
    if (isGoldTier) {
      ringColor = const Color(0xFFFBBF24);
    } else if (levelsCleared >= 50) {
      ringColor = isDark ? AppColors.slate200 : AppColors.slate600;
    } else if (isOrangeTier) {
      ringColor = isDark ? const Color(0xFFFB923C) : const Color(0xFFF97316);
    }

    final Color badgeBg;
    final Color badgeBorder;
    final Color badgeText;
    if (!isDark && isGoldTier) {
      badgeBg = AppColors.amber100;
      badgeBorder = AppColors.amber500;
      badgeText = AppColors.slate900;
    } else if (!isDark && isOrangeTier) {
      badgeBg = const Color(0xFFFFEDD5);
      badgeBorder = const Color(0xFFF97316);
      badgeText = AppColors.slate900;
    } else {
      badgeBg = ringColor.withValues(alpha: isDark ? 0.20 : 0.10);
      badgeBorder = ringColor.withValues(alpha: 0.35);
      badgeText = ringColor;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: badgeBorder),
      ),
      child: Text(
        'LVL $currentLevel',
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w900,
          color: badgeText,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 8. Shimmer Loading Skeleton Matching the GamesScreen 1:1 Layout
// ---------------------------------------------------------------------------

class _QuestHubShimmer extends StatelessWidget {
  const _QuestHubShimmer();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final borderColor = tokens.border;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: 16.h,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Sticky Header Pills Shimmer
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShimmerLoading.rounded(
                    width: 136.w,
                    height: 36.h,
                    borderRadius: 20,
                  ),
                  SizedBox(width: 8.w),
                  ShimmerLoading.rounded(
                    width: 68.w,
                    height: 36.h,
                    borderRadius: 20,
                  ),
                  SizedBox(width: 6.w),
                  ShimmerLoading.rounded(
                    width: 54.w,
                    height: 36.h,
                    borderRadius: 20,
                  ),
                ],
              ),

              SizedBox(height: 16.h),

              // 2. 1v1 PvP Staking Arena Card Shimmer
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ShimmerLoading.circular(width: 44.r, height: 44.r),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  ShimmerLoading.rounded(
                                    width: 120.w,
                                    height: 16.h,
                                    borderRadius: 6,
                                  ),
                                  ShimmerLoading.rounded(
                                    width: 86.w,
                                    height: 18.h,
                                    borderRadius: 6,
                                  ),
                                ],
                              ),
                              SizedBox(height: 6.h),
                              ShimmerLoading.rounded(
                                width: 190.w,
                                height: 12.h,
                                borderRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: ShimmerLoading.rounded(
                            width: double.infinity,
                            height: 40.h,
                            borderRadius: 10,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          flex: 4,
                          child: ShimmerLoading.rounded(
                            width: double.infinity,
                            height: 40.h,
                            borderRadius: 10,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          flex: 3,
                          child: ShimmerLoading.rounded(
                            width: double.infinity,
                            height: 40.h,
                            borderRadius: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16.h),

              // 3. Quick Resume Hero Card Shimmer
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(AppSpacing.cardSpacious),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerLoading.rounded(
                                width: 105.w,
                                height: 20.h,
                                borderRadius: 8,
                              ),
                              SizedBox(height: 8.h),
                              ShimmerLoading.rounded(
                                width: 155.w,
                                height: 20.h,
                                borderRadius: 6,
                              ),
                              SizedBox(height: 6.h),
                              ShimmerLoading.rounded(
                                width: 80.w,
                                height: 12.h,
                                borderRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        ShimmerLoading.circular(width: 48.r, height: 48.r),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerLoading.rounded(
                                width: 72.w,
                                height: 12.h,
                                borderRadius: 4,
                              ),
                              SizedBox(height: 6.h),
                              ShimmerLoading.rounded(
                                width: double.infinity,
                                height: 6.h,
                                borderRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 16.w),
                        ShimmerLoading.rounded(
                          width: 92.w,
                          height: 40.h,
                          borderRadius: 14,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16.h),

              // 4. Curriculum Mastery Tier Card Shimmer
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Row(
                  children: [
                    ShimmerLoading.rounded(
                      width: 38.r,
                      height: 38.r,
                      borderRadius: 12,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ShimmerLoading.rounded(
                                width: 128.w,
                                height: 14.h,
                                borderRadius: 6,
                              ),
                              ShimmerLoading.rounded(
                                width: 76.w,
                                height: 12.h,
                                borderRadius: 6,
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          ShimmerLoading.rounded(
                            width: double.infinity,
                            height: 5.h,
                            borderRadius: 3,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16.h),

              // 5. Category Filter Dock & Search Input Shimmer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerLoading.rounded(
                    width: 118.w,
                    height: 14.h,
                    borderRadius: 6,
                  ),
                  ShimmerLoading.rounded(
                    width: 84.w,
                    height: 22.h,
                    borderRadius: 10,
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              ShimmerLoading.rounded(
                width: double.infinity,
                height: 46.h,
                borderRadius: 16,
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  ShimmerLoading.rounded(
                    width: 78.w,
                    height: 32.h,
                    borderRadius: 14,
                  ),
                  SizedBox(width: 8.w),
                  ShimmerLoading.rounded(
                    width: 96.w,
                    height: 32.h,
                    borderRadius: 14,
                  ),
                  SizedBox(width: 8.w),
                  ShimmerLoading.rounded(
                    width: 92.w,
                    height: 32.h,
                    borderRadius: 14,
                  ),
                ],
              ),

              SizedBox(height: 16.h),

              // 6. Overworld Realm Cards Shimmer (matches OverworldRealmsSliver)
              for (int i = 0; i < 3; i++) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(color: borderColor, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ShimmerLoading.circular(width: 44.r, height: 44.r),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ShimmerLoading.rounded(
                                      width: 110.w,
                                      height: 15.h,
                                      borderRadius: 6,
                                    ),
                                    SizedBox(width: 8.w),
                                    ShimmerLoading.rounded(
                                      width: 56.w,
                                      height: 16.h,
                                      borderRadius: 6,
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6.h),
                                ShimmerLoading.rounded(
                                  width: 140.w,
                                  height: 11.h,
                                  borderRadius: 4,
                                ),
                                SizedBox(height: 8.h),
                                ShimmerLoading.rounded(
                                  width: double.infinity,
                                  height: 6.h,
                                  borderRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (i < 2) SizedBox(height: 10.h),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
