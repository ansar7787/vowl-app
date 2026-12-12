import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_prompt_audio_card.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_reusable_keypad.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_speed_combo_bar.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_word_slots.dart';

/// Presentational Mastery game board connecting [SpeedSpellingMasteryController]
/// notifiers, hardware keyboard support, timer bar, audio card, slots, and pad.
class MasteryGameBoard extends StatelessWidget {
  final ScrollController scrollController;
  final AnimationController timerController;
  final Duration activeDuration;
  final SpeedSpellingMasteryController controller;
  final EliteMasteryLoaded state;
  final int level;
  final bool isDark;
  final bool isAnswered;
  final bool? isCorrect;
  final ThemeResult theme;
  final KeyEventResult Function(KeyEvent) onHardwareKey;
  final void Function(EliteMasteryQuest quest, String letter) onKeyTap;

  const MasteryGameBoard({
    super.key,
    required this.scrollController,
    required this.timerController,
    required this.activeDuration,
    required this.controller,
    required this.state,
    required this.level,
    required this.isDark,
    required this.isAnswered,
    required this.isCorrect,
    required this.theme,
    required this.onHardwareKey,
    required this.onKeyTap,
  });

  @override
  Widget build(BuildContext context) {
    final quest = state.currentQuest;
    final spokenText = quest.textToSpeak ?? quest.word ?? '';

    return Focus(
      onKeyEvent: (_, event) => onHardwareKey(event),
      child: PhaseScrollbar(
        controller: scrollController,
        category: 'elite_mastery',
        child: CustomScrollView(
          key: const Key('speed_spelling_scroll_view'),
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Top clearance for ElitePeekingMascot positioned at top: 4.h, right: 16.w
            SliverToBoxAdapter(child: SizedBox(height: 44.h)),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListenableBuilder(
                      listenable: Listenable.merge([
                        controller.comboStreak,
                        controller.lastSolveWasFast,
                        controller.bestTimeMs,
                        controller.isNewBestTime,
                      ]),
                      builder: (context, _) {
                        return MasterySpeedComboBar(
                          timerController: timerController,
                          totalDuration: activeDuration,
                          level: level,
                          difficultyTier: quest.difficultyTier,
                          speedMultiplier: quest.speedMultiplier ?? 1.0,
                          comboStreak: controller.comboStreak.value,
                          isFastSolve: controller.lastSolveWasFast.value,
                          bestTimeMs: controller.bestTimeMs.value,
                          isNewBestTime: controller.isNewBestTime.value,
                          isAnswered: isAnswered,
                          primaryColor: theme.primaryColor,
                          isDark: isDark,
                        );
                      },
                    ),
                    SizedBox(height: 12.h),
                    ListenableBuilder(
                      listenable: Listenable.merge([
                        controller.showIpaClue,
                        controller.lastWrongGuess,
                      ]),
                      builder: (context, _) {
                        final wrongGuess = controller.lastWrongGuess.value;
                        return MasteryPromptAudioCard(
                          quest: quest,
                          isDark: isDark,
                          primaryColor: theme.primaryColor,
                          showIpaClue: controller.showIpaClue.value,
                          onToggleIpaClue: controller.toggleIpaClue,
                          onSpeakNormal: () =>
                              controller.speakWord(spokenText, rate: 0.48),
                          onSpeakSlow: () =>
                              controller.speakWord(spokenText, rate: 0.34),
                          onSpeakContext: () => controller.speakWord(
                            SpeedSpellingMasteryController.buildSpellingBeeSpeech(
                              quest,
                            ),
                            rate: 0.46,
                          ),
                          onCompareSounds:
                              !isAnswered &&
                                  wrongGuess != null &&
                                  wrongGuess.isNotEmpty
                              ? () => controller.speakWord(
                                  'You spelled: $wrongGuess. Listen again: $spokenText.',
                                  rate: 0.44,
                                )
                              : null,
                        );
                      },
                    ),
                    SizedBox(height: 12.h),
                    ListenableBuilder(
                      listenable: Listenable.merge([
                        controller.slots,
                        controller.activeSlotIndex,
                        controller.lockedHintIndices,
                        controller.shakeCount,
                      ]),
                      builder: (context, _) {
                        return MasteryWordSlots(
                          slots: controller.slots.value,
                          targetWord: controller.targetWord,
                          activeSlotIndex: controller.activeSlotIndex.value,
                          lockedHintIndices: controller.lockedHintIndices.value,
                          isAnswered: isAnswered,
                          isCorrect: isCorrect,
                          shakeCount: controller.shakeCount.value,
                          hasUnlockedInput: controller.hasUnlockedInput,
                          primaryColor: theme.primaryColor,
                          isDark: isDark,
                          onTapSlot: controller.tapSlot,
                          onBackspace: controller.backspace,
                          onClear: controller.clear,
                        );
                      },
                    ),
                    if (state.isHintVisible) ...[
                      SizedBox(height: 12.h),
                      EliteHintCard(
                        hintText: quest.hint,
                        isVisible: true,
                        onShowHint: () {},
                        primaryColor: theme.primaryColor,
                      ),
                    ],
                    SizedBox(height: 14.h),
                    ValueListenableBuilder<List<String>>(
                      valueListenable: controller.consonantKeys,
                      builder: (context, consonants, _) {
                        return MasteryReusableKeypad(
                          vowelKeys: SpeedSpellingMasteryController.vowelKeys,
                          consonantKeys: consonants,
                          enabled: !isAnswered,
                          isDark: isDark,
                          primaryColor: theme.primaryColor,
                          onKeyTap: (letter) => onKeyTap(quest, letter),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 80.h)),
          ],
        ),
      ),
    );
  }
}
