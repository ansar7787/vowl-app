import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/referral/presentation/bloc/referral_cubit.dart';
import 'package:vowl/features/referral/presentation/bloc/referral_state.dart';
import 'package:vowl/features/referral/presentation/widgets/monthly_cup_tab_view.dart';
import 'package:vowl/features/referral/presentation/widgets/referral_bento_header.dart';
import 'package:vowl/features/referral/presentation/widgets/referral_claim_code_dialog.dart';
import 'package:vowl/features/referral/presentation/widgets/referral_friend_pass_card.dart';
import 'package:vowl/features/referral/presentation/widgets/referral_invite_hero_card.dart';
import 'package:vowl/features/referral/presentation/widgets/referral_metrics_pair.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Clean Swiss Bento Ambassador Hub (`Invite & Earn` + `Monthly Cup`).
class ReferralHubScreen extends StatelessWidget {
  final String? initialInviteCode;
  final int initialTab;

  const ReferralHubScreen({
    super.key,
    this.initialInviteCode,
    this.initialTab = 0,
  });

  static Route<void> route({String? initialInviteCode, int initialTab = 0}) {
    return MaterialPageRoute<void>(
      builder: (_) => ReferralHubScreen(
        initialInviteCode: initialInviteCode,
        initialTab: initialTab,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReferralCubit>(
      create: (_) {
        final cubit = di.sl<ReferralCubit>();
        final user = context.read<AuthBloc>().state.user;
        if (user != null) {
          cubit.init(user);
        }
        return cubit;
      },
      child: _ReferralHubView(
        initialInviteCode: initialInviteCode,
        initialTab: initialTab,
      ),
    );
  }
}

class _ReferralHubView extends StatefulWidget {
  final String? initialInviteCode;
  final int initialTab;

  const _ReferralHubView({this.initialInviteCode, this.initialTab = 0});

  @override
  State<_ReferralHubView> createState() => _ReferralHubViewState();
}

class _ReferralHubViewState extends State<_ReferralHubView> {
  bool _hasTriggeredAutoClaim = false;
  late int _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
  }

  bool _hasUnclaimedPastMonth(UserEntity user) {
    final now = DateTime.now().toUtc();
    final prevYear = now.month == 1 ? now.year - 1 : now.year;
    final prevMonth = now.month == 1 ? 12 : now.month - 1;
    final prevMonthKey = '$prevYear-${prevMonth.toString().padLeft(2, '0')}';
    return user.currentReferralMonthKey == prevMonthKey &&
        user.monthlyReferralsCount > 0 &&
        !user.claimedAmbassadorRewardMonthKeys.contains(prevMonthKey);
  }

  void _checkAutoClaim(UserEntity user) {
    if (_hasTriggeredAutoClaim || widget.initialInviteCode == null || user.hasClaimedReferral) return;
    _hasTriggeredAutoClaim = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showClaimDialog(context, user, initialCode: widget.initialInviteCode);
    });
  }

  void _showClaimDialog(BuildContext context, UserEntity user, {String? initialCode}) {
    final referralCubit = context.read<ReferralCubit>();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => BlocProvider<ReferralCubit>.value(
        value: referralCubit,
        child: BlocConsumer<ReferralCubit, ReferralState>(
          listenWhen: (prev, curr) => curr.claimSuccess != null && curr.claimSuccess != prev.claimSuccess,
          listener: (dialogContext, _) {
            if (Navigator.of(dialogContext).canPop()) Navigator.of(dialogContext).pop();
          },
          builder: (_, state) => ReferralClaimCodeDialog(
            initialCode: initialCode,
            isLoading: state.isClaiming,
            errorMessage: state.claimError,
            onClaim: (code) => referralCubit.claimCode(code, user),
          ),
        ),
      ),
    );
  }

  void _handleSideEffects(BuildContext context, ReferralState state) {
    final claim = state.claimSuccess;
    if (claim != null) {
      context.read<AuthBloc>().add(const AuthRefreshUser());
      CustomSnackBar.show(
        context: context,
        message: claim.message,
        type: claim.isPending ? CustomSnackBarType.info : CustomSnackBarType.success,
      );
    }
    final cup = state.cupRewardClaimResult;
    if (cup != null) {
      if (cup.success) context.read<AuthBloc>().add(const AuthRefreshUser());
      CustomSnackBar.show(
        context: context,
        message: cup.message,
        type: cup.success ? CustomSnackBarType.success : CustomSnackBarType.error,
      );
    }
    final synced = state.syncedAmbassadorRewardCount ?? 0;
    if (synced > 0) {
      context.read<AuthBloc>().add(const AuthRefreshUser());
      CustomSnackBar.show(
        context: context,
        message:
            'Synced +${synced * 100} Coins & $synced Day(s) VIP from friend invites.',
        type: CustomSnackBarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final user = context.watch<AuthBloc>().state.user;

    if (user == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Text(
            'Sign in to access your Ambassador Hub.',
            style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ReferralBentoHeader(
              selectedTab: _selectedTab,
              onSelectTab: (index) => setState(() => _selectedTab = index),
              hasUnclaimedPastMonth: _hasUnclaimedPastMonth(user),
            ),
            Expanded(
              child: BlocConsumer<ReferralCubit, ReferralState>(
                listenWhen: (prev, curr) =>
                    prev.claimSuccess != curr.claimSuccess ||
                    prev.cupRewardClaimResult != curr.cupRewardClaimResult ||
                    prev.syncedAmbassadorRewardCount !=
                        curr.syncedAmbassadorRewardCount,
                listener: _handleSideEffects,
                builder: (context, state) {
                  final rawCode = state.referralCode ?? user.referralCode;
                  final effectiveCode =
                      rawCode != null && rawCode.trim().isNotEmpty
                      ? rawCode.trim().toUpperCase()
                      : null;

                  _checkAutoClaim(user);

                  final myRankIdx = state.ambassadorLeaderboard.indexWhere(
                    (e) => e.userId == user.id,
                  );
                  final myRank = myRankIdx >= 0 ? myRankIdx + 1 : null;

                  return RefreshIndicator(
                    color: AppColors.indigo500,
                    onRefresh: () => context.read<ReferralCubit>().init(user),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      child: _selectedTab == 0
                          ? _buildInviteTab(context, user, state, effectiveCode, myRank)
                          : MonthlyCupTabView(
                              user: user,
                              state: state,
                              myRank: myRank,
                              hasUnclaimedPastMonth: _hasUnclaimedPastMonth(user),
                              onClaimPastMonth: () =>
                                  context.read<ReferralCubit>().claimMonthlyCupReward(user),
                              onInviteTap: () => setState(() => _selectedTab = 0),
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
  }

  Widget _buildInviteTab(
    BuildContext context,
    UserEntity user,
    ReferralState state,
    String? effectiveCode,
    int? myRank,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReferralInviteHeroCard(
          referralCode: effectiveCode,
          hasActivePremium: user.hasActivePremium,
          premiumExpiryDate: user.premiumExpiryDate,
          isCopied: state.copiedToClipboard,
          onCopy: () {
            if (effectiveCode != null) {
              context.read<ReferralCubit>().copyCode(effectiveCode);
            }
          },
          onShare: () {
            if (effectiveCode == null) return;
            ShareCardPreviewModal.show(
              context: context,
              data: ShareCardData.fromReferral(
                userName: user.safeDisplayName,
                userPhotoUrl: user.photoUrl,
                referralCode: effectiveCode,
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        ReferralMetricsPair(
          lifetimeCount: user.totalReferralsCount,
          monthlyCount: user.activeMonthlyReferralsCount,
          currentCupRank: myRank,
          onOpenCup: () => setState(() => _selectedTab = 1),
        ),
        const SizedBox(height: 12),
        ReferralFriendPassCard(
          hasClaimedReferral: user.hasClaimedReferral,
          pendingReferralCode: user.pendingReferralCode,
          referredBy: user.referredBy,
          onEnterCode: () => _showClaimDialog(context, user),
          onPlayLevelOne: () {
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              context.go(AppRouter.homeRoute);
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
      ],
    );
  }
}
