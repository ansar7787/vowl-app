import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_in_app_keyboard.dart';

/// Active-recall typed input for Mastery Beat 1 when Blind Recall mode is active.
class MasteryBlindRecallInput extends StatefulWidget {
  final Color primaryColor;
  final bool enabled;
  final ValueChanged<String> onSubmitParticle;
  final VoidCallback onSwitchToChips;

  const MasteryBlindRecallInput({
    super.key,
    required this.primaryColor,
    required this.enabled,
    required this.onSubmitParticle,
    required this.onSwitchToChips,
  });

  @override
  State<MasteryBlindRecallInput> createState() =>
      _MasteryBlindRecallInputState();
}

class _MasteryBlindRecallInputState extends State<MasteryBlindRecallInput> {
  final TextEditingController _textController = TextEditingController();

  @override
  void didUpdateWidget(covariant MasteryBlindRecallInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.enabled && widget.enabled) {
      _textController.clear();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.enabled) return;
    final trimmed = _textController.text.trim();
    if (trimmed.isEmpty) return;
    widget.onSubmitParticle(trimmed.toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: widget.primaryColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Type the missing word (e.g. up, off, away)',
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
          SizedBox(height: 10.h),
          TextField(
            controller: _textController,
            enabled: widget.enabled,
            keyboardType: TextInputType.none,
            showCursor: true,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
            decoration: InputDecoration(
              hintText: 'Type your answer',
              filled: true,
              fillColor: isDark ? AppColors.slate800 : AppColors.slate50,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14.w,
                vertical: 12.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide(
                  color: widget.primaryColor.withValues(alpha: 0.4),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide(
                  color: widget.primaryColor.withValues(alpha: 0.35),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide(color: widget.primaryColor, width: 1.8),
              ),
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: ScaleButton(
                  debounceDuration: const Duration(milliseconds: 180),
                  onTap: widget.enabled ? _submit : null,
                  child: Container(
                    constraints: BoxConstraints(minHeight: 48.h),
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: widget.primaryColor,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      'Check answer',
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
              SizedBox(width: 8.w),
              ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: widget.onSwitchToChips,
                child: Container(
                  constraints: BoxConstraints(minHeight: 48.h),
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.slate800 : AppColors.slate100,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    'Show Chips',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.slate200 : AppColors.slate700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (widget.enabled) ...[
            SizedBox(height: 10.h),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _textController,
              builder: (context, value, _) {
                final isMidnight =
                    isDark &&
                    Theme.of(context).scaffoldBackgroundColor == Colors.black;
                return VocabularyInAppKeyboard(
                  onKeyTap: (ch) =>
                      VocabularyInAppKeyboard.insertText(_textController, ch),
                  onBackspace: () =>
                      VocabularyInAppKeyboard.deleteBackward(_textController),
                  onSubmit: _submit,
                  canSubmit: value.text.trim().isNotEmpty,
                  enabled: widget.enabled,
                  isDark: isDark,
                  isMidnight: isMidnight,
                  lowercase: true,
                  keyPrefix: 'phrasal_mastery_qwerty',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
