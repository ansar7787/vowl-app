import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_bottom_sheet_frame.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_in_app_keyboard.dart';

/// Focused mini-quiz sheet for reviewing saved tricky phrasal verbs.
class LearnVaultQuizSheet extends StatefulWidget {
  final List<TrickyVerbEntry> entries;
  final Color primaryColor;
  final ValueChanged<String> onSpeak;
  final ValueChanged<String> onMastered;

  const LearnVaultQuizSheet({
    super.key,
    required this.entries,
    required this.primaryColor,
    required this.onSpeak,
    required this.onMastered,
  });

  @override
  State<LearnVaultQuizSheet> createState() => _LearnVaultQuizSheetState();
}

class _LearnVaultQuizSheetState extends State<LearnVaultQuizSheet> {
  final TextEditingController _controller = TextEditingController();
  late final List<TrickyVerbEntry> _queue;
  int _index = 0;
  String? _statusMessage;
  bool? _isCorrect;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _queue = List<TrickyVerbEntry>.from(widget.entries);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _checkAnswer() {
    if (_index >= _queue.length) return;
    final entry = _queue[_index];
    final typed = _controller.text.trim().toUpperCase();
    final target = entry.phrase.trim().toUpperCase();
    if (typed.isEmpty) return;

    if (typed == target) {
      widget.onMastered(entry.phrase);
      setState(() {
        _isCorrect = true;
        _statusMessage = 'Nice! "${entry.phrase}" cleared from review.';
      });
    } else {
      setState(() {
        _isCorrect = false;
        _statusMessage = 'Not quite — check the clue or tap Reveal.';
      });
    }
  }

  void _nextItem() {
    if (_index + 1 >= _queue.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _index++;
      _controller.clear();
      _statusMessage = null;
      _isCorrect = null;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_queue.isEmpty || _index >= _queue.length) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final entry = _queue[_index];
    final maskedExample = _maskPhrase(entry.example, entry.phrase);
    final mq = MediaQuery.of(context);
    final navInset = mq.viewPadding.bottom > 0
        ? mq.viewPadding.bottom
        : mq.padding.bottom;
    final bottomPad = mq.viewInsets.bottom > 0
        ? mq.viewInsets.bottom + 16.h
        : navInset + 16.h;

    return SafeArea(
      bottom: false,
      child: VocabularyBottomSheetFrame(
        maxHeightFraction: 0.85,
        decorateSurface: false,
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, bottomPad),
        dragHandleBottomSpacing: 12,
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Quick review (${_index + 1} of ${_queue.length})',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                ScaleButton(
                  debounceDuration: const Duration(milliseconds: 180),
                  onTap: () => widget.onSpeak(
                    entry.example.isNotEmpty ? entry.example : entry.phrase,
                  ),
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: 48.w,
                      minHeight: 48.h,
                    ),
                    decoration: BoxDecoration(
                      color: widget.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      size: 20.r,
                      color: widget.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            if (entry.clue.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Text(
                  'Similar: ${entry.clue}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: widget.primaryColor,
                  ),
                ),
              ),
            if (maskedExample.isNotEmpty)
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate800 : AppColors.slate50,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  maskedExample,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ),
            if (entry.clue.isNotEmpty || entry.example.isNotEmpty) ...[
              SizedBox(height: 8.h),
              PhrasalTranslateBar(
                originalText: entry.clue.isNotEmpty
                    ? '${entry.clue}\n$maskedExample'
                    : maskedExample,
                accentColor: widget.primaryColor,
                label: 'Translate clue',
              ),
            ],
            SizedBox(height: 12.h),
            TextField(
              controller: _controller,
              enabled: _isCorrect != true,
              keyboardType: TextInputType.none,
              showCursor: true,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.none,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _checkAnswer(),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
              decoration: InputDecoration(
                hintText: 'Type the phrasal verb',
                filled: true,
                fillColor: isDark ? AppColors.slate800 : AppColors.slate100,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14.w,
                  vertical: 12.h,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_statusMessage != null) ...[
              SizedBox(height: 8.h),
              Text(
                _statusMessage!,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: _isCorrect == true
                      ? AppColors.emerald500
                      : AppColors.rose500,
                ),
              ),
            ],
            if (_revealed) ...[
              SizedBox(height: 6.h),
              Text(
                'Answer: ${entry.phrase}',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: widget.primaryColor,
                ),
              ),
            ],
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: _isCorrect == true ? _nextItem : _checkAnswer,
                    child: Container(
                      constraints: BoxConstraints(minHeight: 48.h),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _isCorrect == true
                            ? AppColors.emerald500
                            : widget.primaryColor,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        _isCorrect == true
                            ? (_index + 1 >= _queue.length ? 'Done' : 'Next')
                            : 'Check answer',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isCorrect != true) ...[
                  SizedBox(width: 8.w),
                  ScaleButton(
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: () => setState(() => _revealed = true),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 48.h),
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate800 : AppColors.slate100,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        'Reveal',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.slate200
                              : AppColors.slate700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (_isCorrect != true) ...[
              SizedBox(height: 10.h),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) {
                  final isMidnight =
                      isDark &&
                      Theme.of(context).scaffoldBackgroundColor == Colors.black;
                  return VocabularyInAppKeyboard(
                    onKeyTap: (ch) =>
                        VocabularyInAppKeyboard.insertText(_controller, ch),
                    onBackspace: () =>
                        VocabularyInAppKeyboard.deleteBackward(_controller),
                    onSubmit: _checkAnswer,
                    canSubmit: value.text.trim().isNotEmpty,
                    isDark: isDark,
                    isMidnight: isMidnight,
                    lowercase: true,
                    showSpaceRow: true,
                    keyPrefix: 'phrasal_vault_qwerty',
                  );
                },
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }

  String _maskPhrase(String sentence, String phrase) {
    if (sentence.isEmpty) return '';
    final pattern = RegExp(RegExp.escape(phrase), caseSensitive: false);
    if (pattern.hasMatch(sentence)) {
      return sentence.replaceFirst(pattern, '___');
    }
    return sentence;
  }
}
