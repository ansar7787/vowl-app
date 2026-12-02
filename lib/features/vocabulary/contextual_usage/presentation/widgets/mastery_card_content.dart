import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Inner content of the Mastery swipe card: renders either ear-first audio
/// prompt or the sentence with live slot preview and evidence clue highlights.
class MasteryCardContent extends StatelessWidget {
  final String sentence;
  final List<String> evidenceWords;
  final bool hintUsed;
  final String? previewWord;
  final Color slotAccent;
  final Color primaryColor;
  final bool isDark;
  final bool audioHidden;
  final VoidCallback? onRevealAndSpeak;

  const MasteryCardContent({
    super.key,
    required this.sentence,
    required this.evidenceWords,
    required this.hintUsed,
    required this.previewWord,
    required this.slotAccent,
    required this.primaryColor,
    required this.isDark,
    this.audioHidden = false,
    this.onRevealAndSpeak,
  });

  @override
  Widget build(BuildContext context) {
    if (audioHidden) {
      return InkWell(
        key: const Key('mastery_audio_reveal_tap'),
        onTap: onRevealAndSpeak,
        borderRadius: BorderRadius.circular(ContextualUsageTokens.innerRadius),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.headphones_rounded, size: 28.r, color: primaryColor),
              SizedBox(height: 8.h),
              Text(
                context.tr(
                  'contextual_usage_ui.tap_to_listen_clue',
                  fallback: 'Tap to listen, or tap to show text',
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                style: ContextualUsageTokens.body(
                  isDark ? Colors.white70 : AppColors.slate700,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Text.rich(
      TextSpan(children: _buildSentenceSpans()),
      textAlign: sentence.length > 85 ? TextAlign.start : TextAlign.center,
      softWrap: true,
    );
  }

  List<InlineSpan> _buildSentenceSpans() {
    final baseStyle = ContextualUsageTokens.prompt(isDark);

    final parts = sentence.split(RegExp(r'_+'));
    final spans = <InlineSpan>[];

    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.addAll(_highlightEvidenceInChunk(parts[i], baseStyle));
      }
      if (i < parts.length - 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: slotAccent.withValues(
                  alpha: previewWord != null ? 0.18 : 0.1,
                ),
                borderRadius: BorderRadius.circular(
                  ContextualUsageTokens.tagRadius,
                ),
                border: Border.all(
                  color: slotAccent.withValues(
                    alpha: previewWord != null ? 0.8 : 0.45,
                  ),
                ),
              ),
              child: Text(
                previewWord ?? '?',
                style: TextStyle(
                  fontFamily: ContextualUsageTokens.fontFamily,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: slotAccent,
                ),
              ),
            ),
          ),
        );
      }
    }
    return spans;
  }

  List<InlineSpan> _highlightEvidenceInChunk(
    String chunk,
    TextStyle baseStyle,
  ) {
    if (!hintUsed || evidenceWords.isEmpty) {
      return [TextSpan(text: chunk, style: baseStyle)];
    }

    final lower = chunk.toLowerCase();
    for (final ev in evidenceWords) {
      if (ev.isEmpty) continue;
      final idx = lower.indexOf(ev.toLowerCase());
      if (idx != -1) {
        final end = idx + ev.length;
        return [
          if (idx > 0)
            TextSpan(text: chunk.substring(0, idx), style: baseStyle),
          TextSpan(
            text: chunk.substring(idx, end),
            style: baseStyle.copyWith(
              color: AppColors.amber500,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationThickness: 2,
            ),
          ),
          if (end < chunk.length)
            TextSpan(text: chunk.substring(end), style: baseStyle),
        ];
      }
    }
    return [TextSpan(text: chunk, style: baseStyle)];
  }
}
