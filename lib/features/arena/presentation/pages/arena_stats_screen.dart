import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/uniform_height_column.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_match_history_screen.dart';
import 'package:vowl/features/arena/presentation/utils/arena_room_actions.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_ledger_match_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_tile.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Next-generation 2026 Arena stats screen.
///
/// Built for 120 FPS fluid rendering:
/// - Flattened single-layer cards (no heavy card-inside-card nesting).
/// - Clean outer shadows and borders matching the Vowl design language.
/// - Fully cached user avatar via [UserAvatar] ([CachedNetworkImage]).
/// - Centered 4-card metric grid for athletic balance.
/// - Human, authentic game copy (zero robotic/AI buzzwords).
/// - Adaptive light, dark, and midnight mode surfaces.
/// - Shimmer loading skeleton support for smooth transitions.
class ArenaStatsScreen extends StatelessWidget {
  final UserEntity user;
  final bool isLoading;

  const ArenaStatsScreen({
    super.key,
    required this.user,
    this.isLoading = false,
  });

  /// Accurately computes how many 1v1 Arena matches the user has played today.
  ///
  /// Combines timestamp verification from the authentic [coinHistory] ledger
  /// with calendar day validation of [lastDuelDate], avoiding any legacy
  /// accumulation bugs.
  static int calculateDailyDuelsPlayedToday(UserEntity user) {
    final now = DateTime.now();

    // 1. Count actual duel transactions recorded today in coinHistory
    int matchesTodayFromHistory = 0;
    for (final entry in user.coinHistory) {
      final titleKey = entry['titleKey'] as String? ?? '';
      final isDuelEvent = titleKey.contains('arena_duel_win') ||
          titleKey.contains('arena_duel_perfect') ||
          titleKey.contains('arena_duel_consolation') ||
          titleKey.contains('arena_duel_refund') ||
          titleKey.contains('arena_duel_draw');
      if (!isDuelEvent) continue;

      final rawDate = entry['date'] ?? entry['timestamp'];
      if (rawDate == null) continue;
      try {
        DateTime dt;
        if (rawDate is DateTime) {
          dt = rawDate;
        } else if (rawDate is String) {
          dt = DateTime.parse(rawDate);
        } else {
          final dynamic ts = rawDate;
          dt = ts.toDate() as DateTime;
        }
        final localDt = dt.toLocal();
        if (localDt.year == now.year &&
            localDt.month == now.month &&
            localDt.day == now.day) {
          matchesTodayFromHistory++;
        }
      } catch (_) {}
    }

    if (matchesTodayFromHistory > 0) {
      return matchesTodayFromHistory;
    }

    // 2. Validate calendar day of lastDuelDate if recorded
    final lastDuel = user.lastDuelDate?.toLocal();
    if (lastDuel != null) {
      final bool isDuelToday = lastDuel.year == now.year &&
          lastDuel.month == now.month &&
          lastDuel.day == now.day;

      // If last duel was definitively on an earlier date, count is strictly 0
      if (!isDuelToday) {
        return 0;
      }
    }

    // If the user has coinHistory records but none from today, and no duel timestamp today:
    if (user.coinHistory.isNotEmpty && lastDuel == null) {
      return 0;
    }

    // 3. Fallback to dailyDuelsPlayedToday, guarding against impossible legacy overflow
    if (user.dailyDuelsPlayedToday > 0) {
      final totalDuels = user.duelWins + user.duelLosses;
      if (totalDuels > 0 && user.dailyDuelsPlayedToday > totalDuels) {
        return 1;
      }
      return user.dailyDuelsPlayedToday;
    }

    return 0;
  }

