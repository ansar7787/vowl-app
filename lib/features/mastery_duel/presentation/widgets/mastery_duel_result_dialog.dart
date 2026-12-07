import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';

/// Post-duel modal presenting outcome, coin/badge status, optional free-user
/// rewarded ad bonus, and post-match mistake review with inline translation & TTS.
class MasteryDuelResultDialog extends StatefulWidget {
  final MasteryDuelResult result;
  final MasteryDuelBotProfile botProfile;
  final String playerName;
  final String gameTitle;
  final Color accentColor;
  final VoidCallback onRematch;
  final VoidCallback onDone;
  final VoidCallback? onRewardedAdWatched;

  const MasteryDuelResultDialog({
    super.key,
    required this.result,
    required this.botProfile,
    required this.playerName,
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
        _remainingAdClaims <= 0) {
      return;
    }
    if (!di.sl.isRegistered<AdService>()) return;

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
          message: context.tr(
            'games.coins_reward_earned_snack',
            args: ['$_adBonusCoins'],
            fallback: 'Reward Earned! +$_adBonusCoins Vowl Coins',
          ),
          type: CustomSnackBarType.success,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPremium = _isPremiumUser(context);
    final result = widget.result;

    final isWin = result.outcome == MasteryDuelOutcome.win;
    final isDraw = result.outcome == MasteryDuelOutcome.draw;

    final headline = isWin
        ? context.tr('mastery_duel.result_win', fallback: 'You Win!')
        : (isDraw
              ? context.tr('mastery_duel.result_draw', fallback: 'Tie Match')
              : context.tr(
                  'mastery_duel.result_loss',
                  fallback: 'Computer Wins',
                ));
    final subHeadline = isWin && result.isKnockout
        ? context.tr(
            'mastery_duel.ko_opponent',
            fallback: 'Computer ran out of lives',
          )
        : (!isWin && !isDraw && result.isKnockout)
        ? context.tr('mastery_duel.ko_player', fallback: 'Out of lives')
        : null;

    final heroColor = isWin
        ? AppColors.emerald500
        : (isDraw ? AppColors.amber500 : AppColors.rose500);
    final heroIcon = isWin
        ? LucideIcons.award
        : (isDraw ? LucideIcons.scale : LucideIcons.shieldAlert);

    final mistakes = result.reviews.where((r) => !r.isCorrect).toList();
    final showAdOption =
        !isPremium &&
        _isOnline &&
        di.sl.isRegistered<AdService>() &&
        _remainingAdClaims > 0 &&
        !_adClaimedThisMatch;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(18.w),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(26.r),
              border: Border.all(
                color: heroColor.withValues(alpha: isDark ? 0.45 : 0.35),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64.r,
                  height: 64.r,
                  decoration: BoxDecoration(
                    color: heroColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(heroIcon, color: heroColor, size: 32.r),
                ),
                SizedBox(height: 12.h),
                Text(
                  headline,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: heroColor,
                  ),
                ),
                if (subHeadline != null) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subHeadline,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                SizedBox(height: 4.h),
                Text(
                  widget.gameTitle,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
                SizedBox(height: 16.h),

                // Score & Lives Comparison
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceVariant,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _FinalSideTile(
                          label: widget.playerName,
                          score: result.playerScore,
                          lives: result.playerLives,
                          highlight: isWin,
                          accentColor: widget.accentColor,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 44.h,
                        color: tokens.divider,
                      ),
                      Expanded(
                        child: _FinalSideTile(
                          label: widget.botProfile.displayName,
                          score: result.botScore,
                          lives: result.botLives,
                          highlight: result.outcome == MasteryDuelOutcome.loss,
                          accentColor: AppColors.violet500,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),

                _UnifiedRewardCard(
                  result: result,
                  isDark: isDark,
                  showAdOption: showAdOption,
                  adLoading: _adLoading,
                  adClaimed: _adClaimedThisMatch,
                  adBonusCoins: _adBonusCoins,
                  onWatchAd: _watchBonusAd,
                ),

                if (mistakes.isNotEmpty) ...[
                  SizedBox(height: 16.h),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr(
                        'mastery_duel.mistake_review_header',
                        args: ['${mistakes.length}'],
                        fallback: 'MISTAKE REVIEW (${mistakes.length})',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: 220.h),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: mistakes.length,
                      separatorBuilder: (_, _) => SizedBox(height: 8.h),
                      itemBuilder: (context, idx) => _MistakeReviewTile(
                        review: mistakes[idx],
                        accentColor: widget.accentColor,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 18.h),

                Row(
                  children: [
                    Expanded(
                      child: ScaleButton(
                        onTap: widget.onDone,
                        child: Container(
                          height: 48.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tokens.surfaceVariant,
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Text(
                            context.tr(
                              'mastery_duel.done',
                              fallback: 'Done',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: ScaleButton(
                        onTap: widget.onRematch,
                        child: Container(
                          height: 48.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: widget.accentColor,
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Text(
                            context.tr(
                              'mastery_duel.play_again',
                              fallback: 'Play Again',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w900,
                              color:
                                  ThemeData.estimateBrightnessForColor(
                                        widget.accentColor,
                                      ) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : AppColors.slate900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MistakeReviewTile extends StatefulWidget {
  final MasteryDuelAnswerReview review;
  final Color accentColor;
  final bool isDark;

  const _MistakeReviewTile({
    required this.review,
    required this.accentColor,
    required this.isDark,
  });

  @override
  State<_MistakeReviewTile> createState() => _MistakeReviewTileState();
}

class _MistakeReviewTileState extends State<_MistakeReviewTile> {
  static final RegExp _gapPattern = RegExp(r'_{2,}|\[TARGET\]|\{\{gap\}\}');

  String? _translated;
  String? _translatedLocale;
  bool _showTranslation = false;

  String _resolvedPlainText(MasteryDuelQuestion q) {
    if (_gapPattern.hasMatch(q.prompt)) {
      return q.prompt.replaceAll(_gapPattern, q.correctOption);
    }
    return '${q.prompt} — ${q.correctOption}';
  }

  List<InlineSpan> _buildInlineAnswerSpans(
    MasteryDuelQuestion q,
    TextStyle answerStyle,
  ) {
    final matches = _gapPattern.allMatches(q.prompt).toList();
    if (matches.isEmpty) {
      return [
        TextSpan(text: q.prompt),
        const TextSpan(text: '  •  '),
        TextSpan(text: q.correctOption, style: answerStyle),
      ];
    }

    final spans = <InlineSpan>[];
    int cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: q.prompt.substring(cursor, match.start)));
      }
      spans.add(TextSpan(text: q.correctOption, style: answerStyle));
      cursor = match.end;
    }
    if (cursor < q.prompt.length) {
      spans.add(TextSpan(text: q.prompt.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final m = widget.review;
    final resolvedText = _resolvedPlainText(m.question);
    final sourceText = m.question.explanation.isNotEmpty
        ? '$resolvedText\n${m.question.explanation}'
        : resolvedText;
    final answerColor = widget.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final promptStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 12.5.sp,
      fontWeight: FontWeight.w700,
      height: 1.35,
      color: tokens.textPrimary,
    );
    final answerStyle = promptStyle.copyWith(
      fontWeight: FontWeight.w900,
      color: answerColor,
    );
    final chipPadding = EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h);
    final chipBg = widget.accentColor.withValues(
      alpha: widget.isDark ? 0.18 : 0.10,
    );
    final chipBorder = widget.accentColor.withValues(alpha: 0.30);
    final chipTextStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 11.sp,
      fontWeight: FontWeight.w700,
      color: widget.accentColor,
    );

    return Container(
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: tokens.surfaceVariant,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: promptStyle,
              children: _buildInlineAnswerSpans(m.question, answerStyle),
            ),
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
          ),
          if (m.question.explanation.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(
              m.question.explanation,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                color: tokens.textSecondary,
              ),
            ),
          ],
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MistakeListenChip(
                textToSpeak: _gapPattern.hasMatch(m.question.prompt)
                    ? m.question.prompt.replaceAll(
                        _gapPattern,
                        m.question.correctOption,
                      )
                    : (m.question.ttsText ?? m.question.correctOption),
                accentColor: widget.accentColor,
                backgroundColor: chipBg,
                borderColor: chipBorder,
                padding: chipPadding,
                labelStyle: chipTextStyle,
              ),
              if (_translated == null)
                TranslateButtonWidget(
                  originalText: sourceText,
                  label: context.tr(
                    'mastery_duel.translate',
                    fallback: 'Translate',
                  ),
                  iconSize: 13.r,
                  iconColor: widget.accentColor,
                  backgroundColor: chipBg,
                  borderColor: chipBorder,
                  borderRadius: 8.r,
                  minHeight: 30.h,
                  padding: chipPadding,
                  labelStyle: chipTextStyle,
                  onTranslationComplete: (_) {},
                  onTranslationWithLanguage: (txt, langCode) {
                    if (!mounted) return;
                    setState(() {
                      _translated = txt;
                      _translatedLocale = langCode;
                      _showTranslation = true;
                    });
                  },
                )
              else
                ScaleButton(
                  onTap: () =>
                      setState(() => _showTranslation = !_showTranslation),
                  child: Container(
                    constraints: BoxConstraints(minHeight: 30.h),
                    padding: chipPadding,
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: chipBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.languages,
                          size: 13.r,
                          color: widget.accentColor,
                        ),
                        SizedBox(width: 5.w),
                        Text(
                          _showTranslation
                              ? context.tr(
                                  'mastery_duel.hide_translation',
                                  fallback: 'Hide translation',
                                )
                              : context.tr(
                                  'mastery_duel.show_translation',
                                  fallback: 'Show translation',
                                ),
                          style: chipTextStyle,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (_showTranslation && _translated != null) ...[
            SizedBox(height: 6.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(
                  alpha: widget.isDark ? 0.14 : 0.08,
                ),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _translated!,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  TtsSpeakerButtonWidget(
                    text: _translated!,
                    locale: _translatedLocale,
                    color: widget.accentColor,
                    size: 16.r,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FinalSideTile extends StatelessWidget {
  final String label;
  final int score;
  final int lives;
  final bool highlight;
  final Color accentColor;

  const _FinalSideTile({
    required this.label,
    required this.score,
    required this.lives,
    required this.highlight,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: tokens.textSecondary,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          context.tr(
            'mastery_duel.score_pts',
            args: ['$score'],
            fallback: '$score pts',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 18.sp,
            fontWeight: FontWeight.w900,
            color: highlight ? accentColor : tokens.textPrimary,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          context.tr(
            'mastery_duel.lives_left',
            args: ['$lives'],
            fallback: '$lives ❤️ left',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            color: tokens.textTertiary,
          ),
        ),
      ],
    );
  }
}

class _UnifiedRewardCard extends StatelessWidget {
  final MasteryDuelResult result;
  final bool isDark;
  final bool showAdOption;
  final bool adLoading;
  final bool adClaimed;
  final int adBonusCoins;
  final VoidCallback onWatchAd;

  const _UnifiedRewardCard({
    required this.result,
    required this.isDark,
    required this.showAdOption,
    required this.adLoading,
    required this.adClaimed,
    required this.adBonusCoins,
    required this.onWatchAd,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final coinColor = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final isDoubleWin = result.outcome == MasteryDuelOutcome.win && result.coinsAwarded > 0;
    String text;
    Color color;
    IconData icon;

    if (result.coinsAwarded > 0) {
      text = context.tr(
        'mastery_duel.coins_earned',
        args: ['${result.coinsAwarded}'],
        fallback: '+${result.coinsAwarded} Coins Earned',
      );
      color = coinColor;
      icon = LucideIcons.coins;
    } else if (result.coinsQueued > 0) {
      text = context.tr(
        'mastery_duel.coins_queued',
        args: ['${result.coinsQueued}'],
        fallback: 'Win saved! +${result.coinsQueued} coins will sync online.',
      );
      color = coinColor;
      icon = LucideIcons.coins;
    } else if (result.dailyCapReached) {
      text = context.tr(
        'mastery_duel.daily_cap_reached',
        fallback: 'Daily 5-win coin limit reached. Best score saved.',
      );
      color = AppColors.emerald500;
      icon = LucideIcons.award;
    } else if (result.outcome == MasteryDuelOutcome.loss) {
      text = context.tr(
        'mastery_duel.loss_note',
        fallback: 'No coins lost — try another round.',
      );
      color = tokens.textSecondary;
      icon = LucideIcons.shieldCheck;
    } else {
      text = context.tr(
        'mastery_duel.draw_note',
        fallback: 'Tie match — no coins lost. Win next round for +5 coins.',
      );
      color = coinColor;
      icon = LucideIcons.swords;
    }

    final cardTint = (showAdOption || adClaimed) ? coinColor : color;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: cardTint.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: cardTint.withValues(alpha: isDark ? 0.30 : 0.22),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16.r, color: color),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              if (result.earnedCrown) ...[
                SizedBox(width: 6.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: AppColors.amber500,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    context.tr(
                      'mastery_duel.badge_earned',
                      fallback: 'MASTERED',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (adClaimed) ...[
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 14.r,
                  color: AppColors.emerald500,
                ),
                SizedBox(width: 5.w),
                Text(
                  context.tr(
                    'mastery_duel.ad_bonus_added',
                    args: ['$adBonusCoins'],
                    fallback: '+$adBonusCoins Bonus Coins Added!',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.emerald400 : AppColors.emerald600,
                  ),
                ),
              ],
            ),
          ] else if (showAdOption) ...[
            SizedBox(height: 9.h),
            ScaleButton(
              onTap: adLoading ? null : onWatchAd,
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(minHeight: 38.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isDoubleWin
                      ? AppColors.amber500
                      : coinColor.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(12.r),
                  border: isDoubleWin
                      ? null
                      : Border.all(color: coinColor.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_circle_filled_rounded,
                      size: 16.r,
                      color: isDoubleWin ? Colors.white : coinColor,
                      shadows: isDoubleWin
                          ? const [
                              Shadow(
                                color: AppColors.goldShadow,
                                offset: Offset(0, 1),
                                blurRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        adLoading
                            ? context.tr(
                                'mastery_duel.loading_ad',
                                fallback: 'Loading ad...',
                              )
                            : (isDoubleWin
                                  ? context.tr(
                                      'mastery_duel.ad_double_coins',
                                      args: ['$adBonusCoins'],
                                      fallback:
                                          '2x Bonus (+$adBonusCoins Coins)',
                                    )
                                  : context.tr(
                                      'mastery_duel.ad_earn_coins',
                                      args: ['$adBonusCoins'],
                                      fallback:
                                          'Watch Ad (+$adBonusCoins Coins)',
                                    )),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w900,
                          color: isDoubleWin ? Colors.white : coinColor,
                          shadows: isDoubleWin
                              ? const [
                                  Shadow(
                                    color: AppColors.goldShadow,
                                    offset: Offset(0, 1),
                                    blurRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Icon(
                      LucideIcons.coins,
                      size: 14.r,
                      color: isDoubleWin ? Colors.white : coinColor,
                      shadows: isDoubleWin
                          ? const [
                              Shadow(
                                color: AppColors.goldShadow,
                                offset: Offset(0, 1),
                                blurRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MistakeListenChip extends StatelessWidget {
  final String textToSpeak;
  final Color accentColor;
  final Color backgroundColor;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final TextStyle labelStyle;

  const _MistakeListenChip({
    required this.textToSpeak,
    required this.accentColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.padding,
    required this.labelStyle,
  });

  @override
  Widget build(BuildContext context) {
    final cleanText = textToSpeak.trim();
    if (cleanText.isEmpty) return const SizedBox.shrink();

    return Semantics(
      button: true,
      label: context.tr('mastery_duel.listen', fallback: 'Listen'),
      child: ScaleButton(
        onTap: () {
          unawaited(TtsSpeakerButtonWidget.stopAll());
          if (di.sl.isRegistered<TtsService>()) {
            unawaited(di.sl<TtsService>().speak(cleanText));
          }
        },
        child: Container(
          constraints: BoxConstraints(minHeight: 30.h),
          padding: padding,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.volume_up_rounded, size: 13.r, color: accentColor),
              SizedBox(width: 5.w),
              Text(
                context.tr('mastery_duel.listen', fallback: 'Listen'),
                style: labelStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
