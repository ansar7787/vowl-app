import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_player_cell.dart';

/// Clean Swiss Bento Head-to-Head Scoreboard Card for post-duel results.
class ArenaResultScoreboardCard extends StatelessWidget {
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
  final int effectiveRounds;
  final String myName;
  final String? myPhotoUrl;
  final String rivalName;
  final String? rivalPhotoUrl;
  final bool isAiRival;
  final int myDuelWins;
  final int rivalDuelWins;

  const ArenaResultScoreboardCard({
    super.key,
    required this.isWinner,
    required this.isDraw,
    required this.isSpeedTieBreak,
    required this.speedDiffSeconds,
    required this.myScore,
    required this.rivalScore,
    required this.myCorrectCount,
    required this.rivalCorrectCount,
    required this.myTotalTimeMs,
    required this.rivalTotalTimeMs,
    required this.effectiveRounds,
    required this.myName,
    this.myPhotoUrl,
    required this.rivalName,
    this.rivalPhotoUrl,
    required this.isAiRival,
    required this.myDuelWins,
    required this.rivalDuelWins,
  });

  String _formatSeconds(int ms) => '${(ms / 1000).toStringAsFixed(1)}s';

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final effectiveRival = rivalName.isNotEmpty ? rivalName : 'Challenger';
    final effectiveMe = myName.isNotEmpty ? myName : 'You';

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: FlexColumnWidth(1),
              1: IntrinsicColumnWidth(),
              2: FlexColumnWidth(1),
            },
            children: [
              TableRow(
                children: [
                  Center(
                    child: ArenaResultPlayerAvatar(
                      name: effectiveMe,
                      photoUrl: myPhotoUrl,
                      isGhost: false,
                      accentColor: isWinner ? tokens.success : (isDraw ? brandAccent : tokens.error),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: Text(
                        'VS',
                        style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textSecondary),
                      ),
                    ),
                  ),
                  Center(
                    child: ArenaResultPlayerAvatar(
                      name: effectiveRival,
                      photoUrl: rivalPhotoUrl,
                      isGhost: isAiRival,
                      accentColor: (!isWinner && !isDraw) ? tokens.success : (isDraw ? brandAccent : tokens.textTertiary),
                    ),
                  ),
                ],
              ),
              TableRow(
                children: [
                  ArenaResultPlayerMetaCell(
                    name: effectiveMe,
                    duelWins: myDuelWins,
                    score: myScore,
                    isHighlighted: isWinner,
                    isDark: isDark,
                  ),
                  const SizedBox.shrink(),
                  ArenaResultPlayerMetaCell(
                    name: effectiveRival,
                    duelWins: rivalDuelWins,
                    score: rivalScore,
                    isHighlighted: !isWinner && !isDraw,
                    isDark: isDark,
                  ),
                ],
              ),
            ],
          ),
          if (isSpeedTieBreak) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: tokens.rewardContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: goldAccent.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.zap, size: 14, color: goldAccent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Speed Tiebreaker · ${speedDiffSeconds.toStringAsFixed(1)}s faster',
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: goldAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: ArenaResultStatPairCell(
                      icon: LucideIcons.checkCircle2,
                      label: 'Correct',
                      value: '$myCorrectCount/$effectiveRounds vs $rivalCorrectCount',
                      color: tokens.success,
                    ),
                  ),
                  VerticalDivider(width: 1, color: tokens.divider),
                  Expanded(
                    child: ArenaResultStatPairCell(
                      icon: LucideIcons.clock,
                      label: 'Time',
                      value: '${_formatSeconds(myTotalTimeMs)} vs ${_formatSeconds(rivalTotalTimeMs)}',
                      color: brandAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
