import 'package:flutter/foundation.dart';
import 'package:vowl/features/referral/domain/entities/referral_info.dart';

@immutable
class ReferralState {
  final bool isLoading;
  final String? referralCode;
  final List<AmbassadorLeaderboardItem> ambassadorLeaderboard;
  final bool isClaiming;
  final String? claimError;
  final ReferralClaimResult? claimSuccess;
  final AmbassadorRewardClaimResult? cupRewardClaimResult;
  final bool isClaimingCupReward;
  final int lifetimeReferrals;
  final int monthlyReferrals;
  final bool copiedToClipboard;
  final int? syncedAmbassadorRewardCount;

  const ReferralState({
    this.isLoading = false,
    this.referralCode,
    this.ambassadorLeaderboard = const [],
    this.isClaiming = false,
    this.claimError,
    this.claimSuccess,
    this.cupRewardClaimResult,
    this.isClaimingCupReward = false,
    this.lifetimeReferrals = 0,
    this.monthlyReferrals = 0,
    this.copiedToClipboard = false,
    this.syncedAmbassadorRewardCount,
  });

  static const Object _unset = Object();

  ReferralState copyWith({
    bool? isLoading,
    String? referralCode,
    List<AmbassadorLeaderboardItem>? ambassadorLeaderboard,
    bool? isClaiming,
    Object? claimError = _unset,
    Object? claimSuccess = _unset,
    Object? cupRewardClaimResult = _unset,
    bool? isClaimingCupReward,
    int? lifetimeReferrals,
    int? monthlyReferrals,
    bool? copiedToClipboard,
    Object? syncedAmbassadorRewardCount = _unset,
  }) {
    return ReferralState(
      isLoading: isLoading ?? this.isLoading,
      referralCode: referralCode ?? this.referralCode,
      ambassadorLeaderboard:
          ambassadorLeaderboard ?? this.ambassadorLeaderboard,
      isClaiming: isClaiming ?? this.isClaiming,
      claimError: claimError == _unset
          ? this.claimError
          : claimError as String?,
      claimSuccess: claimSuccess == _unset
          ? this.claimSuccess
          : claimSuccess as ReferralClaimResult?,
      cupRewardClaimResult: cupRewardClaimResult == _unset
          ? this.cupRewardClaimResult
          : cupRewardClaimResult as AmbassadorRewardClaimResult?,
      isClaimingCupReward: isClaimingCupReward ?? this.isClaimingCupReward,
      lifetimeReferrals: lifetimeReferrals ?? this.lifetimeReferrals,
      monthlyReferrals: monthlyReferrals ?? this.monthlyReferrals,
      copiedToClipboard: copiedToClipboard ?? this.copiedToClipboard,
      syncedAmbassadorRewardCount: syncedAmbassadorRewardCount == _unset
          ? this.syncedAmbassadorRewardCount
          : syncedAmbassadorRewardCount as int?,
    );
  }
}
