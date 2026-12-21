import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_actions.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_round_strip.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_scoreboard_card.dart';

/// Clean Swiss Bento full-screen 1v1 Arena Post-Match Result dialog preserving
/// exact [ArenaDuelScreen] contracts while replacing 1,636 lines of monolith.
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
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final statusColor = isSpeedTieBreak
        ? goldAccent
        : (isDraw ? brandAccent : (isWinner ? tokens.success : tokens.error));
    final outcomeTitle = isSpeedTieBreak && isWinner
        ? 'Speed Victory'
        : (isDraw ? 'Draw' : (isWinner ? 'Victory' : 'Defeat'));
    final outcomeSubtitle = isWinner
        ? 'You won this 1v1 duel'
        : (isDraw ? 'All scores tied — entry returned' : 'Consolation reward earned');
    final effectiveRounds = totalRounds > 0
        ? totalRounds
        : (roundResults.isNotEmpty ? roundResults.length : 5);
    final netCoins = payoutCoins - 30;

    final page = Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                                child: Icon(isWinner ? LucideIcons.trophy : LucideIcons.swords, size: 19, color: statusColor),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(outcomeTitle, softWrap: true, style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
                                    Text(outcomeSubtitle, softWrap: true, style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  '$myScore - $rivalScore',
                                  style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: statusColor, fontFeatures: const [FontFeature.tabularFigures()]),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          VowlBentoCard(
                            borderRadius: 14,
                            backgroundColor: tokens.bentoCompartment,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const VowlCoinIcon(size: 16),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        '+$payoutCoins Coins (${netCoins >= 0 ? '+$netCoins' : netCoins} net)',
                                        softWrap: true,
                                        style: textTheme.labelLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: tokens.textPrimary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (isWinner)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.brandTint,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '+5 XP',
                                      style: textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w900,
                                        color: brandAccent,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          ArenaResultScoreboardCard(
                            isWinner: isWinner,
                            isDraw: isDraw,
                            isSpeedTieBreak: isSpeedTieBreak,
                            speedDiffSeconds: speedDiffSeconds,
                            myScore: myScore,
                            rivalScore: rivalScore,
                            myCorrectCount: myCorrectCount,
                            rivalCorrectCount: rivalCorrectCount,
                            myTotalTimeMs: myTotalTimeMs,
                            rivalTotalTimeMs: rivalTotalTimeMs,
                            effectiveRounds: effectiveRounds,
                            myName: myName,
                            myPhotoUrl: myPhotoUrl,
                            rivalName: rivalName,
                            rivalPhotoUrl: rivalPhotoUrl,
                            isAiRival: isAiRival,
                            myDuelWins: myDuelWins,
                            rivalDuelWins: rivalDuelWins,
                          ),
                          if (roundResults.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ArenaResultRoundStrip(roundResults: roundResults),
                          ],
                          if (!isPremium && onWatchBonusAd != null) ...[
                            const SizedBox(height: 12),
                            ArenaPostMatchAdButton(
                              bonusCoins: (isWinner || isDraw)
                                  ? payoutCoins.clamp(10, 100)
                                  : 20,
                              isRecovery: !isWinner && !isDraw,
                              initiallyClaimed: initialAdBonusClaimed,
                              onWatchAd: onWatchBonusAd!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ArenaResultActionsDock(
                isWinner: isWinner,
                isDraw: isDraw,
                myName: myName,
                myPhotoUrl: myPhotoUrl,
                myScore: myScore,
                rivalScore: rivalScore,
                rivalName: rivalName,
                roomCode: roomCode,
                payoutCoins: payoutCoins,
                isAiRival: isAiRival,
                onRematch: onRematch,
                onClose: onClose,
              ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: false,
      child: isWinner && showConfetti
          ? Stack(
              children: [
                page,
                const Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(child: GameConfetti(shouldPop: true)),
                  ),
                ),
              ],
            )
          : page,
    );
  }
}
