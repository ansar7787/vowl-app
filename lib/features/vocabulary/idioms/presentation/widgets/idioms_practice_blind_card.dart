import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_practice_controller.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_chrome.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_in_app_keyboard.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';

/// Practice Phase Drill 3: "Recall" — produce the idiom without seeing options.
class IdiomsPracticeBlindCard extends StatefulWidget {
  final PreparedIdiomDrill drill;
  final int index;
  final int totalCount;
  final bool isRetryRound;
  final int retryCount;
  final String typedAnswer;
  final bool showMaskClue;
  final bool hasChecked;
  final bool isCorrect;
  final String? feedbackText;
  final bool showHint;
  final int missCount;
  final int shakeCount;
  final Color primaryColor;
  final ScrollController? scrollController;
  final ValueChanged<String> onTypedChanged;
  final VoidCallback onToggleMaskClue;
  final VoidCallback onSubmitInput;
  final ValueChanged<String> onSpeak;
  final VoidCallback onRevealAnswer;

  const IdiomsPracticeBlindCard({
    super.key,
    required this.drill,
    required this.index,
    required this.totalCount,
    required this.isRetryRound,
    required this.retryCount,
    required this.typedAnswer,
    required this.showMaskClue,
    required this.hasChecked,
    required this.isCorrect,
    required this.feedbackText,
    required this.showHint,
    required this.missCount,
    required this.shakeCount,
    required this.primaryColor,
    this.scrollController,
    required this.onTypedChanged,
    required this.onToggleMaskClue,
    required this.onSubmitInput,
    required this.onSpeak,
    required this.onRevealAnswer,
  });

  @override
  State<IdiomsPracticeBlindCard> createState() =>
      _IdiomsPracticeBlindCardState();
}

