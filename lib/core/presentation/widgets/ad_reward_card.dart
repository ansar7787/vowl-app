import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

/// Card widget that awards 20 Vowl Coins in exchange for watching a
/// rewarded video ad.
///
/// Uses a [ValueNotifier] for local ad-loading state so the parent widget
/// tree is not rebuilt unnecessarily.
class AdRewardCard extends StatefulWidget {
  final EdgeInsetsGeometry? margin;

  const AdRewardCard({super.key, this.margin});

  @override
  State<AdRewardCard> createState() => _AdRewardCardState();
}

class _AdRewardCardState extends State<AdRewardCard> {
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);

  static const int _coinReward = 20;

  int _remainingClaims = RewardLimitService.maxClaimsPerDay;
  bool _isLoadingLimits = true;

  late final ValueNotifier<int> _stateHash = ValueNotifier(0);

  void _updateState() {
    if (mounted) _stateHash.value++;
  }

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    final remaining = await RewardLimitService.getRemainingClaims('coins');
    if (mounted) {
      _remainingClaims = remaining;
      _isLoadingLimits = false;
      _updateState();
    }
  }

  @override
  void dispose() {
    _isLoading.dispose();
    _stateHash.dispose();
    super.dispose();
  }

  Future<void> _showRewardAd() async {
    if (_isLoading.value || _remainingClaims <= 0) return;
    _isLoading.value = true;

    bool rewardEarned = false;
    final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;

    try {
      di.sl<AdService>().showRewardedAd(
        context: context,
        isPremium: isPremium,
        onUserEarnedReward: (reward) {
          rewardEarned = true;
        },
        onDismissed: () async {
          if (mounted) _isLoading.value = false;
          if (!rewardEarned) return;

          await RewardLimitService.incrementClaimCount('coins');
          if (mounted) await _loadLimits();

          if (mounted) {
            context.read<EconomyBloc>().add(
              EconomyAddCoinsRequested(
                _coinReward,
                title: 'coin_history.ad_reward',
                isEarned: true,
              ),
            );

            CustomSnackBar.show(
              context: context,
              message: context.tr(
                'games.coins_reward_earned_snack',
                args: ['$_coinReward'],
                fallback: 'Reward Earned! +$_coinReward Vowl Coins',
              ),
              type: CustomSnackBarType.success,
            );
          }
        },
      );
    } catch (_) {
      if (mounted) _isLoading.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final isPremium = context.watch<AuthBloc>().state.user?.isPremium ?? false;
    if (isPremium) return const SizedBox.shrink();

    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackAction =
        MediaQuery.sizeOf(context).width < 325 || textScale >= 1.55;

    return ValueListenableBuilder<int>(
      valueListenable: _stateHash,
      builder: (context, _, child) {
        final coinLabelRow = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(7.r),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(alpha: isDark ? 0.16 : 0.12),
                shape: BoxShape.circle,
              ),
              child: VowlCoinIcon.stack(size: 18.r),
            ),
            SizedBox(width: 10.w),
            Flexible(
              child: Text(
                context.tr(
                  'games.vowl_coins_amount',
                  args: ['$_coinReward'],
                  fallback: '$_coinReward VOWL COINS',
                ),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ],
        );

        final watchButton = ValueListenableBuilder<bool>(
          valueListenable: _isLoading,
          builder: (context, loading, child) {
            final isDisabled = loading || _isLoadingLimits || _remainingClaims <= 0;
            return Semantics(
              button: true,
              enabled: !loading && _remainingClaims > 0,
              label: context.tr(
                'games.coins_semantic_label',
                args: ['$_coinReward'],
                fallback: 'Watch ad to earn $_coinReward coins',
              ),
              child: VowlTactileButton(
                onTap: isDisabled ? null : _showRewardAd,
                backgroundColor: _remainingClaims <= 0
                    ? AppColors.slate600
                    : AppColors.indigo600,
                lipColor: _remainingClaims <= 0
                    ? AppColors.slate800
                    : const Color(0xFF3730A3),
                borderRadius: 12.r,
                lipThickness: 2.5,
                expandWidth: stackAction,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
                child: loading || _isLoadingLimits
                    ? const VowlButtonSpinner(size: 18, color: Colors.white)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _remainingClaims <= 0
                                ? Icons.lock_clock_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 18.r,
                          ),
                          SizedBox(width: 4.w),
                          Flexible(
                            child: Text(
                              _remainingClaims <= 0
                                  ? 'LIMIT'
                                  : context.tr(
                                      'games.watch_button',
                                      fallback: 'WATCH',
                                    ),
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            );
          },
        );

        return VowlTactileCard(
          margin:
              widget.margin ??
              EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: 12.h,
              ),
          borderRadius: 18.r,
          lipThickness: 2.0,
          backgroundColor: tokens.surface,
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.tr(
                  'games.watch_earn_coins_title',
                  fallback: 'WATCH AND EARN COINS',
                ),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w900,
                  color: indigoInk,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 12.h),
              if (stackAction) ...[
                coinLabelRow,
                SizedBox(height: 12.h),
                watchButton,
              ] else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: coinLabelRow),
                    SizedBox(width: 10.w),
                    watchButton,
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
