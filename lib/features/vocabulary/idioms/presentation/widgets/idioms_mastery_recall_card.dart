import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_situation_card.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_in_app_keyboard.dart';

/// Final-quest timed Blind Recall challenge in Idioms Mastery (zero choices).
class IdiomsMasteryRecallCard extends StatefulWidget {
  final VocabularyQuest quest;
  final String expectedAnswer;
  final String typedAnswer;
  final int comboStreak;
  final int shakeCount;
  final bool showHintBanner;
  final bool isAnswered;
  final bool isCompact;
  final Color primaryColor;
  final ValueChanged<String> onTypedChanged;
  final VoidCallback onSubmit;
  final ValueChanged<String>? onSpeak;

  const IdiomsMasteryRecallCard({
    super.key,
    required this.quest,
    required this.expectedAnswer,
    required this.typedAnswer,
    required this.comboStreak,
    required this.shakeCount,
    required this.showHintBanner,
    required this.isAnswered,
    required this.isCompact,
    required this.primaryColor,
    required this.onTypedChanged,
    required this.onSubmit,
    this.onSpeak,
  });

  @override
  State<IdiomsMasteryRecallCard> createState() =>
      _IdiomsMasteryRecallCardState();
}

class _IdiomsMasteryRecallCardState extends State<IdiomsMasteryRecallCard> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.typedAnswer);
  }

  @override
  void didUpdateWidget(covariant IdiomsMasteryRecallCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final clearedOnRetry =
        widget.typedAnswer.isEmpty && _textController.text.isNotEmpty;
    final resetFromAnswered =
        oldWidget.isAnswered &&
        !widget.isAnswered &&
        widget.typedAnswer != _textController.text;
    if (oldWidget.quest.id != widget.quest.id ||
        clearedOnRetry ||
        resetFromAnswered) {
      _textController.text = widget.typedAnswer;
      _textController.selection = TextSelection.collapsed(
        offset: widget.typedAnswer.length,
      );
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final words = widget.expectedAnswer
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final lengthsText = words.map((w) => '${w.length}').join(' / ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IdiomsMasterySituationCard(
          quest: widget.quest,
          comboStreak: widget.comboStreak,
          isCompact: widget.isCompact,
          isAnswered: widget.isAnswered,
          highlightEvidence: widget.showHintBanner || widget.isAnswered,
          primaryColor: widget.primaryColor,
          onSpeak: widget.onSpeak,
        ),
        if (widget.showHintBanner &&
            (widget.quest.hint?.isNotEmpty ?? false)) ...[
          SizedBox(height: 10.h),
          IdiomsMasteryHintBanner(hint: widget.quest.hint!),
        ],
        SizedBox(height: widget.isCompact ? 10.h : 12.h),
        ShakeableWrapper(
          shakeCount: widget.shakeCount,
          duration: const Duration(milliseconds: 220),
          offset: 5.0,
          child: Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: widget.primaryColor.withValues(alpha: 0.28),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    Text(
                      context.tr(
                        'idioms_game.final_recall_title',
                        fallback: 'Final recall • Type from memory',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: widget.primaryColor,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: widget.primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        '${words.length} words ($lengthsText)',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: widget.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                TextField(
                  controller: _textController,
                  enabled: !widget.isAnswered,
                  keyboardType: TextInputType.none,
                  showCursor: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.none,
                  onChanged: widget.onTypedChanged,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                  decoration: InputDecoration(
                    hintText: context.tr(
                      'idioms_game.type_idiom_hint',
                      fallback: 'Type the missing idiom',
                    ),
                    hintStyle: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w400,
                      color: isDark ? AppColors.slate500 : AppColors.slate400,
                    ),
                    filled: true,
                    fillColor: isDark ? AppColors.slate950 : AppColors.slate50,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.slate800 : AppColors.slate200,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.slate800 : AppColors.slate200,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(
                        color: widget.primaryColor,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!widget.isAnswered) ...[
          SizedBox(height: 10.h),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _textController,
            builder: (context, val, _) {
              final hasText = val.text.trim().isNotEmpty;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VocabularyInAppKeyboard(
                    onKeyTap: (ch) => VocabularyInAppKeyboard.insertText(
                      _textController,
                      ch,
                      onChanged: widget.onTypedChanged,
                    ),
                    onBackspace: () => VocabularyInAppKeyboard.deleteBackward(
                      _textController,
                      onChanged: widget.onTypedChanged,
                    ),
                    onSubmit: widget.onSubmit,
                    canSubmit: hasText,
                    enabled: !widget.isAnswered,
                    isDark: isDark,
                    isMidnight: isMidnight,
                    lowercase: true,
                    showSpaceRow: true,
                    keyPrefix: 'idioms_mastery_qwerty',
                  ),
                  SizedBox(height: 10.h),
                  ScaleButton(
                    debounceDuration: const Duration(milliseconds: 150),
                    onTap: hasText ? widget.onSubmit : null,
                    child: Container(
                      constraints: BoxConstraints(minHeight: 48.h),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: hasText
                            ? widget.primaryColor
                            : (isDark
                                  ? AppColors.slate800
                                  : AppColors.slate200),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        context.tr(
                          'idioms_game.check_answer',
                          fallback: 'Check Answer',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                          color: hasText
                              ? Colors.white
                              : (isDark
                                    ? AppColors.slate500
                                    : AppColors.slate400),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}
