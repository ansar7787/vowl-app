import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Active recall typing input for Practice Step 2 (with first-letter hint
/// and an escape hatch back to option chips).
class PracticeSeamRecallInput extends StatefulWidget {
  final String firstLetter;
  final bool isDark;
  final ValueChanged<String> onSubmit;
  final VoidCallback? onShowChoices;

  const PracticeSeamRecallInput({
    super.key,
    required this.firstLetter,
    required this.isDark,
    required this.onSubmit,
    this.onShowChoices,
  });

  @override
  State<PracticeSeamRecallInput> createState() =>
      _PracticeSeamRecallInputState();
}

class _PracticeSeamRecallInputState extends State<PracticeSeamRecallInput> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleCheck() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final hint = context.tr(
      'contextual_usage_ui.type_word_hint',
      args: [widget.firstLetter],
      fallback: 'Type the word (${widget.firstLetter}...)',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('practice_seam_recall_input'),
                controller: _ctrl,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleCheck(),
                style: ContextualUsageTokens.title(
                  widget.isDark ? Colors.white : AppColors.slate900,
                  weight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  filled: true,
                  fillColor: ContextualUsageTokens.innerSurface(widget.isDark),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 12.h,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ContextualUsageTokens.innerRadius,
                    ),
                    borderSide: BorderSide(
                      color: AppColors.indigo500.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 8.w),
            ScaleButton(
              onTap: _handleCheck,
              child: Container(
                key: const Key('practice_seam_recall_check_btn'),
                constraints: BoxConstraints(minWidth: 72.w, minHeight: 48.h),
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                decoration: BoxDecoration(
                  color: AppColors.indigo500,
                  borderRadius: BorderRadius.circular(
                    ContextualUsageTokens.innerRadius,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  context.tr(
                    'contextual_usage_ui.check_word',
                    fallback: 'Check',
                  ),
                  style: ContextualUsageTokens.body(
                    Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.onShowChoices != null) ...[
          SizedBox(height: 4.h),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              key: const Key('practice_seam_show_choices_btn'),
              onPressed: widget.onShowChoices,
              child: Text(
                context.tr(
                  'contextual_usage_ui.show_choices',
                  fallback: 'Show options',
                ),
                style: ContextualUsageTokens.label(AppColors.indigo500),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
