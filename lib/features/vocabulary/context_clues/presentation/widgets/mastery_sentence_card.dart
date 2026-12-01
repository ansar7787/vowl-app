import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_weak_vault.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Crystal-clear real-world sentence card highlighting the target word and
/// optionally illuminating supporting clue words when a Hint is active.
class MasterySentenceCard extends StatelessWidget {
  final VocabularyQuest quest;
  final Color primaryColor;
  final bool highlightClues;
  final int? answerLength;

  const MasterySentenceCard({
    super.key,
    required this.quest,
    required this.primaryColor,
    required this.highlightClues,
    this.answerLength,
  });

  String _normalize(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'^[^a-z0-9-]+|[^a-z0-9-]+$'), '')
      .trim();

  String _sanitizeAlpha(String raw) =>
      raw.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');

  bool get _isClozeMode {
    final wordAlpha = _sanitizeAlpha(quest.word ?? '');
    final ansAlpha = _sanitizeAlpha(quest.correctAnswer ?? '');
    return wordAlpha.isNotEmpty && wordAlpha == ansAlpha;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final isCloze = _isClozeMode;
    final sentence = quest.sentence ?? '';
    final targetNorm = _normalize(quest.word ?? '');
    final evidenceSet = (quest.evidenceWords ?? const <String>[])
        .map(_normalize)
        .where((w) => w.isNotEmpty)
        .toSet();

    final tokens = sentence
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final speechText = isCloze && targetNorm.isNotEmpty
        ? tokens
              .map(
                (t) => _normalize(t) == targetNorm
                    ? t.replaceFirst(
                        RegExp(RegExp.escape(targetNorm), caseSensitive: false),
                        'blank',
                      )
                    : t,
              )
              .join(' ')
        : sentence;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: isDark ? 0.35 : 0.22),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.5.r),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4.w,
              child: ColoredBox(color: primaryColor),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.r, 16.r, 16.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 5.h,
                          ),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                quest.topicEmoji ?? '📘',
                                style: TextStyle(fontSize: 13.sp),
                              ),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  quest.meaningBreakdown ?? 'Context clue',
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w600,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      TtsSpeakerButtonWidget(
                        text: speechText,
                        color: primaryColor,
                        size: 20.r,
                      ),
                    ],
                  ),
                  if (highlightClues) ...[
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Icon(
                          Icons.tips_and_updates_rounded,
                          size: 14.r,
                          color: AppColors.amber500,
                        ),
                        SizedBox(width: 5.w),
                        Expanded(
                          child: Text(
                            quest.clueType != null && quest.clueType!.isNotEmpty
                                ? 'Hint: ${ContextCluesWeakVault.formatClueType(quest.clueType!)} clue highlighted below'
                                : 'Hint: Check the highlighted words below',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.amber400
                                  : AppColors.amber600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 12.h),
                  Wrap(
                    spacing: 4.w,
                    runSpacing: 6.h,
                    children: tokens.map((token) {
                      final norm = _normalize(token);
                      final isTarget = norm.isNotEmpty && norm == targetNorm;
                      final isClue =
                          highlightClues &&
                          !isTarget &&
                          norm.isNotEmpty &&
                          evidenceSet.contains(norm);

                      return AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        padding: isTarget || isClue
                            ? EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 2.h,
                              )
                            : EdgeInsets.symmetric(
                                horizontal: 1.w,
                                vertical: 2.h,
                              ),
                        decoration: BoxDecoration(
                          color: isTarget
                              ? primaryColor.withValues(alpha: 0.16)
                              : (isClue
                                    ? AppColors.amber400.withValues(
                                        alpha: isDark ? 0.26 : 0.3,
                                      )
                                    : Colors.transparent),
                          borderRadius: BorderRadius.circular(8.r),
                          border: isTarget
                              ? Border.all(
                                  color: primaryColor.withValues(alpha: 0.5),
                                )
                              : (isClue
                                    ? Border.all(
                                        color: AppColors.amber500.withValues(
                                          alpha: 0.7,
                                        ),
                                      )
                                    : null),
                        ),
                        child: Text(
                          isTarget && isCloze
                              ? '_' * (answerLength ?? 6).clamp(4, 8)
                              : token,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 16.sp,
                            height: 1.5,
                            fontWeight: isTarget || isClue
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isTarget
                                ? primaryColor
                                : (isClue
                                      ? (isDark
                                            ? AppColors.amber200
                                            : AppColors.amber900)
                                      : (isDark
                                            ? Colors.white
                                            : AppColors.slate900)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (quest.word != null && quest.word!.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    Builder(
                      builder: (context) {
                        final rawClean = _sanitizeAlpha(
                          quest.correctAnswer ?? '',
                        );
                        final len =
                            answerLength ??
                            (rawClean.length > 8 ? 8 : rawClean.length);
                        final String promptText;
                        if (isCloze) {
                          final def = quest.definition?.trim() ?? '';
                          promptText = def.isNotEmpty
                              ? 'Fill the $len-letter word meaning "$def":'
                              : 'Fill the $len-letter word that fits the blank:';
                        } else {
                          promptText = len > 0
                              ? 'Find the $len-letter synonym for "${quest.word}":'
                              : 'Spell the meaning of "${quest.word}":';
                        }
                        return Text(
                          promptText,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.slate200
                                : AppColors.slate700,
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
