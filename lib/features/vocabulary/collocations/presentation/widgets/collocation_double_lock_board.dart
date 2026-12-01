import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_double_lock_parts.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Arcade "Double-Lock Pair Rush" board for Collocations Mastery.
class CollocationDoubleLockBoard extends StatelessWidget {
  final VocabularyQuest quest;
  final List<CollocationTargetPair> targetPairs;
  final List<String> poolTiles;
  final Set<String> usedTiles;
  final Set<String> eliminatedHintTiles;
  final int activeSentenceIndex;
  final String? selectedFirstTile;
  final bool sentence1Locked;
  final bool sentence2Locked;
  final int comboStreak;
  final int bestStreak;
  final int sessionXpBonus;
  final bool? flashStatus;
  final int shakeCount;
  final String? statusBanner;
  final Color primaryColor;
  final bool isCompact;
  final ValueChanged<String> onTapTile;
  final ValueChanged<int>? onSelectSentence;

  const CollocationDoubleLockBoard({
    super.key,
    required this.quest,
    required this.targetPairs,
    required this.poolTiles,
    required this.usedTiles,
    required this.eliminatedHintTiles,
    required this.activeSentenceIndex,
    required this.selectedFirstTile,
    required this.sentence1Locked,
    required this.sentence2Locked,
    required this.comboStreak,
    this.bestStreak = 0,
    this.sessionXpBonus = 0,
    required this.flashStatus,
    required this.shakeCount,
    required this.statusBanner,
    required this.primaryColor,
    required this.isCompact,
    required this.onTapTile,
    this.onSelectSentence,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final sentence1 = quest.contextSentence ?? '___ ___';
    final sentence2 = quest.usageExample ?? '';
    final pair1 = targetPairs.isNotEmpty ? targetPairs[0] : null;
    final pair2 = targetPairs.length > 1 ? targetPairs[1] : null;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CollocationComboXpHeader(
              emoji: quest.topicEmoji ?? '🏆',
              comboStreak: comboStreak,
              bestStreak: bestStreak,
              sessionXpBonus: sessionXpBonus,
              primaryColor: primaryColor,
              isDark: isDark,
              reduceMotion: reduceMotion,
            ),
            SizedBox(height: isCompact ? 8.h : 12.h),
            GestureDetector(
              onTap: (!sentence1Locked && onSelectSentence != null)
                  ? () => onSelectSentence!(0)
                  : null,
              child: CollocationFusionSentenceCard(
                indexLabel: '1',
                resetKey: quest.id,
                rawSentence: sentence1,
                isActive: activeSentenceIndex == 0,
                isLocked: sentence1Locked,
                lockedPair: pair1?.fullPair ?? '',
                selectedFirstTile: activeSentenceIndex == 0
                    ? selectedFirstTile
                    : null,
                primaryColor: primaryColor,
                isDark: isDark,
              ),
            ),
            if (pair2 != null && sentence2.isNotEmpty) ...[
              SizedBox(height: isCompact ? 8.h : 10.h),
              GestureDetector(
                onTap: (!sentence2Locked && onSelectSentence != null)
                    ? () => onSelectSentence!(1)
                    : null,
                child: CollocationFusionSentenceCard(
                  indexLabel: '2',
                  resetKey: quest.id,
                  rawSentence: sentence2,
                  isActive: activeSentenceIndex == 1,
                  isLocked: sentence2Locked,
                  lockedPair: pair2.fullPair,
                  selectedFirstTile: activeSentenceIndex == 1
                      ? selectedFirstTile
                      : null,
                  primaryColor: primaryColor,
                  isDark: isDark,
                ),
              ),
            ],
            SizedBox(height: isCompact ? 10.h : 14.h),
            Text(
              selectedFirstTile == null
                  ? context.tr(
                      'collocations_ui.mastery_tap_hint',
                      fallback: 'Tap two words that belong together',
                    )
                  : context.tr(
                      'collocations_ui.mastery_selected_hint',
                      args: [selectedFirstTile!],
                      fallback:
                          'Selected "$selectedFirstTile" — tap its partner',
                    ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: selectedFirstTile != null
                    ? primaryColor
                    : (isDark ? AppColors.slate300 : AppColors.slate600),
              ),
            ),
            SizedBox(height: 8.h),
            ShakeableWrapper(
              shakeCount: shakeCount,
              offset: 5,
              duration: const Duration(milliseconds: 240),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth < 340 ? 2 : 3;
                  const spacing = 10.0;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: poolTiles.map((tile) {
                      final lower = tile.toLowerCase();
                      final isUsed = usedTiles.contains(lower);
                      final isHintEliminated = eliminatedHintTiles.contains(
                        lower,
                      );
                      final isSelected =
                          selectedFirstTile?.toLowerCase() == lower;

                      final bg = isUsed
                          ? AppColors.emerald500.withValues(alpha: 0.14)
                          : isSelected
                          ? primaryColor.withValues(alpha: 0.22)
                          : (isDark ? AppColors.slate900 : Colors.white);
                      final border = isUsed
                          ? AppColors.emerald500.withValues(alpha: 0.6)
                          : isSelected
                          ? primaryColor
                          : (isDark ? AppColors.slate700 : AppColors.slate300);

                      return SizedBox(
                        width: tileWidth,
                        child: Opacity(
                          opacity: isHintEliminated
                              ? 0.28
                              : (isUsed ? 0.45 : 1.0),
                          child: Semantics(
                            button: !isUsed && !isHintEliminated,
                            label: 'Word tile $tile',
                            child: ScaleButton(
                              debounceDuration: const Duration(
                                milliseconds: 120,
                              ),
                              onTap: (isUsed || isHintEliminated)
                                  ? null
                                  : () => onTapTile(tile),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                constraints: BoxConstraints(minHeight: 48.h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 10.h,
                                ),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(14.r),
                                  border: Border.all(
                                    color: border,
                                    width: isSelected ? 1.8 : 1.3,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: primaryColor.withValues(
                                              alpha: 0.24,
                                            ),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : (isUsed || isHintEliminated)
                                      ? const []
                                      : [
                                          BoxShadow(
                                            color: border.withValues(
                                              alpha: 0.45,
                                            ),
                                            offset: const Offset(0, 2),
                                            blurRadius: 0,
                                          ),
                                        ],
                                ),
                                child: Center(
                                  child: Text(
                                    tile,
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 15.sp,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      decoration: isHintEliminated
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: isUsed
                                          ? AppColors.emerald500
                                          : isSelected
                                          ? (isDark
                                                ? Colors.white
                                                : primaryColor)
                                          : (isDark
                                                ? Colors.white
                                                : AppColors.slate900),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
            if (statusBanner != null && statusBanner!.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: isDark ? 0.16 : 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  statusBanner!,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? Colors.amber.shade200
                        : Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ],
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: flashStatus == null ? 0.0 : 0.22,
              duration: const Duration(milliseconds: 120),
              child: Container(
                decoration: BoxDecoration(
                  color: flashStatus == true
                      ? AppColors.emerald500
                      : (flashStatus == false
                            ? AppColors.rose500
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(18.r),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
