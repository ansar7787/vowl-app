import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_level_header_section.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_level_hero_section.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_level_milestones_section.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_level_perks_section.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_milestone_dialog.dart';

/// Clean-White Swiss Bento Adventure Level hub (`/level-details`).
class AdventureLevelScreen extends StatelessWidget {
  const AdventureLevelScreen({super.key});

  void _onProgressionMessage(BuildContext context, ProgressionState state) {
    final msg = state.message ?? '';
    if (msg.startsWith('progression.milestone_claimed')) {
      final parts = msg.split(':');
      final rewardAmount = parts.length > 1 ? parts[1] : '';
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().success();
      if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().playLevelComplete();
      AdventureMilestoneDialog.show(context, rewardAmount: rewardAmount);
      context.read<ProgressionBloc>().add(const ProgressionClearMessageRequested());
    } else if (msg.isNotEmpty && !msg.startsWith('progression.')) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'adventure.${msg.replaceAll('-', '_')}',
          fallback: msg.replaceAll('-', ' ').toUpperCase(),
        ),
        type: CustomSnackBarType.error,
      );
      context.read<ProgressionBloc>().add(const ProgressionClearMessageRequested());
    }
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

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocListener<ProgressionBloc, ProgressionState>(
        listenWhen: (prev, curr) => prev.message != curr.message && curr.message != null,
        listener: _onProgressionMessage,
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            final user = authState.user;
            return SafeArea(
              bottom: false,
              child: Column(
                children: [
                  AdventureLevelHeaderBar(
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
                                  'adventure.sign_in_prompt',
                                  fallback:
                                      'Sign in to view your level progression and milestones.',
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
                              ),
                            ),
                          )
                        : BlocBuilder<ProgressionBloc, ProgressionState>(
                            buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
                            builder: (context, progState) {
                              final readyBadges = BadgeConstants.badges.where((b) {
                                final lvl = b.minLevel ?? 0;
                                return user.level >= lvl &&
                                    !user.claimedLevelMilestones.contains(lvl);
                              }).toList();

                              return RefreshIndicator(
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
                                        if (readyBadges.isNotEmpty) ...[
                                          AdventurePriorityBountyBanner(
                                            readyBadges: readyBadges,
                                            isClaiming: progState.isLoading,
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                        AdventureLevelHeroSection(user: user),
                                        const SizedBox(height: 14),
                                        AdventureLevelPerksSection(user: user),
                                        const SizedBox(height: 14),
                                        AdventureLevelMilestonesSection(
                                          user: user,
                                          isClaiming: progState.isLoading,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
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
