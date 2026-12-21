import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/presentation/pages/arena_match_history_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_play_dock.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_record_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_recent_matches_section.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean Swiss Bento 1v1 Word Arena Hub (`/arena`): flat header with Coins +
/// History shortcuts, unified Rank/Record Bento, Recent Matches, and Play Dock.
class ArenaStatsScreen extends StatelessWidget {
  final UserEntity user;
  final bool isLoading;

  const ArenaStatsScreen({super.key, required this.user, this.isLoading = false});

  /// Computes how many 1v1 Arena matches [user] played today from [coinHistory]
  /// with calendar-day verification of [lastDuelDate].
  static int calculateDailyDuelsPlayedToday(UserEntity user) {
    final now = DateTime.now();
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
        final dt = rawDate is DateTime
            ? rawDate
            : (rawDate is String ? DateTime.parse(rawDate) : (rawDate as dynamic).toDate() as DateTime);
        final localDt = dt.toLocal();
        if (localDt.year == now.year && localDt.month == now.month && localDt.day == now.day) {
          matchesTodayFromHistory++;
        }
      } catch (_) {}
    }
    if (matchesTodayFromHistory > 0) return matchesTodayFromHistory;

    final lastDuel = user.lastDuelDate?.toLocal();
    if (lastDuel != null) {
      if (lastDuel.year != now.year || lastDuel.month != now.month || lastDuel.day != now.day) return 0;
    }
    if (user.coinHistory.isNotEmpty && lastDuel == null) return 0;

    if (user.dailyDuelsPlayedToday > 0) {
      final totalDuels = user.duelWins + user.duelLosses;
      if (totalDuels > 0 && user.dailyDuelsPlayedToday > totalDuels) return 1;
      return user.dailyDuelsPlayedToday;
    }
    return 0;
  }

  static Route<void> route({required UserEntity user}) {
    return MaterialPageRoute<void>(builder: (_) => ArenaStatsScreen(user: user));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isMidnight = AppTheme.isMidnight(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (prev, curr) => prev.user != curr.user,
      builder: (context, authState) {
        final liveUser = authState.user ?? user;
        final totalDuels = liveUser.duelWins + liveUser.duelLosses;
        final winRatePercent = totalDuels > 0 ? ((liveUser.duelWins / totalDuels) * 100).round() : 0;
        final dailyPlayed = calculateDailyDuelsPlayedToday(liveUser);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: context.tr('common.back', fallback: 'Back'),
                        child: Material(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              final router = GoRouter.maybeOf(context);
                              if (router != null) {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRouter.homeRoute);
                                }
                              } else {
                                Navigator.of(context).maybePop();
                              }
                            },
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: tokens.border),
                              ),
                              child: Icon(
                                isRtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                                size: 16,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.tr('arena.stats_title', fallback: '1v1 Word Arena'),
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                        ),
                      ),
                      Material(
                        color: tokens.rewardContainer,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => GoRouter.maybeOf(context)?.push(AppRouter.questCoinsRoute),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: goldAccent.withValues(alpha: 0.35)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const VowlCoinIcon(size: 14),
                                const SizedBox(width: 5),
                                Text(
                                  NumberFormat.decimalPattern().format(liveUser.coins),
                                  style: textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: tokens.textPrimary,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: context.tr('arena.match_history', fallback: 'Match History'),
                        child: Material(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => Navigator.of(context, rootNavigator: true).push(
                              ArenaMatchHistoryScreen.route(user: liveUser),
                            ),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: tokens.border),
                              ),
                              child: Icon(LucideIcons.history, size: 17, color: tokens.textPrimary),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: isLoading
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Container(
                                height: 150,
                                decoration: BoxDecoration(
                                  color: tokens.bentoCompartment,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: tokens.borderSubtle),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                height: 110,
                                decoration: BoxDecoration(
                                  color: tokens.bentoCompartment,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: tokens.borderSubtle),
                                ),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ArenaRankRecordCard(
                                user: liveUser,
                                totalDuels: totalDuels,
                                winRatePercent: winRatePercent,
                                dailyPlayed: dailyPlayed,
                              ),
                              const SizedBox(height: 14),
                              ArenaRecentMatches(user: liveUser, isDark: isDark, isMidnight: isMidnight),
                            ],
                          ),
                        ),
                ),
                ArenaPlayDock(user: liveUser, isDark: isDark, isMidnight: isMidnight, bottomInset: bottomInset),
              ],
            ),
          ),
        );
      },
    );
  }
}
