import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_mistake_review.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_result_stages.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_reward_banner.dart';

/// Clean Swiss Bento post-duel modal preserving full [MasteryDuelPage]
/// contracts while decomposing 1,113 legacy lines into focused modules.
class MasteryDuelResultDialog extends StatefulWidget {
  final MasteryDuelResult result;
  final MasteryDuelBotProfile botProfile;
  final String userBuddyKey;
  final String userBuddyName;
  final Map<AccessorySlot, String> userEquipped;
  final String gameTitle;
  final Color accentColor;
  final VoidCallback onRematch;
  final VoidCallback onDone;
  final VoidCallback? onRewardedAdWatched;

  const MasteryDuelResultDialog({
    super.key,
    required this.result,
    required this.botProfile,
    this.userBuddyKey = 'vowl_prime',
    this.userBuddyName = 'Ollie',
    this.userEquipped = const {},
    required this.gameTitle,
    required this.accentColor,
    required this.onRematch,
    required this.onDone,
    this.onRewardedAdWatched,
  });

  @override
  State<MasteryDuelResultDialog> createState() =>
      _MasteryDuelResultDialogState();
}

class _MasteryDuelResultDialogState extends State<MasteryDuelResultDialog> {
  static const int _adBonusCoins = 5;

  bool _adLoading = false;
  bool _adClaimedThisMatch = false;
  bool _isOnline = true;
  int _remainingAdClaims = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAdEligibility());
  }

  @override
  void dispose() {
    unawaited(TtsSpeakerButtonWidget.stopAll());
    super.dispose();
  }

  bool _isPremiumUser(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.user?.isPremium ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _loadAdEligibility() async {
    if (!di.sl.isRegistered<AdService>()) return;
    final online = di.sl.isRegistered<NetworkInfo>()
        ? await di.sl<NetworkInfo>().isConnected
        : true;
    final remaining = await RewardLimitService.getRemainingClaims('coins');
    if (!mounted) return;
    setState(() {
      _isOnline = online;
      _remainingAdClaims = remaining;
    });
  }

  void _watchBonusAd() {
    if (_adLoading ||
        _adClaimedThisMatch ||
        !_isOnline ||
        _remainingAdClaims <= 0 ||
        !di.sl.isRegistered<AdService>()) {
      return;
    }
    final isPremium = _isPremiumUser(context);
    if (isPremium) return;

    setState(() => _adLoading = true);
    var rewardEarned = false;

    di.sl<AdService>().showRewardedAd(
      context: context,
      isPremium: isPremium,
      onUserEarnedReward: (_) => rewardEarned = true,
      onDismissed: () async {
        if (!mounted) return;
        if (!rewardEarned) {
          setState(() => _adLoading = false);
          return;
        }
        EconomyBloc? economyBloc;
        try {
          economyBloc = context.read<EconomyBloc>();
          if (economyBloc.state.isLoading) {
            await economyBloc.stream
                .firstWhere((s) => !s.isLoading)
                .timeout(const Duration(seconds: 3));
          }
        } catch (_) {}

        if (!mounted) return;
        await RewardLimitService.incrementClaimCount('coins');
        final remaining = await RewardLimitService.getRemainingClaims('coins');
        if (!mounted) return;

        setState(() {
          _adLoading = false;
          _adClaimedThisMatch = true;
          _remainingAdClaims = remaining;
        });
        widget.onRewardedAdWatched?.call();

        try {
          economyBloc?.add(
            const EconomyAddCoinsRequested(
              _adBonusCoins,
              title: MasteryDuelRepository.adBonusCoinHistoryKey,
              isEarned: true,
            ),
          );
        } catch (_) {}

        CustomSnackBar.show(
          context: context,
          message: context.tr('games.coins_reward_earned_snack', args: ['$_adBonusCoins'], fallback: 'Reward Earned! +$_adBonusCoins Vowl Coins'),
          type: CustomSnackBarType.success,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isPremium = _isPremiumUser(context);
    final result = widget.result;
    final isWin = result.outcome != MasteryDuelOutcome.loss;
    final botName = widget.botProfile.displayName.trim().isNotEmpty ? widget.botProfile.displayName : VowlAssets.opponentDefaultName;
    final heroColor = isWin ? tokens.success : tokens.error;
    final ctaColor = isWin ? widget.accentColor : tokens.error;
    final goldAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final headline = isWin
        ? context.tr('mastery_duel.result_win', fallback: 'You Win!')
        : context.tr('mastery_duel.result_loss_buddy', args: [botName], fallback: '$botName Wins!');
    final subHeadline = isWin && result.isKnockout
        ? context.tr('mastery_duel.ko_opponent_buddy', args: [botName], fallback: '$botName ran out of lives')
        : (!isWin && result.isKnockout)
        ? context.tr('mastery_duel.ko_player', fallback: 'Out of lives')
        : (!isWin ? context.tr('mastery_duel.loss_comeback_sub', args: [botName], fallback: '$botName edged ahead — rematch for +5 coins!') : null);
    final mistakes = result.reviews.where((r) => !r.isCorrect).toList();
    final showAdOption = !isPremium && _isOnline && di.sl.isRegistered<AdService>() && _remainingAdClaims > 0 && !_adClaimedThisMatch;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: mistakes.isEmpty ? constraints.maxHeight : 0),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 8,
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(headline, textAlign: TextAlign.center, style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: heroColor)),
                              if (isWin && result.isNewBest)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: tokens.rewardContainer, borderRadius: BorderRadius.circular(999)),
                                  child: Text(context.tr('mastery_duel.new_best_pill', fallback: 'NEW BEST!'), style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: goldAccent)),
                                ),
                            ],
                          ),
                          if (subHeadline != null) ...[
                            const SizedBox(height: 4),
                            Text(subHeadline, textAlign: TextAlign.center, softWrap: true, style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: tokens.textSecondary)),
                          ],
                          const SizedBox(height: 14),
                          MasteryDuelResultPodium(
                            result: result,
                            userBuddyKey: widget.userBuddyKey,
                            userBuddyName: widget.userBuddyName,
                            userEquipped: widget.userEquipped,
                            botName: botName,
                            isWin: isWin,
                            heroColor: heroColor,
                          ),
                          const SizedBox(height: 10),
                          MasteryDuelRewardBanner(
                            result: result,
                            showAdOption: showAdOption,
                            adLoading: _adLoading,
                            adClaimed: _adClaimedThisMatch,
                            adBonusCoins: _adBonusCoins,
                            onWatchAd: _watchBonusAd,
                          ),
                          if (mistakes.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Icon(LucideIcons.bookOpen, size: 13, color: tokens.textSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  context.tr('mastery_duel.mistake_review_header', args: ['${mistakes.length}'], fallback: 'MISTAKE REVIEW (${mistakes.length})'),
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                    color: tokens.textSecondary,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (int i = 0; i < mistakes.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              MasteryDuelMistakeReviewTile(review: mistakes[i], accentColor: widget.accentColor),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: VowlBentoButton(
                      label: context.tr('mastery_duel.done', fallback: 'Done'),
                      minHeight: 48,
                      backgroundColor: tokens.bentoCompartment,
                      foregroundColor: tokens.textPrimary,
                      borderColor: tokens.border,
                      onTap: widget.onDone,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: VowlBentoButton(
                      label: isWin
                          ? context.tr('mastery_duel.play_again', fallback: 'Play Again')
                          : context.tr('mastery_duel.rematch_btn', fallback: 'Rematch'),
                      minHeight: 48,
                      backgroundColor: ctaColor,
                      foregroundColor: Colors.white,
                      onTap: widget.onRematch,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
