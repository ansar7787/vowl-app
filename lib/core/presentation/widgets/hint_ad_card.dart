import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

/// Card that rewards users with a Strategic Hint after watching a rewarded video ad.
///
/// Uses a [ValueNotifier] loading gate to prevent duplicate ad triggers from
/// rapid taps and enforces [RewardLimitService] daily caps.
class HintAdCard extends StatefulWidget {
  final EdgeInsetsGeometry? margin;
  final String? title;
  final String? subtitle;

  const HintAdCard({super.key, this.margin, this.title, this.subtitle});

  @override
  State<HintAdCard> createState() => _HintAdCardState();
}

class _HintAdCardState extends State<HintAdCard> {
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  int _remainingClaims = RewardLimitService.maxClaimsPerDay;
  bool _isLoadingLimits = true;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    try {
      final claims = await RewardLimitService.getRemainingClaims('hints');
      if (!mounted) return;
      setState(() {
        _remainingClaims = claims;
        _isLoadingLimits = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingLimits = false;
      });
    }
  }

  @override
  void dispose() {
    _isLoading.dispose();
    super.dispose();
  }

  Future<void> _showHintAd() async {
    if (_isLoading.value || _isLoadingLimits || _remainingClaims <= 0) return;
    if (!di.sl.isRegistered<AdService>()) return;

    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }

    _isLoading.value = true;
    bool rewardEarned = false;
    final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;

    try {
      di.sl<AdService>().showHintRewardedAd(
        context: context,
        isPremium: isPremium,
        onHintEarned: () {
          rewardEarned = true;
        },
        onDismissed: () async {
          if (mounted) _isLoading.value = false;
          if (!rewardEarned) return;

          try {
            await RewardLimitService.incrementClaimCount('hints');
            if (mounted) await _loadLimits();
          } catch (_) {}

          if (mounted) {
            context.read<EconomyBloc>().add(
              const EconomyPurchaseHintRequested(0, hintAmount: 1),
            );
            CustomSnackBar.show(
              context: context,
              message: context.tr(
                'games.hint_earned_snack',
                fallback: 'Hint Earned! +1 Hint',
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final isPremium = context.watch<AuthBloc>().state.user?.isPremium ?? false;
    if (isPremium) return const SizedBox.shrink();

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final insetBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate50);
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;

    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        margin:
            widget.margin ??
            EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        padding: EdgeInsets.all(18.r),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: isMidnight
                ? Colors.white.withValues(alpha: 0.12)
                : tokens.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            // Leading Icon Badge
            Container(
              width: 44.r,
              height: 44.r,
              decoration: BoxDecoration(
                color: AppColors.goldSolid.withValues(
                  alpha: isDark ? 0.18 : 0.12,
                ),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.goldSolid.withValues(alpha: 0.25),
                ),
              ),
              child: Icon(
                Icons.lightbulb_rounded,
                color: goldInk,
                size: 22.r,
              ),
            ),
            SizedBox(width: 12.w),

            // Title & Daily Remaining Info (never ellipsized unnecessarily)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (widget.title ??
                            context.tr(
                              'games.watch_earn_hints_title',
                              fallback: 'Quick Hint',
                            ))
                        .toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w900,
                      color: goldInk,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    widget.subtitle ??
                        context.tr(
                          'games.one_strategic_hint',
                          fallback: '+1 Free Hint',
                        ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    _remainingClaims <= 0
                        ? context.tr(
                            'games.limit_reached_semantic',
                            fallback: 'Daily limit reached',
                          )
                        : '$_remainingClaims left today',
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
            SizedBox(width: 10.w),

            // Watch CTA
            ValueListenableBuilder<bool>(
              valueListenable: _isLoading,
              builder: (context, loading, child) {
                final isLimitReached = _remainingClaims <= 0;
                final isDisabled = loading || _isLoadingLimits || isLimitReached;

                return Semantics(
                  button: true,
                  enabled: !isDisabled,
                  label: isLimitReached
                      ? context.tr(
                          'games.limit_reached_semantic',
                          fallback: 'Daily limit reached',
                        )
                      : context.tr(
                          'games.hint_semantic_label',
                          fallback: 'Watch ad to earn a hint',
                        ),
                  child: ScaleButton(
                    onTap: isDisabled ? null : _showHintAd,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 11.h,
                      ),
                      constraints: BoxConstraints(minHeight: 44.h),
                      decoration: BoxDecoration(
                        color: isDisabled ? insetBg : AppColors.goldSolid,
                        borderRadius: BorderRadius.circular(14.r),
                        border: isDisabled
                            ? Border.all(color: tokens.borderSubtle)
                            : null,
                      ),
                      child: loading
                          ? VowlButtonSpinner(
                              size: 18.r,
                              color: tokens.textSecondary,
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!isLimitReached) ...[
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 18.r,
                                  ),
                                  SizedBox(width: 4.w),
                                ],
                                Text(
                                  isLimitReached
                                      ? context.tr(
                                          'games.limit_button',
                                          fallback: 'LIMIT',
                                        )
                                      : context.tr(
                                          'games.watch_button',
                                          fallback: 'WATCH',
                                        ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w900,
                                    color: isDisabled
                                        ? tokens.textSecondary
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
