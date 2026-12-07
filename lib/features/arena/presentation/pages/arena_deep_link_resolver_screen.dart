import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_matching_loader.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Transparent deep link landing screen for resolving and entering 1v1 duel invites.
class ArenaDeepLinkResolverScreen extends StatefulWidget {
  final String roomCode;

  const ArenaDeepLinkResolverScreen({super.key, required this.roomCode});

  @override
  State<ArenaDeepLinkResolverScreen> createState() =>
      _ArenaDeepLinkResolverScreenState();
}

class _ArenaDeepLinkResolverScreenState
    extends State<ArenaDeepLinkResolverScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  bool _isCoinRefuelNeeded = false;
  bool _isAuthNeeded = false;
  bool _isRefuelBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resolveAndJoin();
    });
  }

  Future<void> _resolveAndJoin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isCoinRefuelNeeded = false;
      _isAuthNeeded = false;
    });

    final authState = context.read<AuthBloc>().state;
    final user = authState.user;

    if (authState.status != AuthStatus.authenticated || user == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isAuthNeeded = true;
          _errorMessage =
              'Please sign in or create an account to accept this 1v1 duel.';
        });
      }
      return;
    }

    if (di.sl.isRegistered<NetworkInfo>()) {
      final isOnline = await di.sl<NetworkInfo>().hasRealConnection;
      if (!isOnline) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage =
                'An active internet connection is required to join an Arena Duel. Please check your connection and try again.';
          });
        }
        return;
      }
    }

    if (user.coins < 30) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isCoinRefuelNeeded = true;
          _errorMessage = null;
        });
      }
      return;
    }

    try {
      final repo = di.sl<ArenaRepository>();
      final session = await repo.joinRoom(
        roomCode: widget.roomCode.trim().toUpperCase(),
        currentUser: user,
      );

      if (mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushReplacement(ArenaDuelScreen.route(session: session));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  Future<void> _watchAdForRefuel() async {
    if (_isRefuelBusy) return;
    final authState = context.read<AuthBloc>().state;
    final user = authState.user;
    if (user == null) return;

    _isRefuelBusy = true;
    try {
      if (user.isPremium) {
        await _creditDeepLinkRefuel(
          title: 'VIP Arena Refuel',
          successMessage: '+30 VIP coins added! Joining match...',
        );
        return;
      }

      if (!di.sl.isRegistered<AdService>()) return;
      final adService = di.sl<AdService>();
      final completer = Completer<void>();
      var rewardEarned = false;

      try {
        await adService.showRewardedAd(
          context: context,
          isPremium: user.isPremium,
          onUserEarnedReward: (_) {
            rewardEarned = true;
          },
          onDismissed: () async {
            if (rewardEarned) {
              await _creditDeepLinkRefuel(
                title: 'Arena Duel Refuel',
                successMessage: '+30 Coins added! Entering the duel...',
              );
            }
            if (!completer.isCompleted) completer.complete();
          },
        );
      } catch (e) {
        debugPrint('[ArenaDeepLinkResolverScreen] Rewarded ad error: $e');
        if (!completer.isCompleted) completer.complete();
      }

      await completer.future;
    } finally {
      _isRefuelBusy = false;
    }
  }

  Future<void> _creditDeepLinkRefuel({
    required String title,
    required String successMessage,
  }) async {
    try {
      if (di.sl.isRegistered<UpdateUserCoins>()) {
        final res = await di.sl<UpdateUserCoins>()(
          UpdateUserCoinsParams(
            amountChange: 30,
            title: title,
            isEarned: true,
          ),
        );
        final succeeded = res.fold((_) => false, (_) => true);
        if (!succeeded) {
          if (mounted) {
            CustomSnackBar.show(
              context: context,
              message: 'Could not add coins. Please try again.',
              type: CustomSnackBarType.error,
            );
          }
          return;
        }
      }
      if (!mounted) return;
      try {
        final authBloc = context.read<AuthBloc>();
        authBloc.add(AuthCoinsAwardedOptimistic(amount: 30, titleKey: title));
        authBloc.add(const AuthRefreshUser());
      } catch (_) {}
      CustomSnackBar.show(
        context: context,
        message: successMessage,
        type: CustomSnackBarType.success,
      );
      _resolveAndJoin();
    } catch (e) {
      debugPrint('[ArenaDeepLinkResolverScreen] Refuel reward error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final bgColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate50);
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightSurface : Colors.white);
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate600;
    final borderColor = isDark
        ? AppColors.indigo500.withValues(alpha: 0.22)
        : AppColors.indigo500.withValues(alpha: 0.16);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: ArenaMatchingLoader(
            roomCode: widget.roomCode.toUpperCase(),
            customMessage: 'Connecting to 1v1 duel room...',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.spacious),
            child: Container(
              padding: EdgeInsets.all(AppSpacing.cardSpacious),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(color: borderColor, width: 1.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.indigo500.withValues(
                      alpha: isDark ? 0.10 : 0.05,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68.r,
                    height: 68.r,
                    decoration: BoxDecoration(
                      color: _isCoinRefuelNeeded
                          ? AppColors.amber500
                          : (_errorMessage != null
                                ? AppColors.rose500
                                : AppColors.indigo500),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _isCoinRefuelNeeded
                          ? VowlCoinIcon.stack(size: 32.sp, showShadow: true)
                          : Icon(
                              _errorMessage != null
                                  ? LucideIcons.alertCircle
                                  : LucideIcons.swords,
                              size: 30.sp,
                              color: Colors.white,
                            ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    _isCoinRefuelNeeded
                        ? 'Not Enough Coins'
                        : (_errorMessage != null
                              ? 'Match Unavailable'
                              : 'Match Ready'),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.ultraDeep : AppColors.indigo50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: AppColors.indigo500.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      'Room code: ${widget.roomCode.toUpperCase()}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: isDark ? Colors.white : AppColors.indigo600,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  if (_isCoinRefuelNeeded) ...[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate900 : AppColors.slate50,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Your Balance',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  '${context.watch<AuthBloc>().state.user?.coins ?? 0} coins',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? AppColors.amber400
                                        : AppColors.amber600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1.w,
                            height: 26.h,
                            color: borderColor,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Match Entry',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  '30 coins',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      context.watch<AuthBloc>().state.user?.isPremium == true
                          ? 'Add 30 coins right away to enter this 1v1 match.'
                          : 'Watch a short video ad to get 30 coins and join.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: 18.h),
                    Builder(
                      builder: (context) {
                        final isVip =
                            context.watch<AuthBloc>().state.user?.isPremium ==
                            true;
                        return ScaleButton(
                          onTap: _watchAdForRefuel,
                          child: Container(
                            constraints: BoxConstraints(minHeight: 48.h),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 10.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.indigo500,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isVip
                                      ? LucideIcons.zap
                                      : Icons.play_circle_filled_rounded,
                                  size: 20.sp,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Text(
                                    isVip
                                        ? 'Instant Coin Refill'
                                        : 'Watch Video Ad',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 9.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Text(
                                    '+30 coins',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 10.h),
                    ScaleButton(
                      onTap: () => context.go(AppRouter.homeRoute),
                      child: Container(
                        height: 36.h,
                        alignment: Alignment.center,
                        child: Text(
                          'Go Home',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ] else if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        color: textSecondary,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 24.h),

                    if (_isAuthNeeded) ...[
                      ElevatedButton(
                        onPressed: () => context.go(AppRouter.loginRoute),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.indigo500,
                          foregroundColor: Colors.white,
                          minimumSize: Size(double.infinity, 44.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          elevation: 0,
                        ),
                        child: const Text('Sign In to Join Duel'),
                      ),
                      SizedBox(height: 10.h),
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => context.go(AppRouter.homeRoute),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textPrimary,
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: const Text('Go Home'),
                          ),
                        ),
                        if (!_isAuthNeeded) ...[
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _resolveAndJoin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.indigo500,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(vertical: 12.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: const Text('Retry'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
