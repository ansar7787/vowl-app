import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_mastery_blind_recall.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_callout_banner.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Stage 1 card for Mastery ("Peer Review Blitz"):
/// displays the manuscript claim with inline slot + 4 instant-commit option cards or Pro Recall.
class AcademicMasteryClaimCard extends StatelessWidget {
  final VocabularyQuest quest;
  final Color primaryColor;
  final bool stage1Locked;
  final bool isAnswered;
  final bool? isCorrect;
  final int? wrongOptionIndex;
  final int? eliminatedOptionIndex;
  final bool isWeakTarget;
  final bool blindRecallMode;
  final bool listenOnlyMode;
  final ValueChanged<int> onOptionTap;
  final VoidCallback? onToggleBlindRecall;
  final VoidCallback? onToggleListenOnly;
  final VoidCallback? onSpeakListenPrompt;
  final ValueChanged<String>? onSubmitBlindWord;
  final VoidCallback? onSpeakLocked;

  const AcademicMasteryClaimCard({
    super.key,
    required this.quest,
    required this.primaryColor,
    required this.stage1Locked,
    required this.isAnswered,
    required this.isCorrect,
    required this.wrongOptionIndex,
    required this.eliminatedOptionIndex,
    this.isWeakTarget = false,
    this.blindRecallMode = false,
    this.listenOnlyMode = false,
    required this.onOptionTap,
    this.onToggleBlindRecall,
    this.onToggleListenOnly,
    this.onSpeakListenPrompt,
    this.onSubmitBlindWord,
    this.onSpeakLocked,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options = quest.options ?? const [];
    final fieldLabel = (quest.academicField ?? 'Academic Review').toUpperCase();
    final passage = quest.passage ?? quest.contextSentence ?? '';

    final String stampLabel;
    final Color stampColor;
    if (stage1Locked) {
      stampLabel = 'Step 1 Done';
      stampColor = AcademicWordPalette.validEmerald;
    } else if (isAnswered && isCorrect == false) {
      stampLabel = 'Try Again';
      stampColor = AcademicWordPalette.flawRose;
    } else {
      stampLabel = 'In Progress';
      stampColor = AcademicWordPalette.cautionAmber;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('academic_mastery_claim_card'),
          width: double.infinity,
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: AcademicWordPalette.cardSurface(isDark),
            borderRadius: BorderRadius.circular(AcademicWordSpace.cardRadius.r),
            border: Border.all(
              color: stage1Locked
                  ? AcademicWordPalette.validEmerald
                  : AcademicWordPalette.cardBorder(isDark),
              width: stage1Locked
                  ? AcademicWordSpace.borderActive
                  : AcademicWordSpace.borderIdle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AcademicWordBadgePill(
                    label: fieldLabel,
                    color: primaryColor,
                    showBorder: false,
                  ),
                  AcademicWordBadgePill(
                    key: const Key('academic_mastery_stamp_label'),
                    label: stampLabel,
                    color: stampColor,
                  ),
                  if (isWeakTarget)
                    const AcademicWordBadgePill(
                      key: Key('academic_mastery_weak_pill'),
                      label: 'REVIEW',
                      color: AcademicWordPalette.flawRose,
                      showBorder: false,
                    ),
                  if (stage1Locked && onSpeakLocked != null)
                    ScaleButton(
                      key: const Key('academic_mastery_speak_locked_btn'),
                      debounceDuration: const Duration(milliseconds: 120),
                      onTap: onSpeakLocked,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: AcademicWordConstants.minTouchTarget,
                          minHeight: AcademicWordConstants.minTouchTarget,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(
                            alpha: isDark ? 0.18 : 0.1,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.volume_up_rounded,
                          size: 19.r,
                          color: primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 12.h),
              if (listenOnlyMode && !stage1Locked)
                AcademicMasteryListenPrompt(
                  primaryColor: primaryColor,
                  onSpeakPrompt: onSpeakListenPrompt,
                )
              else
                _buildPassageRichText(passage, isDark, options),
            ],
          ),
        ),
        if (!stage1Locked && options.isNotEmpty) ...[
          SizedBox(height: 14.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Step 1: Choose the word that fits the blank',
                style: AcademicWordType.caption(
                  AcademicWordPalette.secondaryText(isDark),
                ),
              ),
              if (onToggleListenOnly != null)
                _buildModeToggleChip(
                  key: const Key('academic_mastery_toggle_listen_btn'),
                  label: listenOnlyMode ? 'Show Text' : 'Listen Only',
                  active: listenOnlyMode,
                  isDark: isDark,
                  onTap: onToggleListenOnly!,
                ),
              if (onToggleBlindRecall != null)
                _buildModeToggleChip(
                  key: const Key('academic_mastery_toggle_recall_btn'),
                  label: blindRecallMode ? 'Word Choices' : 'Spell It',
                  active: blindRecallMode,
                  isDark: isDark,
                  onTap: onToggleBlindRecall!,
                ),
            ],
          ),
          SizedBox(height: 10.h),
          if (blindRecallMode && onSubmitBlindWord != null)
            AcademicMasteryBlindRecall(
              targetWord: quest.correctAnswer ?? quest.word ?? '',
              primaryColor: primaryColor,
              isDisabled: isAnswered,
              onWordCompleted: onSubmitBlindWord!,
            )
          else
            _buildOptionGrid(options, isDark),
        ],
      ],
    );
  }

  Widget _buildModeToggleChip({
    required Key key,
    required String label,
    required bool active,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final c = active ? AcademicWordPalette.infoIndigo : primaryColor;
    return ScaleButton(
      key: key,
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AcademicWordConstants.minTouchTarget,
        ),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: c.withValues(alpha: isDark ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(AcademicWordSpace.pillRadius.r),
        ),
        child: Text(label, style: AcademicWordType.label(c)),
      ),
    );
  }

  Widget _buildPassageRichText(
    String passage,
    bool isDark,
    List<String> options,
  ) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 16.sp,
      fontWeight: FontWeight.w600,
      height: 1.5,
      color: AcademicWordPalette.primaryText(isDark),
    );

    final parts = passage.split('[TARGET]');
    if (parts.length < 2) {
      return Text(passage, style: baseStyle);
    }

    final wrongText =
        (wrongOptionIndex != null && wrongOptionIndex! < options.length)
        ? options[wrongOptionIndex!]
        : null;

    final String slotLabel;
    final Color slotColor;
    if (stage1Locked) {
      slotLabel = (quest.correctAnswer ?? quest.word ?? 'LOCKED').toUpperCase();
      slotColor = AcademicWordPalette.validEmerald;
    } else if (wrongText != null) {
      slotLabel = wrongText.toUpperCase();
      slotColor = AcademicWordPalette.flawRose;
    } else {
      slotLabel = '  _____  ';
      slotColor = primaryColor;
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: parts.first),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: slotColor.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: slotColor, width: 1.4),
              ),
              child: Text(
                slotLabel,
                key: const Key('academic_mastery_inline_slot'),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: slotColor,
                ),
              ),
            ),
          ),
          TextSpan(text: parts.sublist(1).join('[TARGET]')),
        ],
      ),
    );
  }

  Widget _buildOptionGrid(List<String> options, bool isDark) {
    final rows = <Widget>[];
    for (var i = 0; i < options.length; i += 2) {
      final hasSecond = i + 1 < options.length;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < options.length ? 10.h : 0),
          child: Row(
            children: [
              Expanded(child: _buildOptionTile(i, options[i], isDark)),
              SizedBox(width: 10.w),
              Expanded(
                child: hasSecond
                    ? _buildOptionTile(i + 1, options[i + 1], isDark)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildOptionTile(int index, String word, bool isDark) {
    final isEliminated = eliminatedOptionIndex == index;
    final isWrong = wrongOptionIndex == index;

    var borderColor = primaryColor.withValues(alpha: isDark ? 0.35 : 0.25);
    var bgColor = AcademicWordPalette.cardSurface(isDark);
    var textColor = AcademicWordPalette.primaryText(isDark);

    if (isWrong) {
      borderColor = AcademicWordPalette.flawRose;
      bgColor = AcademicWordPalette.flawRose.withValues(
        alpha: isDark ? 0.2 : 0.1,
      );
      textColor = AcademicWordPalette.flawRose;
    } else if (isEliminated) {
      borderColor = AcademicWordPalette.cardBorder(isDark);
      bgColor = AcademicWordPalette.cardSubSurface(isDark);
      textColor = AcademicWordPalette.secondaryText(isDark);
    }

    return Semantics(
      button: true,
      enabled: !(isEliminated || isAnswered),
      label: 'Select academic word $word',
      child: ScaleButton(
        key: Key('academic_mastery_option_$index'),
        debounceDuration: const Duration(milliseconds: 120),
        onTap: (isEliminated || isAnswered) ? null : () => onOptionTap(index),
        child: AnimatedOpacity(
          opacity: isEliminated ? 0.32 : 1.0,
          duration: const Duration(milliseconds: 180),
          child: Container(
            constraints: BoxConstraints(
              minHeight: AcademicWordConstants.minTouchTarget + 8,
            ),
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: borderColor, width: 1.6),
            ),
            child: Center(
              child: Text(
                word.toUpperCase(),
                textAlign: TextAlign.center,
                style: AcademicWordType.button(textColor).copyWith(
                  decoration: isEliminated ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
