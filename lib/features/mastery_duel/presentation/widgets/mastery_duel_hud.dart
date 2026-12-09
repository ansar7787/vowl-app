import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// 3-zone Mastery Duel HUD displaying live User Buddy vs Revo avatars & emotions,
/// scores, 3-lives hearts, streak, and isolated 120 FPS timer bar.
class MasteryDuelHud extends StatelessWidget {
  final String botName;
  final int currentRound;
  final int totalRounds;
  final int playerScore;
  final int botScore;
  final int playerLives;
  final int botLives;
  final int playerStreak;
  final bool botAnswered;
  final bool? botWasCorrect;
  final bool playerAnswered;
  final bool? playerWasCorrect;
  final String userBuddyKey;
  final String userBuddyName;
  final String userBuddyEmotion;
  final Map<AccessorySlot, String> userEquipped;
  final OpponentMood opponentMood;
  final Color accentColor;
  final ValueListenable<double> timerProgressListenable;
  final VoidCallback onQuitTap;

  const MasteryDuelHud({
    super.key,
    required this.botName,
    required this.currentRound,
    required this.totalRounds,
    required this.playerScore,
    required this.botScore,
    required this.playerLives,
    required this.botLives,
    required this.playerStreak,
    required this.botAnswered,
    required this.botWasCorrect,
    this.playerAnswered = false,
    this.playerWasCorrect,
    this.userBuddyKey = 'vowl_prime',
    this.userBuddyName = 'Ollie',
    this.userBuddyEmotion = 'thinking',
    this.userEquipped = const {},
    this.opponentMood = OpponentMood.thinking,
    required this.accentColor,
    required this.timerProgressListenable,
    required this.onQuitTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 6.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Zone 1–3 Top Bar: Quit squircle, Round progress + Timer, Streak badge
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Quit duel',
                child: ScaleButton(
                  onTap: onQuitTap,
                  child: Container(
                    width: 44.r,
                    height: 44.r,
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 20.r,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.tr(
                            'mastery_duel.round_progress',
                            args: ['$currentRound', '$totalRounds'],
                            fallback: 'ROUND $currentRound / $totalRounds',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                            color: accentColor,
                          ),
                        ),
                        RepaintBoundary(
                          child: ValueListenableBuilder<double>(
                            valueListenable: timerProgressListenable,
                            builder: (context, progress, _) {
                              final secs = (progress * 10).ceil().clamp(0, 10);
                              final urgent = secs <= 3;
                              return Text(
                                '${secs}s',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w900,
                                  color: urgent
                                      ? AppColors.rose500
                                      : tokens.textSecondary,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 5.h),
                    RepaintBoundary(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6.r),
                        child: SizedBox(
                          height: 7.h,
                          child: ValueListenableBuilder<double>(
                            valueListenable: timerProgressListenable,
                            builder: (context, progress, _) {
                              final barColor = progress < 0.3
                                  ? AppColors.rose500
                                  : accentColor;
                              return LinearProgressIndicator(
                                value: progress,
                                backgroundColor: tokens.borderSubtle,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  barColor,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              AnimatedOpacity(
                duration: VowlMotion.fast,
                opacity: playerStreak >= 2 ? 1.0 : 0.35,
                child: Container(
                  height: 36.h,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  decoration: BoxDecoration(
                    color: playerStreak >= 2
                        ? AppColors.amber500.withValues(
                            alpha: isDark ? 0.24 : 0.14,
                          )
                        : tokens.surface,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: playerStreak >= 2
                          ? AppColors.amber500.withValues(alpha: 0.5)
                          : tokens.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.flame,
                        size: 14.r,
                        color: playerStreak >= 2
                            ? AppColors.amber500
                            : tokens.textTertiary,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        'x$playerStreak',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w900,
                          color: playerStreak >= 2
                              ? AppColors.amber500
                              : tokens.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Live Buddy vs Revo 3-Lives & Score Bar
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DuelistSide(
                    name: userBuddyName,
                    score: playerScore,
                    lives: playerLives,
                    isBot: false,
                    answered: playerAnswered,
                    wasCorrect: playerWasCorrect,
                    accentColor: accentColor,
                    isAlignEnd: false,
                    avatar: AnimatedBuddyMotion(
                      avatarSize: 42.r,
                      kind: !playerAnswered
                          ? BuddyMotionKind.idle
                          : (playerWasCorrect == true
                                ? BuddyMotionKind.celebrate
                                : BuddyMotionKind.droop),
                      child: BuddyAvatar(
                        buddyKey: userBuddyKey,
                        emotion: userBuddyEmotion,
                        equipped: userEquipped,
                        size: 42.r,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 7.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      'VS',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _DuelistSide(
                    name: botName,
                    score: botScore,
                    lives: botLives,
                    isBot: true,
                    answered: botAnswered,
                    wasCorrect: botWasCorrect,
                    accentColor: AppColors.violet500,
                    isAlignEnd: true,
                    avatar: OpponentBuddy(
                      mood: opponentMood,
                      size: 42.r,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DuelistSide extends StatelessWidget {
  final String name;
  final int score;
  final int lives;
  final bool isBot;
  final bool answered;
  final bool? wasCorrect;
  final Color accentColor;
  final bool isAlignEnd;
  final Widget avatar;

  const _DuelistSide({
    required this.name,
    required this.score,
    required this.lives,
    required this.isBot,
    required this.answered,
    required this.wasCorrect,
    required this.accentColor,
    required this.isAlignEnd,
    required this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final align = isAlignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;

    final badgeColor = answered
        ? (wasCorrect == true ? AppColors.emerald500 : AppColors.rose500)
        : accentColor;

    final avatarBox = AnimatedScale(
      scale: answered ? 1.05 : 1.0,
      duration: VowlMotion.fast,
      curve: VowlMotion.bounceCurve,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44.r,
            height: 44.r,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: isDark ? 0.16 : 0.09),
              shape: BoxShape.circle,
              border: Border.all(
                color: badgeColor.withValues(alpha: answered ? 0.65 : 0.25),
                width: answered ? 1.4 : 1.0,
              ),
            ),
            child: avatar,
          ),
          if (answered)
            Positioned(
              right: isAlignEnd ? null : -2.r,
              left: isAlignEnd ? -2.r : null,
              bottom: -2.r,
              child: Container(
                width: 15.r,
                height: 15.r,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  wasCorrect == true
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  size: 14.r,
                  color: wasCorrect == true
                      ? AppColors.emerald500
                      : AppColors.rose500,
                ),
              ),
            )
          else if (isBot)
            Positioned(
              left: -2.r,
              bottom: -2.r,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(6.r),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.40),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  '...',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 8.sp,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: accentColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final infoColumn = Expanded(
      child: Column(
        crossAxisAlignment: align,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: isAlignEnd
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: isAlignEnd
                ? [
                    Text(
                      '$score',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ]
                : [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Text(
                      '$score',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                      ),
                    ),
                  ],
          ),
          SizedBox(height: 4.h),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (idx) {
              final active = idx < lives;
              return Padding(
                padding: EdgeInsets.only(
                  left: isAlignEnd ? 2.w : 0,
                  right: isAlignEnd ? 0 : 2.w,
                ),
                child: Icon(
                  active
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 13.5.r,
                  color: active ? AppColors.rose500 : tokens.textDisabled,
                ),
              );
            }),
          ),
        ],
      ),
    );

    return Row(
      children: isAlignEnd
          ? [infoColumn, SizedBox(width: 7.w), avatarBox]
          : [avatarBox, SizedBox(width: 7.w), infoColumn],
    );
  }
}
