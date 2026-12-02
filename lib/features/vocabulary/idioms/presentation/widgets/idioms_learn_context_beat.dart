import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';

/// Beat 3 (In Real Conversation + 2-Tap Quick Check) for [IdiomsLearnStepperCard].
class IdiomsLearnBeat3Context extends StatelessWidget {
  final IdiomLearnItem item;
  final Color primaryColor;
  final bool isDark;
  final bool reduceMotion;
  final bool nudgeReaction;
  final int shakeCount;
  final String? selectedReaction;
  final bool? reactionCorrect;
  final ValueChanged<String> onSpeak;
  final ValueChanged<String> onSelectReaction;

  const IdiomsLearnBeat3Context({
    super.key,
    required this.item,
    required this.primaryColor,
    required this.isDark,
    required this.reduceMotion,
    required this.nudgeReaction,
    required this.shakeCount,
    required this.selectedReaction,
    required this.reactionCorrect,
    required this.onSpeak,
    required this.onSelectReaction,
  });

  @override
  Widget build(BuildContext context) {
    final promptBox = Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: nudgeReaction
              ? AppColors.amber500
              : (isDark ? AppColors.slate800 : AppColors.slate200),
          width: nudgeReaction ? 1.8 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _badge(
                  Icons.chat_bubble_outline_rounded,
                  'Example sentence',
                  primaryColor,
                ),
              ),
              ScaleButton(
                onTap: () => onSpeak(item.contextSentence),
                child: Container(
                  constraints: BoxConstraints(minWidth: 44.r, minHeight: 44.r),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 18.r,
                        color: primaryColor,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        'Listen',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          _buildHighlightedContext(item.contextSentence, item.word),
          SizedBox(height: 8.h),
          IdiomsTranslateBar(
            originalText: '${item.contextSentence}\n${item.reactionPrompt}',
            accentColor: primaryColor,
            label: context.tr(
              'idioms_game.translate_example',
              fallback: 'Translate example',
            ),
          ),
          if (item.reactionChoices.isNotEmpty) ...[
            SizedBox(height: 16.h),
            _badge(
              Icons.check_circle_outline_rounded,
              'Quick check',
              AppColors.emerald500,
            ),
            SizedBox(height: 8.h),
            Text(
              item.reactionPrompt,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
            SizedBox(height: 10.h),
            for (final choice in item.reactionChoices) ...[
              _ReactionOptionTile(
                choice: choice,
                isDark: isDark,
                selectedReaction: selectedReaction,
                reactionCorrect: reactionCorrect,
                onTap: () => onSelectReaction(choice),
              ),
              SizedBox(height: 8.h),
            ],
            if (reactionCorrect == false)
              Text(
                'Check what the speaker means here, not the literal words.',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.rose500,
                ),
              ),
          ],
        ],
      ),
    );

    return ShakeableWrapper(
      shakeCount: shakeCount,
      duration: const Duration(milliseconds: 220),
      offset: 3.5,
      child: (!reduceMotion && nudgeReaction)
          ? promptBox.animate().scale(
              begin: const Offset(1, 1),
              end: const Offset(1.02, 1.02),
              duration: 180.ms,
            )
          : promptBox,
    );
  }

  Widget _buildHighlightedContext(String sentence, String targetWord) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 15.sp,
      fontWeight: FontWeight.w600,
      fontStyle: FontStyle.italic,
      height: 1.45,
      color: isDark ? AppColors.slate100 : AppColors.slate800,
    );
    final matchIdx = targetWord.trim().isEmpty
        ? -1
        : sentence.toLowerCase().indexOf(targetWord.trim().toLowerCase());
    if (matchIdx < 0) {
      return Text('"$sentence"', style: baseStyle);
    }

    final before = sentence.substring(0, matchIdx);
    final matched = sentence.substring(
      matchIdx,
      matchIdx + targetWord.trim().length,
    );
    final after = sentence.substring(matchIdx + targetWord.trim().length);

    return RichText(
      text: TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: '"$before'),
          TextSpan(
            text: matched,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w800,
              color: primaryColor,
              decoration: TextDecoration.underline,
              decorationColor: primaryColor.withValues(alpha: 0.65),
              decorationThickness: 2,
            ),
          ),
          TextSpan(text: '$after"'),
        ],
      ),
    );
  }
}

class _ReactionOptionTile extends StatelessWidget {
  final String choice;
  final bool isDark;
  final String? selectedReaction;
  final bool? reactionCorrect;
  final VoidCallback onTap;

  const _ReactionOptionTile({
    required this.choice,
    required this.isDark,
    required this.selectedReaction,
    required this.reactionCorrect,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedReaction == choice;
    final isRight = isSelected && reactionCorrect == true;
    final isWrong = isSelected && reactionCorrect == false;

    final borderColor = isRight
        ? AppColors.emerald500
        : (isWrong
              ? AppColors.rose500
              : (isDark ? AppColors.slate700 : AppColors.slate300));
    final bgColor = isRight
        ? AppColors.emerald500.withValues(alpha: isDark ? 0.2 : 0.1)
        : (isWrong
              ? AppColors.rose500.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isDark ? AppColors.slate950 : AppColors.slate50));

    return ScaleButton(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                choice,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
            if (isRight)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.emerald500,
                size: 20.r,
              )
            else if (isWrong)
              Icon(Icons.cancel_rounded, color: AppColors.rose500, size: 20.r),
          ],
        ),
      ),
    );
  }
}

Widget _badge(IconData icon, String label, Color color) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16.r, color: color),
      SizedBox(width: 6.w),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    ],
  );
}
