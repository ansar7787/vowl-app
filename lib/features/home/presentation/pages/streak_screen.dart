import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/navigation_helpers.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';
import 'package:vowl/features/home/presentation/widgets/streak_bento_header.dart';
import 'package:vowl/features/home/presentation/widgets/streak_bento_shimmer.dart';
import 'package:vowl/features/home/presentation/widgets/streak_booster_confirm_sheet.dart';
import 'package:vowl/features/home/presentation/widgets/streak_milestones_card.dart';
import 'package:vowl/features/home/presentation/widgets/streak_protection_pair.dart';
import 'package:vowl/features/home/presentation/widgets/streak_pulse_card.dart';
import 'package:vowl/features/home/presentation/widgets/streak_repair_alert.dart';

/// Clean-Slate 2027 Swiss Bento Daily Streak & Habit Protection Hub (`/streak`) (`<= 195` lines).
class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});

  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _haptic({bool success = false, bool error = false}) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      final h = di.sl<HapticService>();
      if (success) {
        h.success();
      } else if (error) {
        h.error();
      } else {
        h.selection();
      }
    } catch (_) {}
  }

  void _onProgressionMessage(BuildContext context, ProgressionState state) {
    final msg = state.message;
    if (msg == null || msg.isEmpty) return;
    if (mounted) setState(() => _isProcessing = false);

    if (msg == 'progression.milestone_claimed') {
      _haptic(success: true);
      CustomSnackBar.show(
        context: context,
        message: context.tr('streak.milestone_claimed_success', fallback: 'Milestone Claimed!'),
        type: CustomSnackBarType.success,
      );
    } else if (msg == 'progression.streak_repaired' ||
        msg == 'progression.streak_shield_purchased' ||
        msg == 'progression.double_xp_activated') {
      _haptic(success: true);
      CustomSnackBar.show(
        context: context,
        message: context.tr('streak.item_activated', fallback: 'Streak Booster Activated!'),
        type: CustomSnackBarType.success,
      );
    } else if (msg.contains('insufficient') || msg.contains('error')) {
      _haptic(error: true);
      CustomSnackBar.show(
        context: context,
        message: context.tr('streak.purchase_failed', fallback: 'Action failed. Please try again.'),
        type: CustomSnackBarType.error,
      );
    }
    context.read<ProgressionBloc>().add(const ProgressionClearMessageRequested());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return PopScope(
      canPop: NavigationHelpers.canPopInRouterOrTest(context),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRouter.homeRoute);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: BlocListener<ProgressionBloc, ProgressionState>(
          listenWhen: (prev, curr) => prev.message != curr.message,
          listener: _onProgressionMessage,
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              if (state.status == AuthStatus.unknown && state.user == null) {
                return const StreakBentoShimmer();
              }
              final user = state.user;
              if (user == null) return const HomeLoadErrorView();

              final bottomClearance = MediaQuery.paddingOf(context).bottom + 24.0;

              return SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    StreakBentoHeader(user: user, onHaptic: _haptic),
                    Expanded(
                      child: RefreshIndicator(
                        color: indigoAccent,
                        backgroundColor: tokens.surface,
                        onRefresh: () async {
                          _haptic();
                          context.read<AuthBloc>().add(const AuthReloadUser());
                          await Future<void>.delayed(const Duration(milliseconds: 350));
                        },
                        child: CustomScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
                              sliver: SliverList.list(
                                children: [
                                  StreakRepairAlert(
                                    user: user,
                                    isBusy: _isProcessing,
                                    onRepair: () {
                                      _haptic();
                                      showStreakBoosterConfirmSheet(
                                        context,
                                        name: context.tr('adventure.streak_repair', fallback: 'Streak Repair'),
                                        description: context.tr(
                                          'streak.repair_restore_prev',
                                          args: ['${user.previousStreak}'],
                                          fallback: 'Restore your ${user.previousStreak}-day streak flame right now.',
                                        ),
                                        cost: UserGameConstants.kStreakRepairCost,
                                        currentCoins: user.coins,
                                        onConfirmBuy: () {
                                          setState(() => _isProcessing = true);
                                          context.read<ProgressionBloc>().add(
                                            const ProgressionRepairStreakRequested(
                                              UserGameConstants.kStreakRepairCost,
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  StreakPulseCard(user: user, onHaptic: _haptic),
                                  const SizedBox(height: 10),
                                  StreakMilestonesCard(user: user, onHaptic: _haptic),
                                  const SizedBox(height: 10),
                                  StreakProtectionPair(
                                    user: user,
                                    isBusy: _isProcessing,
                                    onPurchaseStarted: () => setState(() => _isProcessing = true),
                                    onHaptic: _haptic,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
