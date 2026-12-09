import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/duel_buddy_stage.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_page.dart';

/// Category-agnostic Mastery Duel Hub showing unlocked games, crowns,
/// completed-level section pickers, and daily `+5` coin progress.
class MasteryDuelHubPage extends StatefulWidget {
  final String categoryId;
  final MasteryDuelRepository? repositoryOverride;

  const MasteryDuelHubPage({
    super.key,
    required this.categoryId,
    this.repositoryOverride,
  });

  @override
  State<MasteryDuelHubPage> createState() => _MasteryDuelHubPageState();
}

class _MasteryDuelHubPageState extends State<MasteryDuelHubPage> {
  late final MasteryDuelRepository _repository;
  MasteryDuelHubSnapshot? _snapshot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repositoryOverride ?? di.sl<MasteryDuelRepository>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadAndSync());
    });
  }

  UserEntity? _currentUser(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.user;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadAndSync() async {
    final user = _currentUser(context);
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    await _flushPendingCoinsIfOnline(user.id);

    final snap = await _repository.getHubSnapshot(
      user: user,
      categoryId: widget.categoryId,
    );
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _isLoading = false;
    });
  }

  Future<void> _flushPendingCoinsIfOnline(String uid) async {
    try {
      final isOnline = di.sl.isRegistered<NetworkInfo>()
          ? await di.sl<NetworkInfo>().isConnected
          : false;
      if (!isOnline || !mounted) return;

      final economyBloc = context.read<EconomyBloc>();
      if (economyBloc.state.isLoading) return;

      final pending = await _repository.consumePendingCoins(uid);
      if (pending <= 0) return;

      if (!mounted) {
        await _repository.restorePendingCoins(uid, pending);
        return;
      }

      economyBloc.add(
        EconomyAddCoinsRequested(
          pending,
          title: MasteryDuelRepository.winCoinHistoryKey,
        ),
      );
    } catch (_) {
      // Safe no-op if EconomyBloc/NetworkInfo is absent in isolated tests.
    }
  }

  Future<void> _launchDuel({
    required String gameTitle,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
  }) async {
    await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MasteryDuelPage(
          categoryId: widget.categoryId,
          gameTitle: gameTitle,
          gameType: gameType,
          tier: tier,
        ),
      ),
    );
    if (mounted) {
      unawaited(_loadAndSync());
    }
  }

  void _triggerSelectionHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }
  }

  Future<void> _openGameLevels(GameSubtype gameType) async {
    await context.push(
      '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(widget.categoryId)}&gameType=${Uri.encodeQueryComponent(gameType.name)}',
    );
    if (mounted) {
      unawaited(_loadAndSync());
    }
  }

  void _showUnlockSheet({
    required String title,
    required String description,
    required IconData icon,
    required Color accentColor,
    required GameSubtype? targetGame,
    required String ctaLabel,
    String? progressText,
  }) {
    _triggerSelectionHaptic();
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctaFg =
        ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
            ? Colors.white
            : AppColors.slate900;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetCtx) {
        final maxSheetHeight = MediaQuery.sizeOf(sheetCtx).height * 0.85;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetHeight),
            child: SingleChildScrollView(
              padding: AppSpacing.bottomSheetPadding(sheetCtx, top: 14.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: tokens.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  SizedBox(height: 14.h),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 56.r,
                      height: 56.r,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.22 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      child: Icon(icon, size: 28.r, color: accentColor),
                    ),
                    Positioned(
                      right: -4.r,
                      bottom: -4.r,
                      child: Container(
                        width: 22.r,
                        height: 22.r,
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: tokens.border),
                        ),
                        child: Icon(
                          LucideIcons.lock,
                          size: 12.r,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: tokens.textSecondary,
                  ),
                ),
                if (progressText != null) ...[
                  SizedBox(height: 10.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(
                        alpha: isDark ? 0.18 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      progressText,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: ScaleButton(
                        onTap: () => Navigator.of(sheetCtx).pop(),
                        child: Container(
                          height: 46.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tokens.surfaceVariant,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Text(
                            context.tr('common.close', fallback: 'Close'),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (targetGame != null) ...[
                      SizedBox(width: 10.w),
                      Expanded(
                        flex: 2,
                        child: ScaleButton(
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            unawaited(_openGameLevels(targetGame));
                          },
                          child: Container(
                            height: 46.h,
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accentColor,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Text(
                              ctaLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w900,
                                color: ctaFg,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _onLockedMixTap(
    MasteryDuelHubSnapshot snap,
    ThemeResult catTheme,
    String categoryLabel,
  ) {
    final remaining = (MasteryDuelRepository.minQuestionsPerDuel -
            snap.totalCompletedLevels)
        .clamp(1, MasteryDuelRepository.minQuestionsPerDuel);
    final nextGame =
        snap.games.where((g) => !g.isUnlocked).firstOrNull?.gameType ??
        snap.games.firstOrNull?.gameType;
    final nextGameTitle = nextGame != null
        ? LevelThemeHelper.getTheme(
            nextGame.name,
            isDark: Theme.of(context).brightness == Brightness.dark,
          ).title
        : categoryLabel;
    final accentColor = CategoryColors.accessibleAccent(
      catTheme.primaryColor,
      isDark: Theme.of(context).brightness == Brightness.dark,
    );

    _showUnlockSheet(
      title: context.tr(
        'mastery_duel.unlock_mix_title',
        args: [categoryLabel],
        fallback: 'Unlock All $categoryLabel Mix',
      ),
      description: context.tr(
        'mastery_duel.unlock_mix_desc',
        args: ['$remaining', categoryLabel],
        fallback:
            'Complete $remaining more $categoryLabel level(s) in any game to unlock Mix Duels.',
      ),
      icon: catTheme.icon,
      accentColor: accentColor,
      targetGame: nextGame,
      ctaLabel: context.tr(
        'mastery_duel.go_to_game_btn',
        args: [nextGameTitle],
        fallback: 'Play $nextGameTitle',
      ),
      progressText: context.tr(
        'mastery_duel.mix_progress',
        args: [
          '${snap.totalCompletedLevels}',
          '${MasteryDuelRepository.minQuestionsPerDuel}',
        ],
        fallback:
            '${snap.totalCompletedLevels}/${MasteryDuelRepository.minQuestionsPerDuel} completed',
      ),
    );
  }

  void _onLockedGameTap(MasteryDuelGameStatus status, String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gameTheme = LevelThemeHelper.getTheme(
      status.gameType.name,
      isDark: isDark,
    );
    _showUnlockSheet(
      title: context.tr(
        'mastery_duel.unlock_game_title',
        args: [title],
        fallback: 'Unlock $title Duel',
      ),
      description: context.tr(
        'mastery_duel.unlock_game_desc',
        args: [title, VowlAssets.opponentDefaultName],
        fallback:
            'Complete Level 1 of $title to unlock 1v1 duels against ${VowlAssets.opponentDefaultName}.',
      ),
      icon: gameTheme.icon,
      accentColor: gameTheme.primaryColor,
      targetGame: status.gameType,
      ctaLabel: context.tr(
        'mastery_duel.start_level_1_btn',
        fallback: 'Go to Level 1',
      ),
    );
  }

  void _onGameCardTap(MasteryDuelGameStatus status, String title) {
    if (!status.isUnlocked) {
      _onLockedGameTap(status, title);
      return;
    }
    if (status.tiers.length <= 1) {
      unawaited(
        _launchDuel(
          gameTitle: title,
          gameType: status.gameType,
          tier: status.tiers.firstOrNull,
        ),
      );
      return;
    }

    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = LevelThemeHelper.getTheme(status.gameType.name, isDark: isDark);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'mastery_duel.choose_section',
                    args: [title],
                    fallback: '$title • Choose Section',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 12.h),
                ScaleButton(
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    unawaited(
                      _launchDuel(
                        gameTitle: context.tr(
                          'mastery_duel.all_completed_title',
                          args: [title],
                          fallback: '$title (All Completed)',
                        ),
                        gameType: status.gameType,
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.r),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withValues(
                        alpha: isDark ? 0.2 : 0.1,
                      ),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: theme.primaryColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.shuffle,
                          color: theme.primaryColor,
                          size: 18.r,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            context.tr(
                              'mastery_duel.all_completed_levels',
                              args: ['${status.completedLevels.length}'],
                              fallback:
                                  'All Completed Levels (${status.completedLevels.length})',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.play_arrow_rounded,
                          color: theme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 240.h),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: status.tiers.length,
                    separatorBuilder: (_, _) => SizedBox(height: 8.h),
                    itemBuilder: (_, idx) {
                      final tier = status.tiers[idx];
                      return ScaleButton(
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          unawaited(
                            _launchDuel(
                              gameTitle: '$title (${tier.label})',
                              gameType: status.gameType,
                              tier: tier,
                            ),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceVariant,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tier.label,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                context.tr(
                                  'mastery_duel.tier_done',
                                  args: ['${tier.completedLevels.length}'],
                                  fallback:
                                      '${tier.completedLevels.length}/10 done',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textSecondary,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18.r,
                                color: tokens.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _titleCase(String raw) {
    if (raw.isEmpty) return raw;
    return raw
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight = context.isMidnight;
    final tokens = context.tokens;
    final catTheme = LevelThemeHelper.getCategoryTheme(
      widget.categoryId,
      isDark: isDark,
      isMidnight: isMidnight,
    );
    final categoryLabel = _titleCase(catTheme.title);
    final bgColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : Colors.white);

    final isSupported = MasteryDuelRepository.isCategorySupported(
      widget.categoryId,
    );

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          const MeshGradientBackground(showLetters: false),
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    8.h,
                    AppSpacing.screen,
                    8.h,
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back',
                        child: ScaleButton(
                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(AppRouter.homeRoute);
                            }
                          },
                          child: Container(
                            width: 44.r,
                            height: 44.r,
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(color: tokens.border),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18.r,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AutoSizeText(
                              context.tr(
                                'mastery_duel.hub_title',
                                args: [categoryLabel],
                                fallback: '$categoryLabel Mastery',
                              ),
                              maxLines: 1,
                              minFontSize: 13,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                              ),
                            ),
                            AutoSizeText(
                              context.tr(
                                'mastery_duel.hub_subtitle',
                                fallback: 'Completed levels only',
                              ),
                              maxLines: 1,
                              minFontSize: 9,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w600,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_snapshot != null)
                        Semantics(
                          label: context.tr(
                            'mastery_duel.daily_wins_semantic',
                            args: [
                              '${_snapshot!.dailyRewardedWins}',
                              '${_snapshot!.dailyRewardCap}',
                            ],
                            fallback:
                                '${_snapshot!.dailyRewardedWins} of ${_snapshot!.dailyRewardCap} daily rewarded wins used',
                          ),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: (isDark
                                      ? AppColors.goldLight
                                      : AppColors.goldSolid)
                                  .withValues(alpha: isDark ? 0.20 : 0.12),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                VowlCoinIcon(size: 14.r),
                                SizedBox(width: 5.w),
                                Text(
                                  context.tr(
                                    'mastery_duel.daily_wins_pill',
                                    args: [
                                      '${_snapshot!.dailyRewardedWins}',
                                      '${_snapshot!.dailyRewardCap}',
                                    ],
                                    fallback:
                                        '${_snapshot!.dailyRewardedWins}/${_snapshot!.dailyRewardCap} today',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w900,
                                    color: isDark
                                        ? AppColors.goldLight
                                        : AppColors.goldSolid,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                Expanded(
                  child: !isSupported
                      ? Center(
                          child: Text(
                            context.tr(
                              'mastery_duel.coming_soon',
                              args: [catTheme.title],
                              fallback: 'Coming soon for ${catTheme.title}!',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                              color: tokens.textSecondary,
                            ),
                          ),
                        )
                      : (_isLoading || _snapshot == null)
                      ? const _HubShimmerSkeleton()
                      : _buildContent(
                          context,
                          _snapshot!,
                          catTheme,
                          categoryLabel,
                          isDark,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    MasteryDuelHubSnapshot snap,
    ThemeResult catTheme,
    String categoryLabel,
    bool isDark,
  ) {
    final tokens = context.tokens;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        6.h,
        AppSpacing.screen,
        28.h,
      ),
      children: [
        if (snap.pendingCoins > 0) ...[
          Container(
            margin: EdgeInsets.only(bottom: 10.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.goldLight : AppColors.goldSolid)
                  .withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Row(
              children: [
                VowlCoinIcon.stack(size: 18.r),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    context.tr(
                      'mastery_duel.pending_coins_banner',
                      args: ['${snap.pendingCoins}'],
                      fallback:
                          '+${snap.pendingCoins} coins saved offline — syncing next time you\'re online.',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.goldLight : AppColors.goldSolid,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Hero Category Mix Card (Clean colorful elevated VS card)
        Builder(
          builder: (context) {
            final user = _currentUser(context);
            final userBuddyKey = VowlAssets.resolveMascotKey(user?.vowlMascot);
            final userBuddyName = VowlAssets.resolveBuddyDisplayName(
              user?.vowlMascot,
              customNickname: user?.getBuddyNickname(),
              context: context,
            );
            final equipped =
                user?.effectiveEquippedAccessories ?? const {};
            final accentColor = CategoryColors.accessibleAccent(
              catTheme.primaryColor,
              isDark: isDark,
            );
            final playFg =
                ThemeData.estimateBrightnessForColor(accentColor) ==
                        Brightness.dark
                    ? Colors.white
                    : AppColors.slate900;

            return ScaleButton(
              onTap: snap.mixUnlocked
                  ? () => _launchDuel(
                        gameTitle: context.tr(
                          'mastery_duel.mix_duel_title',
                          args: [categoryLabel],
                          fallback: '$categoryLabel Mix Duel',
                        ),
                      )
                  : () => _onLockedMixTap(snap, catTheme, categoryLabel),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 11.h),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: snap.mixUnlocked
                        ? accentColor.withValues(alpha: isDark ? 0.60 : 0.50)
                        : tokens.border,
                    width: snap.mixUnlocked ? 1.5 : 1.1,
                  ),
                  boxShadow: snap.mixUnlocked
                      ? [
                          BoxShadow(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.18 : 0.11,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top header bar: small icon + Mix title & subtitle + +5 coin pill
                    Row(
                      children: [
                        Container(
                          width: 28.r,
                          height: 28.r,
                          decoration: BoxDecoration(
                            color: snap.mixUnlocked
                                ? accentColor.withValues(
                                    alpha: isDark ? 0.24 : 0.14,
                                  )
                                : tokens.surfaceVariant,
                            borderRadius: BorderRadius.circular(9.r),
                          ),
                          child: Icon(
                            snap.mixUnlocked
                                ? catTheme.icon
                                : LucideIcons.lock,
                            color: snap.mixUnlocked
                                ? accentColor
                                : tokens.textDisabled,
                            size: 15.r,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: AutoSizeText(
                                      context.tr(
                                        'mastery_duel.all_category_mix',
                                        args: [categoryLabel],
                                        fallback: 'All $categoryLabel Mix',
                                      ),
                                      maxLines: 1,
                                      minFontSize: 12,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 14.5.sp,
                                        fontWeight: FontWeight.w900,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (snap.mixHasCrown) ...[
                                    SizedBox(width: 5.w),
                                    Icon(
                                      LucideIcons.award,
                                      size: 14.r,
                                      color: AppColors.amber500,
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                snap.mixUnlocked
                                    ? context.tr(
                                        'mastery_duel.mix_desc_unlocked',
                                        fallback: 'Shuffles all unlocked games',
                                      )
                                    : context.tr(
                                        'mastery_duel.mix_desc_locked',
                                        args: [
                                          '${MasteryDuelRepository.minQuestionsPerDuel}',
                                        ],
                                        fallback:
                                            'Complete ${MasteryDuelRepository.minQuestionsPerDuel} levels total to unlock',
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? AppColors.goldLight
                                    : AppColors.goldSolid)
                                .withValues(alpha: isDark ? 0.18 : 0.11),
                            borderRadius: BorderRadius.circular(9.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VowlCoinIcon(size: 12.r),
                              SizedBox(width: 3.w),
                              Text(
                                '+${MasteryDuelRepository.winCoinReward}',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w900,
                                  color: isDark
                                      ? AppColors.goldLight
                                      : AppColors.goldInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),

                    // Compact Inline VS Showcase: User Buddy (neutral) vs Revo
                    DuelBuddyStage(
                      userBuddyKey: userBuddyKey,
                      userBuddyName: userBuddyName,
                      userEquipped: equipped,
                      opponentMood: snap.mixUnlocked
                          ? OpponentMood.smug
                          : OpponentMood.closed,
                      accentColor: accentColor,
                      vsTextColor: playFg,
                      avatarSize: 38.r,
                      vsBadgeSize: 28.r,
                      isLocked: !snap.mixUnlocked,
                      showGradientTint: true,
                      compactInline: true,
                    ),
                    SizedBox(height: 8.h),

                    // Bottom Action Row: Side-by-side Best Points & Play buttons
                    if (snap.mixUnlocked)
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 38.h,
                              padding: EdgeInsets.symmetric(horizontal: 10.w),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.18 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(11.r),
                                border: Border.all(
                                  color: accentColor.withValues(
                                    alpha: isDark ? 0.34 : 0.22,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    snap.mixBestScore > 0
                                        ? LucideIcons.award
                                        : Icons.bolt_rounded,
                                    size: 14.r,
                                    color: accentColor,
                                  ),
                                  SizedBox(width: 5.w),
                                  Flexible(
                                    child: Text(
                                      snap.mixBestScore > 0
                                          ? context.tr(
                                              'mastery_duel.best_score_pill',
                                              args: ['${snap.mixBestScore}'],
                                              fallback:
                                                  'Best: ${snap.mixBestScore} pts',
                                            )
                                          : context.tr(
                                              'mastery_duel.ready_to_play',
                                              fallback: 'Ready to play',
                                            ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 11.5.sp,
                                        fontWeight: FontWeight.w800,
                                        color: accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Container(
                              height: 38.h,
                              padding: EdgeInsets.symmetric(horizontal: 10.w),
                              decoration: BoxDecoration(
                                color: accentColor,
                                borderRadius: BorderRadius.circular(11.r),
                                boxShadow: [
                                  BoxShadow(
                                    color: accentColor.withValues(
                                      alpha: isDark ? 0.28 : 0.20,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    size: 16.r,
                                    color: playFg,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    context.tr(
                                      'mastery_duel.play_btn',
                                      fallback: 'Play',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w900,
                                      color: playFg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Container(
                        width: double.infinity,
                        height: 36.h,
                        padding: EdgeInsets.symmetric(horizontal: 10.w),
                        decoration: BoxDecoration(
                          color: tokens.surfaceVariant,
                          borderRadius: BorderRadius.circular(11.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              LucideIcons.layers,
                              size: 13.r,
                              color: tokens.textSecondary,
                            ),
                            SizedBox(width: 5.w),
                            Flexible(
                              child: Text(
                                context.tr(
                                  'mastery_duel.mix_progress',
                                  args: [
                                    '${snap.totalCompletedLevels}',
                                    '${MasteryDuelRepository.minQuestionsPerDuel}',
                                  ],
                                  fallback:
                                      '${snap.totalCompletedLevels}/${MasteryDuelRepository.minQuestionsPerDuel} completed',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textSecondary,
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
          },
        ),
        SizedBox(height: 18.h),

        Text(
          context.tr(
            'mastery_duel.games_header',
            args: [
              '${snap.games.where((g) => g.isUnlocked).length}',
              '${snap.games.length}',
            ],
            fallback:
                'GAMES (${snap.games.where((g) => g.isUnlocked).length}/${snap.games.length} UNLOCKED)',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            color: tokens.textSecondary,
          ),
        ),
        SizedBox(height: 10.h),

        for (final g in snap.games) ...[
          _buildGameTile(context, g, isDark),
          SizedBox(height: 10.h),
        ],
      ],
    );
  }

  Widget _buildGameTile(
    BuildContext context,
    MasteryDuelGameStatus status,
    bool isDark,
  ) {
    final tokens = context.tokens;
    final gameTheme = LevelThemeHelper.getTheme(
      status.gameType.name,
      isDark: isDark,
    );

    return Semantics(
      button: true,
      label: status.isUnlocked
          ? '${gameTheme.title}, ${status.completedLevels.length} completed'
          : '${gameTheme.title}, locked. Complete Level 1 to unlock',
      child: ScaleButton(
        onTap: () => _onGameCardTap(status, gameTheme.title),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: status.hasCrown
                  ? AppColors.amber500.withValues(alpha: 0.55)
                  : tokens.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42.r,
                height: 42.r,
                decoration: BoxDecoration(
                  color: status.isUnlocked
                      ? gameTheme.primaryColor.withValues(
                          alpha: isDark ? 0.22 : 0.12,
                        )
                      : tokens.surfaceVariant,
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  status.isUnlocked ? gameTheme.icon : LucideIcons.lock,
                  color: status.isUnlocked
                      ? gameTheme.primaryColor
                      : tokens.textDisabled,
                  size: 20.r,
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
                            gameTheme.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800,
                              color: status.isUnlocked
                                  ? tokens.textPrimary
                                  : tokens.textSecondary,
                            ),
                          ),
                        ),
                        if (status.hasCrown) ...[
                          SizedBox(width: 6.w),
                          Icon(
                            LucideIcons.award,
                            size: 14.r,
                            color: AppColors.amber500,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 5.h),
                    if (status.isUnlocked)
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceVariant,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              context.tr(
                                'mastery_duel.game_done_pill',
                                args: ['${status.completedLevels.length}'],
                                fallback:
                                    '${status.completedLevels.length} done',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w700,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: gameTheme.primaryColor.withValues(
                                alpha: isDark ? 0.18 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              status.bestScore > 0
                                  ? context.tr(
                                      'mastery_duel.best_score_pill',
                                      args: ['${status.bestScore}'],
                                      fallback: 'Best: ${status.bestScore} pts',
                                    )
                                  : context.tr(
                                      'mastery_duel.ready_to_play',
                                      fallback: 'Ready to play',
                                    ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w700,
                                color: gameTheme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        context.tr(
                          'mastery_duel.complete_l1_unlock',
                          fallback: 'Complete Level 1 to unlock',
                        ),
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
              if (status.isUnlocked)
                Builder(
                  builder: (_) {
                    final playFg =
                        ThemeData.estimateBrightnessForColor(
                              gameTheme.primaryColor,
                            ) ==
                            Brightness.dark
                        ? Colors.white
                        : AppColors.slate900;
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 11.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: gameTheme.primaryColor,
                        borderRadius: BorderRadius.circular(12.r),
                        boxShadow: [
                          BoxShadow(
                            color: gameTheme.primaryColor.withValues(
                              alpha: isDark ? 0.30 : 0.20,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            size: 15.r,
                            color: playFg,
                          ),
                          SizedBox(width: 2.w),
                          Text(
                            context.tr(
                              'mastery_duel.play_btn',
                              fallback: 'Play',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                              color: playFg,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                )
              else
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 7.h,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceVariant,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: tokens.border.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.lock,
                        size: 13.r,
                        color: tokens.textSecondary,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        context.tr(
                          'mastery_duel.unlock_pill',
                          fallback: 'Unlock',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w800,
                          color: tokens.textSecondary,
                        ),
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

class _HubShimmerSkeleton extends StatelessWidget {
  const _HubShimmerSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        6.h,
        AppSpacing.screen,
        24.h,
      ),
      children: [
        ShimmerLoading.rounded(height: 82.h, borderRadius: 22),
        SizedBox(height: 18.h),
        ShimmerLoading.rounded(width: 180.w, height: 14.h, borderRadius: 8),
        SizedBox(height: 12.h),
        for (int i = 0; i < 6; i++) ...[
          ShimmerLoading.rounded(height: 68.h, borderRadius: 18),
          SizedBox(height: 10.h),
        ],
      ],
    );
  }
}
