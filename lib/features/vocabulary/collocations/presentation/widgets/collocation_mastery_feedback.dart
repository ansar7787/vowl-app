import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Supplemental completed sentence & trap summary inside Mastery's feedback card.
class CollocationMasteryFeedback extends StatelessWidget {
  final VocabularyQuest quest;
  final Color primaryColor;

  const CollocationMasteryFeedback({
    super.key,
    required this.quest,
    required this.primaryColor,
  });

  String _fillSentence(String raw, String fullPair) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fullPair;
    if (trimmed.contains('___ ___')) {
      return trimmed.replaceFirst('___ ___', fullPair);
    }
    if (trimmed.contains('___')) {
      return trimmed.replaceFirst('___', fullPair);
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final pairs = CollocationsMasteryController.extractTargetPairs(quest);
    final traps = quest.wrongCollocations ?? const <String>[];
    if (pairs.isEmpty && traps.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawSentences = [
      quest.contextSentence ?? '',
      quest.usageExample ?? '',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < pairs.length; i++) ...[
          _CompletedSentenceRow(
            sentence: _fillSentence(
              i < rawSentences.length ? rawSentences[i] : '',
              pairs[i].fullPair,
            ),
            highlightPair: pairs[i].fullPair,
            primaryColor: primaryColor,
            isDark: isDark,
          ),
          if (i < pairs.length - 1) SizedBox(height: 6.h),
        ],
        if (traps.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr('collocations_ui.avoid_traps', fallback: 'Avoid:'),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.rose500,
                ),
              ),
              for (final trap in traps)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.rose500.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: AppColors.rose500.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '✕ $trap',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.rose500 : AppColors.rose700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CompletedSentenceRow extends StatelessWidget {
  final String sentence;
  final String highlightPair;
  final Color primaryColor;
  final bool isDark;

  const _CompletedSentenceRow({
    required this.sentence,
    required this.highlightPair,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final idx = sentence.toLowerCase().indexOf(highlightPair.toLowerCase());
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 14.sp,
      height: 1.4,
      fontWeight: FontWeight.w500,
      color: isDark ? Colors.white : AppColors.slate900,
    );

    final textWidget = idx < 0
        ? Text(sentence, softWrap: true, style: baseStyle)
        : Text.rich(
            TextSpan(
              style: baseStyle,
              children: [
                TextSpan(text: sentence.substring(0, idx)),
                TextSpan(
                  text: sentence.substring(idx, idx + highlightPair.length),
                  style: baseStyle.copyWith(
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                TextSpan(text: sentence.substring(idx + highlightPair.length)),
              ],
            ),
            softWrap: true,
          );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.slate100,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.35)),
      ),
      child: CollocationTranslatableArea(
        textToTranslate: sentence,
        primaryColor: primaryColor,
        buttonSize: 17,
        bannerMargin: EdgeInsets.only(top: 8.h),
        builder: (context, translateAction, translatedBanner) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  TtsSpeakerButtonWidget(
                    text: sentence,
                    color: primaryColor,
                    size: 32.r,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(child: textWidget),
                  SizedBox(width: 6.w),
                  translateAction,
                ],
              ),
              ?translatedBanner,
            ],
          );
        },
      ),
    );
  }
}
