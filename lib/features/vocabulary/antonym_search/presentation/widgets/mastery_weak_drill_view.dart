import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_mastery_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_pair_board_grid.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Active non-punitive mini-board to practice saved missed opposite pairs.
class MasteryWeakDrillView extends StatefulWidget {
  final List<WeakOppositeEntry> entries;
  final AntonymWeakPairVault vault;
  final bool isTileVoiceEnabled;
  final Color primaryColor;
  final VoidCallback onBackToList;
  final VoidCallback onFinished;

  const MasteryWeakDrillView({
    super.key,
    required this.entries,
    required this.vault,
    required this.isTileVoiceEnabled,
    required this.primaryColor,
    required this.onBackToList,
    required this.onFinished,
  });

  @override
  State<MasteryWeakDrillView> createState() => _MasteryWeakDrillViewState();
}

class _MasteryWeakDrillViewState extends State<MasteryWeakDrillView> {
  late final AntonymMasteryController _drillController;
  bool _isCleared = false;

  @override
  void initState() {
    super.initState();
    _drillController = AntonymMasteryController(
      weakPairVault: widget.vault,
      lockOnMismatch: false,
    );
    _drillController.isTileVoiceEnabled.value = widget.isTileVoiceEnabled;

    final batch = widget.entries.take(4).toList();
    if (batch.isNotEmpty) {
      final quest = VocabularyQuest(
        id: 'ANTONYM_WEAK_DRILL',
        type: QuestType.vocabulary,
        subtype: GameSubtype.antonymSearch,
        instruction: 'Match missed pairs',
        difficulty: 1,
        word: batch.first.left,
        correctAnswer: batch.first.right,
        synonyms: batch.map((e) => e.left).toList(),
        antonyms: batch.map((e) => e.right).toList(),
        options: [batch.first.right],
      );
      _drillController.loadQuest(quest, forceReset: true);
    }
  }

  @override
  void dispose() {
    _drillController.dispose();
    super.dispose();
  }

  void _onDrillCleared() {
    if (!mounted) return;
    setState(() => _isCleared = true);
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().success();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playCorrect(comboStep: 3);
    }
  }

  void _onDrillMismatch(String first, String second) {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().error();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playSoftWrong();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isCleared) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: AppColors.emerald500.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.emerald500.withValues(alpha: 0.4),
                width: 1.2,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 40.r,
                  color: AppColors.emerald500,
                ),
                SizedBox(height: 10.h),
                Text(
                  context.tr(
                    'antonym_search_ui.mastery_vault_drill_done',
                    fallback: 'Nice work! All pairs cleared.',
                  ),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          FilledButton(
            onPressed: widget.onFinished,
            style: FilledButton.styleFrom(
              minimumSize: Size(double.infinity, 48.h),
              backgroundColor: widget.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              context.tr(
                'antonym_search_ui.mastery_vault_done_btn',
                fallback: 'Back to game',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(
                  'antonym_search_ui.mastery_vault_drill_hint',
                  fallback: 'Tap each word and its opposite to clear it',
                ),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.slate300 : AppColors.slate700,
                ),
              ),
            ),
            TextButton(
              onPressed: widget.onBackToList,
              child: Text(
                context.tr(
                  'antonym_search_ui.mastery_vault_back_list',
                  fallback: 'Back to list',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: widget.primaryColor,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        ListenableBuilder(
          listenable: Listenable.merge([
            _drillController.boardWords,
            _drillController.boardCues,
            _drillController.selectedWord,
            _drillController.solvedWords,
            _drillController.matchFlashWords,
            _drillController.mismatchFlashWords,
            _drillController.shakeCount,
          ]),
          builder: (context, _) => MasteryPairBoardGrid(
            words: _drillController.boardWords.value,
            wordCues: _drillController.boardCues.value,
            selectedWord: _drillController.selectedWord.value,
            solvedWords: _drillController.solvedWords.value,
            hintWords: const {},
            matchFlashWords: _drillController.matchFlashWords.value,
            mismatchFlashWords: _drillController.mismatchFlashWords.value,
            shakeCount: _drillController.shakeCount.value,
            primaryColor: widget.primaryColor,
            isCompact: true,
            onTapWord: (word) => _drillController.onTileTapped(
              word,
              onBoardCleared: _onDrillCleared,
              onMismatch: _onDrillMismatch,
            ),
          ),
        ),
        ValueListenableBuilder<String?>(
          valueListenable: _drillController.statusBanner,
          builder: (context, banner, _) {
            if (banner == null || banner.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Text(
                banner,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.rose500,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