  /// Static route builder.
  static Route<void> route({required UserEntity user}) {
    return MaterialPageRoute<void>(
      builder: (_) => ArenaStatsScreen(user: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMidnight = AppTheme.isMidnight(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (prev, curr) => prev.user != curr.user,
      builder: (context, authState) {
        final liveUser = authState.user ?? user;
        final totalDuels = liveUser.duelWins + liveUser.duelLosses;
        final double winRateRatio = totalDuels > 0
            ? (liveUser.duelWins / totalDuels)
            : 0.0;
        final int winRatePercent = (winRateRatio * 100).round();

        return Scaffold(
          backgroundColor: isMidnight
              ? Colors.black
              : (isDark ? AppColors.ultraDeep : AppColors.slate50),
          body: Stack(
            children: [
              // 1. Ambient Background (Repaint isolated)
              const Positioned.fill(
                child: RepaintBoundary(
                  child: MeshGradientBackground(auraColor: AppColors.indigo500),
                ),
              ),

              // 2. Safe Area Content
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // iOS-style Top Bar
                    RepaintBoundary(
                      child: _ArenaAppBar(
                        coins: liveUser.coins,
                        isDark: isDark,
                        isMidnight: isMidnight,
                      ),
                    ),

                    // Scrollable Body
                    Expanded(
                      child: isLoading
                          ? _ArenaStatsShimmer(
                              isDark: isDark,
                              isMidnight: isMidnight,
                            )
                          : SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: 12.h),

                                  // Hero Player Card
                                  _ArenaHeroCard(
                                    user: liveUser,
                                    totalDuels: totalDuels,
                                    winRatePercent: winRatePercent,
                                    winRateRatio: winRateRatio,
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                  ),

                                  SizedBox(height: 14.h),

                                  // 4 Metric Tiles (Centered content)
                                  _ArenaMetricsGrid(
                                    user: liveUser,
                                    winRatePercent: winRatePercent,
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                  ),

                                  SizedBox(height: 14.h),

                                  // Coin Summary & 7-Round Strip
                                  _ArenaCoinSummaryCard(
                                    user: liveUser,
                                    totalDuels: totalDuels,
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                  ),

                                  SizedBox(height: 14.h),

                                  // Recent Match Record
                                  _ArenaRecentMatches(
                                    user: liveUser,
                                    isDark: isDark,
                                    isMidnight: isMidnight,
                                  ),

                                  // Clearance for floating bottom dock
                                  SizedBox(height: 96.h + bottomInset),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),

              // 3. Floating Bottom Dock (Repaint isolated)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: RepaintBoundary(
                  child: _PlayArenaDock(
                    user: liveUser,
                    isDark: isDark,
                    isMidnight: isMidnight,
                    bottomInset: bottomInset,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 1. iOS-style Navigation Bar
// ---------------------------------------------------------------------------

class _ArenaAppBar extends StatelessWidget {
  final int coins;
  final bool isDark;
  final bool isMidnight;

  const _ArenaAppBar({
    required this.coins,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    final cardBg = isMidnight
        ? Colors.black.withValues(alpha: 0.6)
        : (isDark
              ? AppColors.slate800.withValues(alpha: 0.8)
              : Colors.white.withValues(alpha: 0.85));

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
      child: Row(
        children: [
          // iOS Frosted Glass Back Button
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: ScaleButton(
              onTap: () {
                if (di.sl.isRegistered<HapticService>()) {
                  di.sl<HapticService>().selection();
                }
                Navigator.of(context).maybePop();
              },
              child: Container(
                width: 38.r,
                height: 38.r,
                decoration: BoxDecoration(
                  color: cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(left: 4.w),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 16.r,
                      color: isDark ? Colors.white : AppColors.slate800,
                    ),
                  ),
                ),
              ),
            ),
          ),

          SizedBox(width: 12.w),

          // Title & Human Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.tr(
                          'arena.stats_title',
                          fallback: '1v1 Word Arena',
                        ),
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : AppColors.slate900,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.indigo500,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          'PVP',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 8.5.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  context.tr('arena.record_subtitle', fallback: 'Arena Record'),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 10.w),

          // Live Coin Pill
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: AppColors.goldSolid.withValues(alpha: 0.40),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VowlCoinIcon(size: 15.sp),
                SizedBox(width: 5.w),
                Text(
                  NumberFormat('#,###').format(coins),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Hero Player Card (Clean Single Surface - No Nested Cards)
// ---------------------------------------------------------------------------

class _ArenaHeroCard extends StatelessWidget {
  final UserEntity user;
  final int totalDuels;
  final int winRatePercent;
  final double winRateRatio;
  final bool isDark;
  final bool isMidnight;

  const _ArenaHeroCard({
    required this.user,
    required this.totalDuels,
    required this.winRatePercent,
    required this.winRateRatio,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final Color gaugeColor =
        winRatePercent >= 50 ? AppColors.emerald500 : AppColors.indigo500;
    final rank = user.duelWins.arenaRank;
    final nextRank = rank.nextRank;
    final rankProgress = rank.progressToNext(user.duelWins);

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? gaugeColor.withValues(alpha: 0.25) : AppColors.slate200);
    final rankTextColor = (!isDark && rank == ArenaRank.champion)
        ? AppColors.goldInk
        : rank.color;

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Cached User Avatar
              UserAvatar(
                photoUrl: user.photoUrl,
                size: 54.r,
                border: Border.all(
                  color: gaugeColor.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),

              SizedBox(width: 14.w),

              // Player Name, Rank Badge & Matches Count
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user.safeDisplayName,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : AppColors.slate900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    ArenaRankBadge(
                      rank: rank,
                      compact: false,
                      isDark: isDark,
                    ),
                    SizedBox(height: 5.h),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.swords,
                          size: 13.r,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo600,
                        ),
                        SizedBox(width: 5.w),
                        Flexible(
                          child: Text(
                            '$totalDuels ${totalDuels == 1 ? context.tr('arena.match_singular', fallback: 'match') : context.tr('arena.match_plural', fallback: 'matches')} ${context.tr('arena.played_suffix', fallback: 'played')}',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.slate600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(width: 10.w),

              // Compact Radial Win Rate Gauge
              _CircularGauge(
                percent: winRatePercent,
                ratio: winRateRatio,
                color: gaugeColor,
                isDark: isDark,
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // Progress bar to next Arena Rank
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      nextRank != null
                          ? '${context.tr('arena.next_rank_prefix', fallback: 'Next:')} ${nextRank.label}'
                          : context.tr(
                              'arena.max_rank_reached',
                              fallback: 'Max Arena Rank Reached',
                            ),
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: rankTextColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    nextRank != null
                        ? '${user.duelWins}/${nextRank.minWins} ${context.tr('arena.wins_suffix', fallback: 'wins')}'
                        : '${user.duelWins} ${context.tr('arena.wins_suffix', fallback: 'wins')}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white60 : AppColors.slate600,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 5.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: LinearProgressIndicator(
                  value: rankProgress,
                  minHeight: 5.h,
                  backgroundColor: rank.color.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(rank.color),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Compact Radial Win Gauge
// ---------------------------------------------------------------------------

class _CircularGauge extends StatelessWidget {
  final int percent;
  final double ratio;
  final Color color;
  final bool isDark;

  const _CircularGauge({
    required this.percent,
    required this.ratio,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58.r,
      height: 58.r,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Track
          SizedBox(
            width: 56.r,
            height: 56.r,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: 5.r,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.slate200,
            ),
          ),

          // Active Arc
          SizedBox(
            width: 56.r,
            height: 56.r,
            child: CircularProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              strokeWidth: 5.r,
              strokeCap: StrokeCap.round,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),

          // Center Text
          Padding(
            padding: EdgeInsets.all(4.r),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : AppColors.slate900,
                      height: 1.0,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    context.tr('arena.win_rate_caps', fallback: 'WIN RATE'),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 6.5.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white60 : AppColors.slate600,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Centered 4-Metric Grid (Athletic Balance)
// ---------------------------------------------------------------------------

class _ArenaMetricsGrid extends StatelessWidget {
  final UserEntity user;
  final int winRatePercent;
  final bool isDark;
  final bool isMidnight;

  const _ArenaMetricsGrid({
    required this.user,
    required this.winRatePercent,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final dailyPlayed = ArenaStatsScreen.calculateDailyDuelsPlayedToday(user);

    return UniformHeightColumn(
      spacing: 10.h,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CenteredMetricTile(
                  key: const ValueKey('arena_metric_tile_wins'),
                  icon: LucideIcons.trophy,
                  label: context.tr('arena.wins_label', fallback: 'Wins'),
                  value: NumberFormat('#,###').format(user.duelWins),
                  subtitle: context.tr(
                    'arena.wins_coin_hint',
                    fallback: '+50 coins each',
                  ),
                  color: AppColors.emerald500,
                  isDark: isDark,
                  isMidnight: isMidnight,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _CenteredMetricTile(
                  key: const ValueKey('arena_metric_tile_losses'),
                  icon: LucideIcons.shieldAlert,
                  label: context.tr('arena.losses_label', fallback: 'Losses'),
                  value: NumberFormat('#,###').format(user.duelLosses),
                  subtitle: context.tr(
                    'arena.losses_coin_hint',
                    fallback: '+10 coins each',
                  ),
                  color: AppColors.rose500,
                  isDark: isDark,
                  isMidnight: isMidnight,
                ),
              ),
            ],
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CenteredMetricTile(
                  key: const ValueKey('arena_metric_tile_win_rate'),
                  icon: LucideIcons.percent,
                  label: context.tr(
                    'arena.win_rate_label',
                    fallback: 'Win Rate',
                  ),
                  value: '$winRatePercent%',
                  subtitle: context.tr(
                    'arena.all_time_label',
                    fallback: 'All time',
                  ),
                  color: AppColors.indigo500,
                  isDark: isDark,
                  isMidnight: isMidnight,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _CenteredMetricTile(
                  key: const ValueKey('arena_metric_tile_played_today'),
                  icon: LucideIcons.flame,
                  label: context.tr(
                    'arena.played_today_label',
                    fallback: 'Played Today',
                  ),
                  value: '$dailyPlayed',
                  subtitle: context.tr(
                    'arena.daily_matches_label',
                    fallback: 'Daily matches',
                  ),
                  color: AppColors.amber500,
                  isDark: isDark,
                  isMidnight: isMidnight,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CenteredMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final bool isDark;
  final bool isMidnight;

  const _CenteredMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.10)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    final readableSubtitleColor = isDark
        ? Colors.white60
        : AppColors.slate600;
    final iconAccent = (!isDark && color == AppColors.amber500)
        ? AppColors.goldInk
        : color;

    return Container(
      padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 12.w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Centered Icon in soft circle
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.16 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18.r, color: iconAccent),
          ),

          SizedBox(height: 8.h),

          // Centered Value
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 24.sp,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : AppColors.slate900,
                letterSpacing: -0.5,
              ),
            ),
          ),

          SizedBox(height: 2.h),

          // Centered Label
          Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white70 : AppColors.slate700,
            ),
          ),

          SizedBox(height: 2.h),

          // Centered Subtitle
          Text(
            subtitle,
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
              color: readableSubtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Coin Summary & Payout Breakdown
// ---------------------------------------------------------------------------

class _ArenaCoinSummaryCard extends StatelessWidget {
  final UserEntity user;
  final int totalDuels;
  final bool isDark;
  final bool isMidnight;

  const _ArenaCoinSummaryCard({
    required this.user,
    required this.totalDuels,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    // 1. All-time career totals based on user's real duel record:
    // 30 coins staked per duel played
    final careerStaked = totalDuels * 30;
    final careerEarned = (user.duelWins * 50) + (user.duelLosses * 10);

    // 2. Incorporate any perfect win bonuses (+60), draw refunds (+30), or stakes from ledger:
    int historyEarned = 0;
    int historyStaked = 0;
    for (final entry in user.coinHistory) {
      final key = entry['titleKey'] as String? ?? '';
      final amt = (entry['amount'] as num?)?.toInt() ?? 0;
      if (key.contains('arena_duel_win') ||
          key.contains('arena_duel_perfect') ||
          key.contains('arena_duel_consolation') ||
          key.contains('arena_duel_refund') ||
          key.contains('arena_duel_draw')) {
        historyEarned += amt;
      } else if (key.contains('arena_duel_stake')) {
        historyStaked += amt.abs();
      }
    }

    final totalEarned = max(careerEarned, historyEarned);
    final totalStaked = max(careerStaked, historyStaked);
    final netCoins = totalEarned - totalStaked;
    final bool isNetPositive = netCoins >= 0;
    final formatter = NumberFormat('#,###');

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.10)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.slate200;

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    VowlCoinIcon(size: 16.r),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        context.tr('arena.coins_title', fallback: 'Arena Coins'),
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.5.h),
                decoration: BoxDecoration(
                  color:
                      (isNetPositive ? AppColors.emerald500 : AppColors.rose500)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  '${isNetPositive ? "+" : "-"}${formatter.format(netCoins.abs())} ${context.tr('arena.net_coins_label', fallback: 'net')}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w900,
                    color: isNetPositive
                        ? (isDark ? AppColors.emerald400 : AppColors.emerald600)
                        : (isDark
                              ? const Color(0xFFFB7185)
                              : AppColors.rose500),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // Two-column Breakdown
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      totalEarned > 0
                          ? '+${formatter.format(totalEarned)} ${context.tr('arena.coins_unit', fallback: 'coins')}'
                          : '0 ${context.tr('arena.coins_unit', fallback: 'coins')}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.emerald400
                            : AppColors.emerald600,
                      ),
                    ),
                    Text(
                      context.tr('arena.coins_won_label', fallback: 'Coins Won'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white60 : AppColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      totalStaked > 0
                          ? '-${formatter.format(totalStaked)} ${context.tr('arena.coins_unit', fallback: 'coins')}'
                          : '0 ${context.tr('arena.coins_unit', fallback: 'coins')}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white70 : AppColors.slate700,
                      ),
                    ),
                    Text(
                      context.tr(
                        'arena.coins_staked_label',
                        fallback: 'Coins Staked',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white60 : AppColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 12.h),
          Divider(height: 1, thickness: 1, color: dividerColor),
          SizedBox(height: 10.h),

          // Clean 3-column Match Stakes & Rewards Guide (no nested card clutter)
          Row(
            children: [
              Expanded(
                child: _EconomyStat(
                  label: context.tr('arena.entry_label', fallback: 'Entry'),
                  value: '30',
                  valueColor: isDark ? Colors.white70 : AppColors.slate700,
                  labelColor: isDark ? Colors.white60 : AppColors.slate600,
                ),
              ),
              Expanded(
                child: _EconomyStat(
                  label: context.tr(
                    'arena.win_perfect_label',
                    fallback: 'Win / Perfect',
                  ),
                  value: '+50 / +60',
                  valueColor: isDark
                      ? AppColors.emerald400
                      : AppColors.emerald600,
                  labelColor: isDark ? Colors.white60 : AppColors.slate600,
                ),
              ),
              Expanded(
                child: _EconomyStat(
                  label: context.tr(
                    'arena.loss_consolation_label',
                    fallback: 'Consolation',
                  ),
                  value: '+10',
                  valueColor: isDark ? AppColors.indigo400 : AppColors.indigo600,
                  labelColor: isDark ? Colors.white60 : AppColors.slate600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EconomyStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  const _EconomyStat({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.sp,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Recent Matches
// ---------------------------------------------------------------------------

class _ArenaRecentMatches extends StatefulWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;

  const _ArenaRecentMatches({
    required this.user,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  State<_ArenaRecentMatches> createState() => _ArenaRecentMatchesState();
}

class _ArenaRecentMatchesState extends State<_ArenaRecentMatches> {
  Future<List<ArenaMatchRecord>>? _recordsFuture;

  @override
  void initState() {
    super.initState();
    _loadRecentRecords();
  }

  @override
  void didUpdateWidget(covariant _ArenaRecentMatches oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id ||
        oldWidget.user.duelWins != widget.user.duelWins ||
        oldWidget.user.duelLosses != widget.user.duelLosses ||
        oldWidget.user.lastDuelDate != widget.user.lastDuelDate ||
        oldWidget.user.coinHistory.length != widget.user.coinHistory.length) {
      _loadRecentRecords();
    }
  }

  void _loadRecentRecords() {
    if (di.sl.isRegistered<ArenaRepository>() && widget.user.id.isNotEmpty) {
      _recordsFuture = di.sl<ArenaRepository>().getMatchHistory(
        userId: widget.user.id,
        limit: 3,
      );
    } else {
      _recordsFuture = null;
    }
  }

  void _openMatchHistory({
    int? initialHighlightIndex,
    String? initialRecordId,
  }) {
    Navigator.of(context, rootNavigator: true)
        .push(
          ArenaMatchHistoryScreen.route(
            user: widget.user,
            initialHighlightIndex: initialHighlightIndex,
            initialRecordId: initialRecordId,
          ),
        )
        .then((_) {
          if (!mounted) return;
          setState(() {
            _loadRecentRecords();
          });
        });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final isDark = widget.isDark;
    final isMidnight = widget.isMidnight;

    final displayHistory = ArenaLedgerHistoryHelper.extractFromUser(
      user,
      limit: 3,
    );

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.10)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                context.tr('arena.recent_matches', fallback: 'Recent Matches'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            TextButton.icon(
              onPressed: () => _openMatchHistory(),
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                LucideIcons.history,
                size: 13.sp,
                color: isDark ? AppColors.indigo400 : AppColors.indigo600,
              ),
              label: Text(
                context.tr('arena.match_history', fallback: 'Match History'),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: 8.h),

        if (_recordsFuture != null)
          FutureBuilder<List<ArenaMatchRecord>>(
            future: _recordsFuture,
            builder: (context, snapshot) {
              final records = snapshot.data;
              if (records != null && records.isNotEmpty) {
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: records.length,
                  separatorBuilder: (_, _) => SizedBox(height: 8.h),
                  itemBuilder: (_, index) => ArenaMatchHistoryTile(
                    record: records[index],
                    isDark: isDark,
                    isMidnight: isMidnight,
                    onHeaderTap: () =>
                        _openMatchHistory(initialRecordId: records[index].id),
                  ),
                );
              }
              return _buildLedgerFallback(
                displayHistory: displayHistory,
                cardBg: cardBg,
                borderColor: borderColor,
                isDark: isDark,
                isMidnight: isMidnight,
              );
            },
          )
        else
          _buildLedgerFallback(
            displayHistory: displayHistory,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            isMidnight: isMidnight,
          ),
      ],
    );
  }

  Widget _buildLedgerFallback({
    required List<ArenaLedgerMatchEntry> displayHistory,
    required Color cardBg,
    required Color borderColor,
    required bool isDark,
    required bool isMidnight,
  }) {
    if (displayHistory.isEmpty) {
      return Container(
        padding: EdgeInsets.all(22.r),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: borderColor, width: 1.0),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(LucideIcons.swords, size: 28.r, color: AppColors.indigo500),
              SizedBox(height: 8.h),
              Text(
                context.tr(
                  'arena.no_matches_title',
                  fallback: 'No arena matches yet',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                context.tr(
                  'arena.no_matches_subtitle',
                  fallback:
                      'Play a 1v1 match to challenge other players and win coins!',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white60 : AppColors.slate600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: displayHistory.length,
      separatorBuilder: (_, _) => SizedBox(height: 6.h),
      itemBuilder: (_, index) => ArenaLedgerMatchCard(
        entry: displayHistory[index],
        isDark: isDark,
        isMidnight: isMidnight,
        onTap: () => _openMatchHistory(initialHighlightIndex: index),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. Floating Bottom Play Dock
// ---------------------------------------------------------------------------

class _PlayArenaDock extends StatefulWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;
  final double bottomInset;

  const _PlayArenaDock({
    required this.user,
    required this.isDark,
    this.isMidnight = false,
    required this.bottomInset,
  });

  @override
  State<_PlayArenaDock> createState() => _PlayArenaDockState();
}

class _PlayArenaDockState extends State<_PlayArenaDock> {
  bool _isCreatingInvite = false;

  Future<void> _handleInvite() async {
    if (_isCreatingInvite) return;
    setState(() => _isCreatingInvite = true);
    try {
      await ArenaRoomActions.createDuelInvite(context, widget.user);
    } finally {
      if (mounted) setState(() => _isCreatingInvite = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMidnight = widget.isMidnight;
    final secondaryBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.slate800.withValues(alpha: 0.92)
              : AppColors.indigo50);
    final secondaryBorder = isMidnight
        ? Colors.white.withValues(alpha: 0.14)
        : (isDark
              ? AppColors.indigo400.withValues(alpha: 0.25)
              : AppColors.indigo500.withValues(alpha: 0.22));
    final secondaryText = isDark ? Colors.white : AppColors.indigo600;
    final secondaryIcon = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final dockSurface = isMidnight
        ? Colors.black
        : (isDark ? AppColors.ultraDeep : Colors.white);
    final dockTopBorder = isMidnight
        ? Colors.white.withValues(alpha: 0.10)
        : (isDark ? AppColors.slate800 : AppColors.slate200);

    return Container(
      padding: EdgeInsets.fromLTRB(
        16.w,
        10.h,
        16.w,
        10.h + widget.bottomInset,
      ),
      decoration: BoxDecoration(
        color: dockSurface,
        border: Border(top: BorderSide(color: dockTopBorder, width: 0.8)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ScaleButton(
                onTap: () =>
                    ArenaRoomActions.startQuickMatch(context, widget.user),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.swords,
                        size: 15.r,
                        color: Colors.white,
                      ),
                      SizedBox(width: 5.w),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            context.tr(
                              'arena.play_duel_cta',
                              fallback: 'Play Arena Duel',
                            ),
                            softWrap: false,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 5.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 5.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VowlCoinIcon(size: 12.r),
                            SizedBox(width: 3.w),
                            Text(
                              '30',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.amber400,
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
            SizedBox(width: 6.w),
            _buildSecondaryDockButton(
              icon: LucideIcons.keyRound,
              label: context.tr('arena.join_short', fallback: 'Join'),
              bgColor: secondaryBg,
              borderColor: secondaryBorder,
              iconColor: secondaryIcon,
              textColor: secondaryText,
              onTap: () =>
                  ArenaRoomActions.showJoinRoomDialog(context, widget.user),
            ),
            SizedBox(width: 6.w),
            _buildSecondaryDockButton(
              icon: LucideIcons.userPlus,
              label: context.tr('arena.invite_short', fallback: 'Invite'),
              bgColor: secondaryBg,
              borderColor: secondaryBorder,
              iconColor: secondaryIcon,
              textColor: secondaryText,
              isLoading: _isCreatingInvite,
              onTap: _isCreatingInvite ? null : _handleInvite,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecondaryDockButton({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    required Color textColor,
    required VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: 54.w),
      child: ScaleButton(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: borderColor),
          ),
          child: isLoading
              ? Center(child: VowlMicroLoader(color: iconColor, size: 15))
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15.r, color: iconColor),
                    SizedBox(height: 2.h),
                    Text(
                      label,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800,
                        color: textColor,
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
// 8. Shimmer Loading Skeleton
// ---------------------------------------------------------------------------

class _ArenaStatsShimmer extends StatelessWidget {
  final bool isDark;
  final bool isMidnight;

  const _ArenaStatsShimmer({required this.isDark, this.isMidnight = false});

  @override
  Widget build(BuildContext context) {
    final baseColor = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.slate800 : AppColors.slate200);
    final highlightColor = isMidnight
        ? const Color(0xFF1F2937)
        : (isDark ? AppColors.slate700 : const Color(0xFFF8FAFC));

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Column(
          children: [
            SizedBox(height: 12.h),
            // Hero card skeleton
            Container(
              height: 86.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22.r),
              ),
            ),
            SizedBox(height: 14.h),
            // 4 tiles skeleton
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 95.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Container(
                    height: 95.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 95.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Container(
                    height: 95.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            // Coin summary skeleton
            Container(
              height: 110.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
