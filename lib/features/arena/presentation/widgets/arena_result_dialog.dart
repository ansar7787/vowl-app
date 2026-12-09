import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

class ArenaResultDialog extends StatelessWidget {
  final bool isWinner;
  final bool isDraw;
  final bool isSpeedTieBreak;
  final double speedDiffSeconds;
  final int myScore;
  final int rivalScore;
  final int myCorrectCount;
  final int rivalCorrectCount;
  final int myTotalTimeMs;
  final int rivalTotalTimeMs;
  final String rivalName;
  final String? rivalPhotoUrl;
  final String myName;
  final String? myPhotoUrl;
  final int payoutCoins;
  final String roomCode;
  final bool isAiRival;
  final bool showConfetti;
  final int totalRounds;
  final int myDuelWins;
  final int rivalDuelWins;
  final List<ArenaRoundResult> roundResults;
  final bool isPremium;
  final bool initialAdBonusClaimed;
  final Future<int?> Function()? onWatchBonusAd;
  final VoidCallback onRematch;
  final VoidCallback onClose;

  const ArenaResultDialog({
    super.key,
    required this.isWinner,
    this.isDraw = false,
    this.isSpeedTieBreak = false,
    this.speedDiffSeconds = 0.0,
    required this.myScore,
    required this.rivalScore,
    this.myCorrectCount = 0,
    this.rivalCorrectCount = 0,
    this.myTotalTimeMs = 0,
    this.rivalTotalTimeMs = 0,
    required this.rivalName,
    this.rivalPhotoUrl,
    this.myName = 'You',
    this.myPhotoUrl,
    required this.payoutCoins,
    this.roomCode = '',
    this.isAiRival = false,
    this.showConfetti = true,
    this.totalRounds = 5,
    this.myDuelWins = 0,
    this.rivalDuelWins = 0,
    this.roundResults = const [],
    this.isPremium = false,
    this.initialAdBonusClaimed = false,
    this.onWatchBonusAd,
    required this.onRematch,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppColorTokens>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final canvasColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.canvasDark : AppColors.slate50);
    final surfaceColor = isDark
        ? AppColors.midnightSurface
        : (tokens?.surface ?? Colors.white);
    final borderColor = isDark
        ? AppColors.slate800.withValues(alpha: 0.7)
        : (tokens?.borderSubtle ?? AppColors.slate200.withValues(alpha: 0.7));
    final textPrimary = isDark
        ? Colors.white
        : (tokens?.textPrimary ?? AppColors.slate900);
    final textSecondary = isDark
        ? AppColors.slate400
        : (tokens?.textSecondary ?? AppColors.slate500);
    final cardBg = surfaceColor;

    final statusColor = isSpeedTieBreak
        ? AppColors.amber500
        : (isDraw
              ? AppColors.indigo500
              : (isWinner ? AppColors.emerald500 : AppColors.rose500));

    final centerOutcomeLabel = isDraw
        ? 'Draw'
        : (isWinner ? 'Victory' : 'Defeat');

    final effectiveRounds = totalRounds > 0
        ? totalRounds
        : (roundResults.isNotEmpty ? roundResults.length : 5);
    final netCoins = payoutCoins - 30;

    final dialog = Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screen,
            12.h,
            AppSpacing.screen,
            14.h,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Scrollable Full-Width Result Content (no outer popup box or border clutter)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 0. Clean Open Outcome Header (zero nested box/border)
                            Row(
                              children: [
                                Container(
                                  width: 40.r,
                                  height: 40.r,
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(
                                      alpha: isDark ? 0.20 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      isWinner
                                          ? LucideIcons.trophy
                                          : LucideIcons.swords,
                                      size: 19.sp,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isSpeedTieBreak && isWinner
                                            ? 'Speed Victory'
                                            : centerOutcomeLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 20.sp,
                                          fontWeight: FontWeight.w900,
                                          color: textPrimary,
                                        ),
                                      ),
                                      Text(
                                        isWinner
                                            ? 'You won this 1v1 duel'
                                            : (isDraw
                                                  ? 'All scores tied — entry returned'
                                                  : 'Consolation reward earned'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 12.sp,
                                          fontWeight: FontWeight.w600,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(
                                      alpha: isDark ? 0.18 : 0.10,
                                    ),
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Text(
                                    '$myScore - $rivalScore',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w900,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 14.h),

                            // 1. Head-to-Head Telemetry Card with synchronized row baselines
                            Container(
                              padding: EdgeInsets.symmetric(
                                vertical: 14.h,
                                horizontal: 12.w,
                              ),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(color: borderColor),
                              ),
                              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Table(
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      columnWidths: const {
                        0: FlexColumnWidth(1),
                        1: IntrinsicColumnWidth(),
                        2: FlexColumnWidth(1),
                      },
                      children: [
                        // Row 1: Both avatars aligned on exact horizontal axis + centered match pill
                        TableRow(
                          children: [
                            Center(
                              child: _ResultAvatarBadge(
                                name: myName.isNotEmpty ? myName : 'You',
                                fallbackInitial: 'Y',
                                photoUrl: myPhotoUrl,
                                isColumnWinner: isWinner,
                                isColumnLoser: !isWinner && !isDraw,
                                isAiMascot: false,
                                isDark: isDark,
                                textPrimary: textPrimary,
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6.w),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8.r),
                                  border: Border.all(
                                    color: statusColor.withValues(alpha: 0.30),
                                    width: 0.9,
                                  ),
                                ),
                                child: Text(
                                  isSpeedTieBreak ? 'SPEED' : 'FINAL',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.4,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ),
                            Center(
                              child: _ResultAvatarBadge(
                                name: rivalName.isNotEmpty ? rivalName : 'Rival',
                                fallbackInitial: 'R',
                                photoUrl: rivalPhotoUrl,
                                isColumnWinner: !isWinner && !isDraw,
                                isColumnLoser: isWinner && !isDraw,
                                isAiMascot: isAiRival,
                                isDark: isDark,
                                textPrimary: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        _spacerTableRow(6.h),
                        // Row 2: Player names top-aligned beneath avatars, strictly capped at 2 lines
                        TableRow(
                          children: [
                            TableCell(
                              verticalAlignment: TableCellVerticalAlignment.top,
                              child: Text(
                                myName.isNotEmpty ? myName : 'You',
                                textAlign: TextAlign.center,
                                softWrap: true,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            TableCell(
                              verticalAlignment: TableCellVerticalAlignment.top,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 2.h,
                                ),
                                child: Text(
                                  'VS',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w800,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            TableCell(
                              verticalAlignment: TableCellVerticalAlignment.top,
                              child: Text(
                                rivalName.isNotEmpty ? rivalName : 'Rival',
                                textAlign: TextAlign.center,
                                softWrap: true,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        _spacerTableRow(5.h),
                        // Row 3: Scores locked onto the exact same horizontal baseline
                        TableRow(
                          children: [
                            Text(
                              '$myScore',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 23.sp,
                                fontWeight: FontWeight.w900,
                                color: isWinner
                                    ? AppColors.emerald500
                                    : textPrimary,
                              ),
                            ),
                            const SizedBox.shrink(),
                            Text(
                              '$rivalScore',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 23.sp,
                                fontWeight: FontWeight.w900,
                                color: (!isWinner && !isDraw)
                                    ? AppColors.emerald500
                                    : textPrimary,
                              ),
                            ),
                          ],
                        ),
                        _spacerTableRow(2.h),
                        // Row 4: Accuracy & Time locked onto the exact same baseline
                        TableRow(
                          children: [
                            Text(
                              '$myCorrectCount/$effectiveRounds · ${(myTotalTimeMs / 1000).toStringAsFixed(1)}s',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox.shrink(),
                            Text(
                              '$rivalCorrectCount/$effectiveRounds · ${(rivalTotalTimeMs / 1000).toStringAsFixed(1)}s',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                        _spacerTableRow(5.h),
                        // Row 5: Rank badges aligned across both columns
                        TableRow(
                          children: [
                            Center(
                              child: ArenaRankBadge.fromWins(
                                duelWins: myDuelWins,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox.shrink(),
                            Center(
                              child: ArenaRankBadge.fromWins(
                                duelWins: rivalDuelWins,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (isSpeedTieBreak) ...[
                      SizedBox(height: 10.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amber500.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.zap,
                              size: 12.sp,
                              color: AppColors.amber500,
                            ),
                            SizedBox(width: 5.w),
                            Flexible(
                              child: Text(
                                isWinner
                                    ? 'Won on speed · ${speedDiffSeconds.toStringAsFixed(1)}s faster'
                                    : 'Lost on speed · Opponent ${speedDiffSeconds.toStringAsFixed(1)}s faster',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.amber500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              SizedBox(height: 12.h),

              // 3. Clean Tonal Match Rewards Ledger (no border clutter)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.midnightSurface
                      : AppColors.slate100,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        VowlCoinIcon(size: 15.sp),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'Match rewards',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: (isDraw
                                    ? AppColors.indigo500
                                    : (isWinner
                                          ? AppColors.emerald500
                                          : AppColors.rose500))
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            netCoins > 0
                                ? '+$netCoins coins'
                                : (netCoins == 0
                                      ? '0 coins'
                                      : '$netCoins coins'),
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w800,
                              color: isDraw
                                  ? AppColors.indigo500
                                  : (isWinner
                                        ? AppColors.emerald500
                                        : AppColors.rose500),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Divider(
                      height: 1.h,
                      color: borderColor.withValues(alpha: 0.5),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Entry Fee',
                            maxLines: 2,
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          '30 coins',
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            isWinner ? 'Coins Won' : 'Coins Returned',
                            maxLines: 2,
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          '+$payoutCoins coins',
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w800,
                            color: isWinner
                                ? AppColors.emerald500
                                : (isDark
                                      ? AppColors.amber400
                                      : AppColors.amber600),
                          ),
                        ),
                      ],
                    ),
                    if (isWinner) ...[
                      SizedBox(height: 4.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Win Bonus',
                              maxLines: 2,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            '+5 XP',
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.indigo500,
                            ),
                          ),
                        ],
                      ),
                      if (myCorrectCount >= effectiveRounds) ...[
                        SizedBox(height: 4.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Perfect $effectiveRounds/$effectiveRounds Bonus',
                                maxLines: 2,
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              '+10 coins',
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.amber500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ] else ...[
                      SizedBox(height: 4.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Match XP',
                              maxLines: 2,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            '+0 XP',
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              SizedBox(height: 12.h),

              // 4. Performance Metric 3-Item Strip
              Row(
                children: [
                  _MetricPill(
                    icon: LucideIcons.target,
                    label: 'Accuracy',
                    value:
                        '${((myCorrectCount / effectiveRounds) * 100).round()}%',
                    borderColor: borderColor,
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                  SizedBox(width: 8.w),
                  _MetricPill(
                    icon: LucideIcons.timer,
                    label: 'Total Time',
                    value: '${(myTotalTimeMs / 1000).toStringAsFixed(1)}s',
                    borderColor: borderColor,
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                  SizedBox(width: 8.w),
                  _MetricPill(
                    icon: LucideIcons.zap,
                    label: 'Speed/Q',
                    value:
                        '${(myTotalTimeMs / (effectiveRounds * 1000)).toStringAsFixed(1)}s',
                    borderColor: borderColor,
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                ],
              ),

              if (roundResults.isNotEmpty) ...[
                SizedBox(height: 12.h),
                _RoundBreakdownPanel(
                  roundResults: roundResults,
                  cardBg: cardBg,
                  borderColor: borderColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],

              SizedBox(height: 14.h),

              if (!isPremium && onWatchBonusAd != null) ...[
                _ArenaPostMatchAdButton(
                  bonusCoins: (isWinner || isDraw)
                      ? payoutCoins.clamp(10, 100)
                      : 20,
                  isRecovery: !isWinner && !isDraw,
                  initiallyClaimed: initialAdBonusClaimed,
                  isDark: isDark,
                  onWatchAd: onWatchBonusAd!,
                ),
              ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 10.h),

              // Pinned Bottom Action Controls (Always visible, never scroll off-screen)
              ScaleButton(
                onTap: onRematch,
                child: Container(
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    vertical: 12.h,
                    horizontal: 14.w,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.swords,
                        size: 17.sp,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          'Rematch (30 coins)',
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
                    ],
                  ),
                ),
              ),

              SizedBox(height: 8.h),

              // Secondary Row: Share Card + Back to Arena
              Row(
                children: [
                  Expanded(
                    child: ScaleButton(
                      onTap: () {
                        final code = roomCode.isNotEmpty ? roomCode : 'VOWL';
                        final effectiveRival = rivalName.isNotEmpty
                            ? rivalName
                            : 'Challenger';
                        final shareData = isWinner
                            ? ShareCardData.fromArenaVictory(
                                userName: myName,
                                userPhotoUrl: myPhotoUrl,
                                myScore: myScore,
                                rivalScore: rivalScore,
                                rivalName: effectiveRival,
                                roomCode: code,
                                payoutCoins: payoutCoins,
                                isAiRival: isAiRival,
                              )
                            : (isDraw
                                  ? ShareCardData.fromArenaDraw(
                                      userName: myName,
                                      userPhotoUrl: myPhotoUrl,
                                      myScore: myScore,
                                      rivalScore: rivalScore,
                                      rivalName: effectiveRival,
                                      roomCode: code,
                                      payoutCoins: payoutCoins,
                                      isAiRival: isAiRival,
                                    )
                                  : ShareCardData.fromArenaDefeat(
                                      userName: myName,
                                      userPhotoUrl: myPhotoUrl,
                                      myScore: myScore,
                                      rivalScore: rivalScore,
                                      rivalName: effectiveRival,
                                      roomCode: code,
                                      payoutCoins: payoutCoins,
                                      isAiRival: isAiRival,
                                    ));
                        ShareCardPreviewModal.show(
                          context: context,
                          data: shareData,
                        );
                      },
                      child: Container(
                        constraints: BoxConstraints(minHeight: 42.h),
                        padding: EdgeInsets.symmetric(
                          vertical: 10.h,
                          horizontal: 10.w,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.indigo500.withValues(
                            alpha: isDark ? 0.14 : 0.08,
                          ),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              LucideIcons.share2,
                              size: 14.sp,
                              color: isDark
                                  ? AppColors.indigo400
                                  : AppColors.indigo500,
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'Share',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppColors.indigo400
                                      : AppColors.indigo500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    flex: 2,
                    child: ScaleButton(
                      onTap: onClose,
                      child: Container(
                        constraints: BoxConstraints(minHeight: 42.h),
                        padding: EdgeInsets.symmetric(
                          vertical: 10.h,
                          horizontal: 12.w,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: borderColor, width: 1.0),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? LucideIcons.arrowRight
                                  : LucideIcons.arrowLeft,
                              size: 14.sp,
                              color: textSecondary,
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'Back to Arena',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          ],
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
    );

    final content = (!isWinner || !showConfetti)
        ? dialog
        : Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              dialog,
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(child: GameConfetti(shouldPop: true)),
                ),
              ),
            ],
          );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        onClose();
      },
      child: content,
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color borderColor;
  final Color cardBg;
  final Color textPrimary;
  final Color textSecondary;

  const _MetricPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.borderColor,
    required this.cardBg,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14.sp, color: textSecondary),
            SizedBox(height: 3.h),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w500,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBreakdownPanel extends StatefulWidget {
  final List<ArenaRoundResult> roundResults;
  final Color cardBg;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;

  const _RoundBreakdownPanel({
    required this.roundResults,
    required this.cardBg,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  State<_RoundBreakdownPanel> createState() => _RoundBreakdownPanelState();
}

class _RoundBreakdownPanelState extends State<_RoundBreakdownPanel> {
  int? _selectedRoundIndex;

  List<List<({int index, ArenaRoundResult result})>> _buildBalancedRows(
    List<ArenaRoundResult> items,
  ) {
    final indexed = [
      for (int i = 0; i < items.length; i++) (index: i, result: items[i]),
    ];
    final sizes = switch (indexed.length) {
      0 => const <int>[],
      <= 3 => <int>[indexed.length],
      4 => const <int>[2, 2],
      5 => const <int>[3, 2],
      6 => const <int>[3, 3],
      7 => const <int>[3, 2, 2],
      8 => const <int>[3, 3, 2],
      _ => List<int>.generate(
        (indexed.length / 3).ceil(),
        (row) => (row * 3 + 3 <= indexed.length)
            ? 3
            : (indexed.length - row * 3),
      ),
    };

    final rows = <List<({int index, ArenaRoundResult result})>>[];
    int cursor = 0;
    for (final count in sizes) {
      rows.add(indexed.sublist(cursor, cursor + count));
      cursor += count;
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final selected =
        (_selectedRoundIndex != null &&
            _selectedRoundIndex! >= 0 &&
            _selectedRoundIndex! < widget.roundResults.length)
        ? widget.roundResults[_selectedRoundIndex!]
        : null;
    final hasDetails =
        selected != null &&
        ((selected.prompt?.isNotEmpty ?? false) ||
            (selected.correctAnswer?.isNotEmpty ?? false) ||
            (selected.explanation?.isNotEmpty ?? false));
    final rows = _buildBalancedRows(widget.roundResults);

    return Container(
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: widget.cardBg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: widget.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'arena.round_breakdown',
                    fallback: 'Round breakdown',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: widget.textSecondary,
                  ),
                ),
              ),
              if (widget.roundResults.any(
                (r) =>
                    (r.correctAnswer?.isNotEmpty ?? false) ||
                    (r.explanation?.isNotEmpty ?? false),
              ))
                Text(
                  context.tr(
                    'arena.tap_round_review',
                    fallback: 'Tap any round to review',
                  ),
                  style: TextStyle(
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w600,
                    color: widget.textSecondary,
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = 6.w;
              final maxCols = rows.fold<int>(
                1,
                (prev, row) => row.length > prev ? row.length : prev,
              );
              final cardWidth =
                  ((constraints.maxWidth - gap * (maxCols - 1)) / maxCols)
                      .clamp(60.0, double.infinity);
              final cardHeight = 25.h;

              return Column(
                children: [
                  for (int rowIdx = 0; rowIdx < rows.length; rowIdx++) ...[
                    if (rowIdx > 0) SizedBox(height: 5.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int colIdx = 0;
                            colIdx < rows[rowIdx].length;
                            colIdx++) ...[
                          if (colIdx > 0) SizedBox(width: gap),
                          Builder(
                            builder: (_) {
                              final item = rows[rowIdx][colIdx];
                              final idx = item.index;
                              final r = item.result;
                              final col = r.isCorrect
                                  ? AppColors.emerald500
                                  : AppColors.rose500;
                              final isSelected = _selectedRoundIndex == idx;
                              final shortName =
                                  r.mechanic == ArenaMechanicType.rapidJudge
                                  ? 'Rapid Judge'
                                  : r.mechanic.displayName;
                              final titleText = r.rapidCorrectItems != null
                                  ? '$shortName (${r.rapidCorrectItems}/${r.rapidTotalItems ?? 6})'
                                  : shortName;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedRoundIndex = isSelected
                                        ? null
                                        : idx;
                                  });
                                },
                                child: Container(
                                  width: cardWidth,
                                  height: cardHeight,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 5.w,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: col.withValues(
                                      alpha: isSelected ? 0.24 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(7.r),
                                    border: Border.all(
                                      color: col.withValues(
                                        alpha: isSelected ? 0.90 : 0.35,
                                      ),
                                      width: isSelected ? 1.2 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        r.mechanic.iconData,
                                        size: 10.sp,
                                        color: col,
                                      ),
                                      SizedBox(width: 3.w),
                                      Flexible(
                                        child: Text(
                                          titleText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 8.5.sp,
                                            fontWeight: FontWeight.w700,
                                            color: col,
                                          ),
                                        ),
                                      ),
                                      if (r.rapidCorrectItems == null) ...[
                                        SizedBox(width: 3.w),
                                        Icon(
                                          r.isCorrect
                                              ? LucideIcons.check
                                              : LucideIcons.x,
                                          size: 10.sp,
                                          color: col,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          if (hasDetails) ...[
            SizedBox(height: 8.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: widget.borderColor.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(9.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (selected.prompt?.isNotEmpty ?? false)
                    Text(
                      selected.prompt!,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w600,
                        color: widget.textPrimary,
                      ),
                    ),
                  if (selected.correctAnswer?.isNotEmpty ?? false) ...[
                    SizedBox(height: 2.h),
                    Text(
                      'Answer: ${selected.correctAnswer!}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emerald500,
                      ),
                    ),
                  ],
                  if (selected.explanation?.isNotEmpty ?? false) ...[
                    SizedBox(height: 2.h),
                    Text(
                      selected.explanation!,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: widget.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArenaPostMatchAdButton extends StatefulWidget {
  final int bonusCoins;
  final bool isRecovery;
  final bool initiallyClaimed;
  final bool isDark;
  final Future<int?> Function() onWatchAd;

  const _ArenaPostMatchAdButton({
    required this.bonusCoins,
    required this.isRecovery,
    required this.initiallyClaimed,
    required this.isDark,
    required this.onWatchAd,
  });

  @override
  State<_ArenaPostMatchAdButton> createState() =>
      _ArenaPostMatchAdButtonState();
}

class _ArenaPostMatchAdButtonState extends State<_ArenaPostMatchAdButton> {
  bool _isBusy = false;
  late bool _isClaimed = widget.initiallyClaimed;
  int? _earnedAmount;

  Future<void> _handleTap() async {
    if (_isBusy || _isClaimed) return;
    setState(() => _isBusy = true);
    int? earned;
    try {
      earned = await widget.onWatchAd();
    } catch (_) {
      earned = null;
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      if (earned != null && earned > 0) {
        _isClaimed = true;
        _earnedAmount = earned;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final amount = _earnedAmount ?? widget.bonusCoins;

    if (_isClaimed) {
      return Container(
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 14.w),
        decoration: BoxDecoration(
          color: AppColors.emerald500.withValues(
            alpha: widget.isDark ? 0.16 : 0.10,
          ),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.emerald500.withValues(alpha: 0.45),
            width: 1.1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.checkCircle2,
              size: 17.sp,
              color: widget.isDark
                  ? AppColors.emerald400
                  : AppColors.emerald600,
            ),
            SizedBox(width: 8.w),
            Flexible(
              child: Text(
                'Bonus Claimed (+$amount coins)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: widget.isDark
                      ? AppColors.emerald400
                      : AppColors.emerald600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isRecovery = widget.isRecovery;
    final bgColor = isRecovery
        ? (widget.isDark ? AppColors.midnightNavy : const Color(0xFFFFFBEB))
        : AppColors.emerald600;
    final borderColor = isRecovery
        ? AppColors.amber500.withValues(alpha: widget.isDark ? 0.65 : 0.75)
        : AppColors.emerald600;
    final primaryInk = isRecovery
        ? (widget.isDark ? Colors.white : AppColors.slate900)
        : Colors.white;
    final subInk = isRecovery
        ? (widget.isDark ? AppColors.slate400 : AppColors.slate600)
        : Colors.white.withValues(alpha: 0.85);
    final playIconColor = isRecovery
        ? (widget.isDark ? AppColors.amber400 : AppColors.amber600)
        : Colors.white;
    final badgeBg = isRecovery
        ? AppColors.amber500
        : Colors.white.withValues(alpha: 0.18);
    const badgeInk = Colors.white;
    final title = isRecovery ? 'Get $amount Coins Back' : 'Double Coins';

    return ScaleButton(
      onTap: _isBusy ? null : _handleTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 50.h),
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 14.w),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Row(
          children: [
            if (_isBusy)
              SizedBox(
                width: 18.r,
                height: 18.r,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(playIconColor),
                ),
              )
            else
              Icon(
                Icons.play_circle_filled_rounded,
                size: 22.sp,
                color: playIconColor,
              ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w800,
                      color: primaryInk,
                    ),
                  ),
                  Text(
                    'Watch short video',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                      color: subInk,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(9.r),
              ),
              child: Text(
                '+$amount coins',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w800,
                  color: badgeInk,
                  shadows: isRecovery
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
          ],
        ),
      ),
    );
  }
}

TableRow _spacerTableRow(double height) {
  return TableRow(
    children: [
      SizedBox(height: height),
      const SizedBox.shrink(),
      const SizedBox.shrink(),
    ],
  );
}

class _ResultAvatarBadge extends StatelessWidget {
  final String name;
  final String fallbackInitial;
  final String? photoUrl;
  final bool isColumnWinner;
  final bool isColumnLoser;
  final bool isAiMascot;
  final bool isDark;
  final Color textPrimary;

  const _ResultAvatarBadge({
    required this.name,
    required this.fallbackInitial,
    required this.photoUrl,
    required this.isColumnWinner,
    required this.isColumnLoser,
    required this.isAiMascot,
    required this.isDark,
    required this.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    final avatarBg = isColumnWinner
        ? AppColors.emerald500.withValues(alpha: 0.15)
        : (isColumnLoser
              ? AppColors.rose500.withValues(alpha: 0.12)
              : (isDark ? AppColors.slate800 : AppColors.slate200));
    final avatarWidget = (isAiMascot && !hasPhoto)
        ? Container(
            width: 30.r,
            height: 30.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? AppColors.slate800 : AppColors.slate200,
              border: Border.all(
                color: isColumnWinner
                    ? AppColors.emerald500.withValues(alpha: 0.45)
                    : (isColumnLoser
                          ? AppColors.rose500.withValues(alpha: 0.35)
                          : AppColors.indigo500.withValues(alpha: 0.25)),
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/vowl_logo.webp',
                fit: BoxFit.cover,
              ),
            ),
          )
        : CircleAvatar(
            radius: 15.r,
            backgroundColor: avatarBg,
            backgroundImage: hasPhoto
                ? CachedNetworkImageProvider(photoUrl!)
                : null,
            child: !hasPhoto
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : fallbackInitial,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  )
                : null,
          );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        avatarWidget,
        if (isColumnWinner) ...[
          SizedBox(width: 5.w),
          Icon(LucideIcons.trophy, size: 14.sp, color: AppColors.amber500),
        ],
      ],
    );
  }
}
