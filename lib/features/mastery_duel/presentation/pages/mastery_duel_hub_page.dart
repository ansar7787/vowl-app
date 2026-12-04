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
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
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

  void _onGameCardTap(MasteryDuelGameStatus status, String title) {
    if (!status.isUnlocked) return;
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
                                Icon(
                                  LucideIcons.coins,
                                  size: 13.r,
                                  color: isDark
                                      ? AppColors.goldLight
                                      : AppColors.goldSolid,
                                ),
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
    final onCatColor = CategoryColors.onColor(widget.categoryId);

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
                Icon(
                  LucideIcons.coins,
                  size: 16.r,
                  color: isDark ? AppColors.goldLight : AppColors.goldSolid,
                ),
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

        // Hero Category Mix Card (Solid category color — zero gradients)
        ScaleButton(
          onTap: snap.mixUnlocked
              ? () => _launchDuel(
                  gameTitle: context.tr(
                    'mastery_duel.mix_duel_title',
                    args: [categoryLabel],
                    fallback: '$categoryLabel Mix Duel',
                  ),
                )
              : null,
          child: Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: snap.mixUnlocked ? catTheme.primaryColor : tokens.surface,
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(
                color: snap.mixUnlocked
                    ? Colors.transparent
                    : tokens.border,
              ),
              boxShadow: snap.mixUnlocked
                  ? [
                      BoxShadow(
                        color: catTheme.primaryColor.withValues(
                          alpha: isDark ? 0.30 : 0.22,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46.r,
                      height: 46.r,
                      decoration: BoxDecoration(
                        color: snap.mixUnlocked
                            ? Colors.white.withValues(alpha: 0.2)
                            : tokens.surfaceVariant,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Icon(
                        snap.mixUnlocked
                            ? LucideIcons.swords
                            : LucideIcons.lock,
                        color: snap.mixUnlocked
                            ? onCatColor
                            : tokens.textDisabled,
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
                                child: AutoSizeText(
                                  context.tr(
                                    'mastery_duel.all_category_mix',
                                    args: [categoryLabel],
                                    fallback: 'All $categoryLabel Mix',
                                  ),
                                  maxLines: 1,
                                  minFontSize: 13,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w900,
                                    color: snap.mixUnlocked
                                        ? onCatColor
                                        : tokens.textPrimary,
                                  ),
                                ),
                              ),
                              if (snap.mixHasCrown) ...[
                                SizedBox(width: 6.w),
                                Icon(
                                  LucideIcons.award,
                                  size: 16.r,
                                  color: AppColors.amber400,
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 2.h),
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
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: snap.mixUnlocked
                                  ? onCatColor.withValues(alpha: 0.88)
                                  : tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Container(
                  height: 1,
                  color: snap.mixUnlocked
                      ? onCatColor.withValues(alpha: 0.16)
                      : tokens.borderSubtle,
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: snap.mixUnlocked
                            ? Colors.white.withValues(alpha: 0.18)
                            : tokens.surfaceVariant,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            snap.mixUnlocked
                                ? (snap.mixBestScore > 0
                                      ? LucideIcons.award
                                      : Icons.bolt_rounded)
                                : LucideIcons.layers,
                            size: 13.r,
                            color: snap.mixUnlocked
                                ? onCatColor
                                : tokens.textSecondary,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            snap.mixUnlocked
                                ? (snap.mixBestScore > 0
                                      ? context.tr(
                                          'mastery_duel.best_score_pill',
                                          args: ['${snap.mixBestScore}'],
                                          fallback:
                                              'Best: ${snap.mixBestScore} pts',
                                        )
                                      : context.tr(
                                          'mastery_duel.ready_to_play',
                                          fallback: 'Ready to play',
                                        ))
                                : context.tr(
                                    'mastery_duel.mix_progress',
                                    args: [
                                      '${snap.totalCompletedLevels}',
                                      '${MasteryDuelRepository.minQuestionsPerDuel}',
                                    ],
                                    fallback:
                                        '${snap.totalCompletedLevels}/${MasteryDuelRepository.minQuestionsPerDuel} completed',
                                  ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                              color: snap.mixUnlocked
                                  ? onCatColor
                                  : tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (snap.mixUnlocked)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 7.h,
                        ),
                        decoration: BoxDecoration(
                          color: onCatColor,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_arrow_rounded,
                              size: 16.r,
                              color: catTheme.primaryColor,
                            ),
                            SizedBox(width: 3.w),
                            Text(
                              context.tr(
                                'mastery_duel.play_btn',
                                fallback: 'Play',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w900,
                                color: catTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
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
      button: status.isUnlocked,
      label: '${gameTheme.title}, ${status.completedLevels.length} completed',
      child: ScaleButton(
        onTap: status.isUnlocked
            ? () => _onGameCardTap(status, gameTheme.title)
            : null,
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
