import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_daily_xp_chart.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_recent_activities.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_store_section.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_total_xp_card.dart';

/// Clean-White Swiss Bento Adventure XP hub (`/xp-details`).
class AdventureXPScreen extends StatelessWidget {
  const AdventureXPScreen({super.key});

  void _onProgressionMessage(BuildContext context, ProgressionState state) {
    final raw = state.message;
    if (raw == null || raw.isEmpty) return;

    final lower = raw.toLowerCase();
    final isCoinError =
        lower.contains('not enough') || lower.contains('insufficient') || lower.contains('lacking');
    final isMaxShields = lower.contains('max-streak-shields') || lower.contains('max shields');
    final isError = state.lastPurchaseSuccess == false ||
        isCoinError ||
        isMaxShields ||
        lower.contains('failed');

    final String display;
    if (isCoinError) {
      display = context.tr('adventure.insufficient_coins', fallback: 'Insufficient Vowl Coins!');
    } else if (isMaxShields) {
      display = context.tr('streak.max_shields_reached', fallback: 'Maximum Streak Shields already active!');
    } else if (raw == 'progression.double_xp_activated') {
      display = context.tr(raw, fallback: '2x XP activated for 24 hours!');
    } else if (raw == 'progression.permanent_xp_boost_activated') {
      display = context.tr(raw, fallback: 'Golden Scroll (1.1x XP) unlocked!');
    } else if (raw == 'progression.streak_shield_purchased') {
      display = context.tr(raw, fallback: 'Streak Shield added!');
    } else if (raw.startsWith('Exception: ') || raw.startsWith('ServerFailure: ') || isError) {
      if ((raw.startsWith('Exception: ') || raw.startsWith('ServerFailure: ')) &&
          di.sl.isRegistered<AppLogger>()) {
        di.sl<AppLogger>().error('Unhandled ProgressionBloc error', error: raw);
      }
      display = context.tr('adventure.generic_error', fallback: 'Something went wrong. Please try again.');
    } else {
      display = raw.startsWith('progression.')
          ? context.tr('adventure.action_complete', fallback: 'Boost updated!')
          : raw;
    }

    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    CustomSnackBar.show(
      context: context,
      message: display,
      type: isError ? CustomSnackBarType.error : CustomSnackBarType.success,
    );
    context.read<ProgressionBloc>().add(const ProgressionClearMessageRequested());
  }

  void _navigateBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.canPop() ? context.pop() : context.go(AppRouter.profileRoute);
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return BlocListener<ProgressionBloc, ProgressionState>(
      listenWhen: (prev, curr) => curr.message != null && curr.message != prev.message,
      listener: _onProgressionMessage,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final user = state.user;
            return SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _XpHeaderBar(
                    isRtl: isRtl,
                    user: user,
                    onBack: () => _navigateBack(context),
                  ),
                  Expanded(
                    child: user == null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                context.tr(
                                  'adventure.xp_sign_in_prompt',
                                  fallback: 'Sign in to view your XP velocity and power-ups.',
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            color: indigoAccent,
                            onRefresh: () async {
                              context.read<AuthBloc>().add(const AuthRefreshUser());
                              await Future<void>.delayed(const Duration(milliseconds: 300));
                            },
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 680),
                                child: ListView(
                                  physics: const AlwaysScrollableScrollPhysics(
                                    parent: BouncingScrollPhysics(),
                                  ),
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    MediaQuery.paddingOf(context).bottom + 32,
                                  ),
                                  children: [
                                    AdventureTotalXpCard(user: user),
                                    const SizedBox(height: 14),
                                    AdventureDailyXpChart(history: user.dailyXpHistory),
                                    const SizedBox(height: 14),
                                    AdventureStoreSection(user: user),
                                    const SizedBox(height: 14),
                                    AdventureRecentActivities(user: user),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _XpHeaderBar extends StatelessWidget {
  final bool isRtl;
  final UserEntity? user;
  final VoidCallback onBack;

  const _XpHeaderBar({required this.isRtl, required this.user, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goldAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Padding(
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
                onTap: onBack,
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
              context.tr('adventure.screen_title', fallback: 'Adventure XP'),
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
            ),
          ),
          if (user != null)
            Material(
              color: tokens.rewardContainer,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => GoRouter.maybeOf(context)?.push(AppRouter.questCoinsRoute),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                        NumberFormat.decimalPattern().format(user!.coins),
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
        ],
      ),
    );
  }
}