class _IdiomsPracticeBlindCardState extends State<IdiomsPracticeBlindCard> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.typedAnswer);
  }

  @override
  void didUpdateWidget(covariant IdiomsPracticeBlindCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index ||
        oldWidget.isRetryRound != widget.isRetryRound ||
        oldWidget.drill.source.questId != widget.drill.source.questId ||
        (widget.typedAnswer != _textController.text &&
            widget.hasChecked &&
            widget.isCorrect)) {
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
    final src = widget.drill.source;
    final wordLengths = src.word
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w.length}')
        .toList();

    return VocabularyScrollbar(
      controller: widget.scrollController,
      child: SingleChildScrollView(
        controller: widget.scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          IdiomsPracticeHeader(
            index: widget.index,
            totalCount: widget.totalCount,
            modeTag: context.tr(
              'idioms_game.cold_recall_tag',
              fallback: 'Recall',
            ),
            cefr: src.cefr,
            primaryColor: widget.primaryColor,
            isRetryRound: widget.isRetryRound,
            retryCount: widget.retryCount,
          ),
          SizedBox(height: 12.h),
          if (widget.showHint && src.hint.isNotEmpty) ...[
            IdiomsPracticeHintBanner(hint: src.hint),
            SizedBox(height: 12.h),
          ],
          ShakeableWrapper(
            shakeCount: widget.shakeCount,
            duration: const Duration(milliseconds: 220),
            offset: 4.0,
            child: Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate900 : Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: widget.hasChecked
                      ? (widget.isCorrect
                            ? AppColors.emerald500
                            : AppColors.rose500)
                      : (isDark ? AppColors.slate800 : AppColors.slate200),
                  width: widget.hasChecked ? 1.5 : 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    src.question,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  _buildPromptBox(isDark),
                  SizedBox(height: 8.h),
                  IdiomsTranslateBar(
                    originalText:
                        '${src.sentencePrefix} ___ ${src.sentenceSuffix}'
                            .trim(),
                    accentColor: widget.primaryColor,
                    label: context.tr(
                      'idioms_game.translate_prompt',
                      fallback: 'Translate sentence',
                    ),
                  ),
                  SizedBox(height: 10.h),
                  _buildClueChips(wordLengths, isDark),
                  SizedBox(height: 14.h),
                  TextField(
                    controller: _textController,
                    enabled: !(widget.hasChecked && widget.isCorrect),
                    keyboardType: TextInputType.none,
                    showCursor: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.none,
                    textInputAction: TextInputAction.done,
                    onChanged: widget.onTypedChanged,
                    onSubmitted: (_) => widget.onSubmitInput(),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                    decoration: _inputDeco(isDark),
                  ),
                ],
              ),
            ),
          ),
          if (!(widget.hasChecked && widget.isCorrect)) ...[
            SizedBox(height: 12.h),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _textController,
              builder: (context, value, _) {
                final isMidnight =
                    isDark &&
                    Theme.of(context).scaffoldBackgroundColor == Colors.black;
                return VocabularyInAppKeyboard(
                  onKeyTap: (ch) => VocabularyInAppKeyboard.insertText(
                    _textController,
                    ch,
                    onChanged: widget.onTypedChanged,
                  ),
                  onBackspace: () => VocabularyInAppKeyboard.deleteBackward(
                    _textController,
                    onChanged: widget.onTypedChanged,
                  ),
                  onSubmit: widget.onSubmitInput,
                  canSubmit: value.text.trim().isNotEmpty,
                  enabled: !(widget.hasChecked && widget.isCorrect),
                  isDark: isDark,
                  isMidnight: isMidnight,
                  lowercase: true,
                  showSpaceRow: true,
                  keyPrefix: 'idioms_blind_qwerty',
                );
              },
            ),
          ],
          if (widget.hasChecked && widget.feedbackText != null) ...[
            SizedBox(height: 12.h),
            IdiomsPracticeFeedbackBanner(
              isCorrect: widget.isCorrect,
              message: widget.feedbackText!,
            ),
          ],
          if (widget.missCount >= 2 &&
              !(widget.hasChecked && widget.isCorrect)) ...[
            SizedBox(height: 8.h),
            IdiomsPracticeRevealButton(onRevealAnswer: widget.onRevealAnswer),
          ],
          SizedBox(height: 20.h),
        ],
      ),
      ),
    );
  }

  InputDecoration _inputDeco(bool isDark) {
    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: BorderSide(
        color: isDark ? AppColors.slate800 : AppColors.slate200,
      ),
    );
    return InputDecoration(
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
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: widget.primaryColor, width: 1.5),
      ),
    );
  }

  Widget _buildClueChips(List<String> wordLengths, bool isDark) {
    final src = widget.drill.source;
    return Wrap(
      spacing: 6.w,
      runSpacing: 6.h,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${wordLengths.length} words:',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
        ),
        for (final len in wordLengths)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: widget.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              '$len letters',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: widget.primaryColor,
              ),
            ),
          ),
        if (src.firstLetterHint.isNotEmpty)
          ScaleButton(
            onTap: widget.onToggleMaskClue,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate800 : AppColors.slate100,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                widget.showMaskClue
                    ? src.firstLetterHint
                    : context.tr(
                        'idioms_game.show_letters',
                        fallback: 'First letters',
                      ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.slate200 : AppColors.slate700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPromptBox(bool isDark) {
    final src = widget.drill.source;
    final cleanPrefix = src.sentencePrefix.replaceAll(
      RegExp(r'\b[A-Z][a-z]+:\s*'),
      '',
    );
    final answerText = (widget.hasChecked && widget.isCorrect)
        ? src.word.toLowerCase()
        : '___';
    final spokenSolved = [
      cleanPrefix,
      src.word,
      src.sentenceSuffix,
    ].where((s) => s.trim().isNotEmpty).join(' ');

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate950 : AppColors.slate50,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                  color: isDark ? AppColors.slate200 : AppColors.slate800,
                ),
                children: [
                  if (src.sentencePrefix.isNotEmpty)
                    TextSpan(text: '${src.sentencePrefix} '),
                  TextSpan(
                    text: answerText,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: (widget.hasChecked && widget.isCorrect)
                          ? AppColors.emerald500
                          : widget.primaryColor,
                    ),
                  ),
                  if (src.sentenceSuffix.isNotEmpty)
                    TextSpan(
                      text:
                          src.sentenceSuffix.startsWith('.') ||
                              src.sentenceSuffix.startsWith('!') ||
                              src.sentenceSuffix.startsWith(',') ||
                              src.sentenceSuffix.startsWith('?')
                          ? src.sentenceSuffix
                          : ' ${src.sentenceSuffix}',
                    ),
                ],
              ),
            ),
          ),
          if (widget.hasChecked && widget.isCorrect) ...[
            SizedBox(width: 8.w),
            ScaleButton(
              onTap: () => widget.onSpeak(spokenSolved),
              child: Container(
                constraints: BoxConstraints(minWidth: 40.r, minHeight: 40.r),
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: widget.primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.volume_up_rounded,
                  size: 18.r,
                  color: widget.primaryColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
