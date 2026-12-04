import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';
import 'package:vowl/features/vocabulary/topic_vocab/domain/entities/topic_learn_quest.dart';

/// Interactive word item card for the Learn phase blueprint tree.
/// Displays word, phonetics, definition, natural collocation, TTS audio playback,
/// and 1-click on-device AI translation into the learner's native language.
class TopicWordItemCard extends StatefulWidget {
  final TopicWordDetail word;
  final Color accentColor;
  final bool isDark;
  final VocabularyTranslationRunner? translationRunnerOverride;

  const TopicWordItemCard({
    super.key,
    required this.word,
    required this.accentColor,
    required this.isDark,
    this.translationRunnerOverride,
  });

  @override
  State<TopicWordItemCard> createState() => _TopicWordItemCardState();
}

class _TopicWordItemCardState extends State<TopicWordItemCard> {
  String? _translatedDefinition;
  String? _translatedCollocation;
  String? _targetLanguageCode;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant TopicWordItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.word != widget.word.word ||
        oldWidget.word.definition != widget.word.definition ||
        oldWidget.word.collocation != widget.word.collocation) {
      _translatedDefinition = null;
      _translatedCollocation = null;
      _targetLanguageCode = null;
      _showTranslated = false;
    }
  }

  String _buildTranslatableContent() {
    final w = widget.word;
    if (w.collocation.isNotEmpty) {
      return '${w.definition}\n---\n${w.collocation}';
    }
    return w.definition.isNotEmpty ? w.definition : w.word;
  }

  void _handleTranslationComplete(String fullText, [String? languageCode]) {
    if (!mounted) return;
    final parts = fullText.split(RegExp(r'\n?---\n?'));
    final cleanCode = languageCode?.trim();
    if (cleanCode != null && cleanCode.isNotEmpty) {
      VocabularyTtsHelper.preWarm(locale: cleanCode);
    }
    setState(() {
      _translatedDefinition = parts.isNotEmpty && parts[0].isNotEmpty
          ? parts[0].trim()
          : fullText.trim();
      _translatedCollocation = parts.length > 1 && parts[1].isNotEmpty
          ? parts[1].trim()
          : null;
      if (cleanCode != null && cleanCode.isNotEmpty) {
        _targetLanguageCode = cleanCode;
      }
      _showTranslated = true;
    });
  }

  Future<void> _runOverrideTranslation() async {
    final runner = widget.translationRunnerOverride;
    if (runner == null) return;
    final result = await runner(_buildTranslatableContent());
    if (result != null) {
      _handleTranslationComplete(result.text, result.languageCode);
    }
  }

  void _toggleCachedTranslation() {
    VocabularyTtsHelper.stopAll();
    if (_showTranslated) {
      VocabularyTtsHelper.preWarm();
    } else if (_targetLanguageCode != null && _targetLanguageCode!.isNotEmpty) {
      VocabularyTtsHelper.preWarm(locale: _targetLanguageCode);
    }
    setState(() {
      _showTranslated = !_showTranslated;
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.word;
    final isDark = widget.isDark;
    final accent = widget.accentColor;

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Word, IPA + Unified Compact Audio & Translate Pill
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6.w,
                  runSpacing: 2.h,
                  children: [
                    Text(
                      w.word,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    if (w.ipa.isNotEmpty)
                      Text(
                        w.ipa,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w400,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate500,
                        ),
                      ),
                  ],
                ),
              ),
              // Unified 1-Pill Audio & Translate Tool Capsule
              Container(
                constraints: BoxConstraints(minHeight: 28.h),
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate800 : AppColors.slate100,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: isDark ? AppColors.slate700 : AppColors.slate300,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Authentic Native English Pronunciation
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5.w),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TtsSpeakerButtonWidget(
                            text: w.word,
                            color: accent,
                            size: 15.r,
                          ),
                          SizedBox(width: 3.w),
                          Text(
                            'EN',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: accent,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Vertical Hairline Separator
                    Container(
                      width: 1,
                      height: 14.h,
                      color: isDark ? AppColors.slate700 : AppColors.slate300,
                    ),
                    // 1-Click AI Offline Native Language Translate (cached 1-tap EN <-> Native toggle)
                    if (_translatedDefinition == null)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        child: widget.translationRunnerOverride != null
                            ? Semantics(
                                button: true,
                                label: 'Translate ${w.word}',
                                child: ScaleButton(
                                  debounceDuration: const Duration(
                                    milliseconds: 120,
                                  ),
                                  onTap: _runOverrideTranslation,
                                  child: Icon(
                                    Icons.translate_rounded,
                                    size: 15.r,
                                    color: isDark
                                        ? AppColors.slate300
                                        : AppColors.slate600,
                                  ),
                                ),
                              )
                            : TranslateButtonWidget(
                                originalText: _buildTranslatableContent(),
                                iconSize: 15.r,
                                iconColor: isDark
                                    ? AppColors.slate300
                                    : AppColors.slate600,
                                onTranslationComplete: (t) =>
                                    _handleTranslationComplete(t),
                                onTranslationWithLanguage: (t, code) =>
                                    _handleTranslationComplete(t, code),
                              ),
                      )
                    else
                      Semantics(
                        button: true,
                        label: _showTranslated
                            ? 'Back to English'
                            : 'Show translation',
                        child: ScaleButton(
                          debounceDuration: const Duration(milliseconds: 120),
                          onTap: _toggleCachedTranslation,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 3.h,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showTranslated
                                      ? Icons.undo_rounded
                                      : Icons.translate_rounded,
                                  size: 14.r,
                                  color: AppColors.emerald500,
                                ),
                                if (_showTranslated) ...[
                                  SizedBox(width: 2.w),
                                  Text(
                                    'EN',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.emerald500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          // English Definition
          if (w.definition.isNotEmpty) ...[
            SizedBox(height: 3.h),
            Text(
              w.definition,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
            ),
          ],

          // 1-Click AI Offline Native Translation Banner
          if (_showTranslated && _translatedDefinition != null) ...[
            SizedBox(height: 5.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: AppColors.emerald500.withValues(
                  alpha: isDark ? 0.16 : 0.08,
                ),
                borderRadius: BorderRadius.circular(6.r),
                border: Border.all(
                  color: AppColors.emerald500.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.translate_rounded,
                    size: 13.r,
                    color: AppColors.emerald500,
                  ),
                  SizedBox(width: 5.w),
                  Expanded(
                    child: Text(
                      _translatedDefinition!,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppColors.emerald400
                            : const Color(0xFF065F46),
                      ),
                    ),
                  ),
                  if (_targetLanguageCode != null &&
                      _targetLanguageCode!.isNotEmpty) ...[
                    SizedBox(width: 4.w),
                    TtsSpeakerButtonWidget(
                      text: _translatedDefinition!,
                      locale: _targetLanguageCode,
                      color: AppColors.emerald500,
                      size: 13.r,
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Natural Usage Collocation
          if (w.collocation.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.link_rounded, size: 11.r, color: accent),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: Text(
                      _showTranslated && _translatedCollocation != null
                          ? '${w.collocation} (${_translatedCollocation!})'
                          : w.collocation,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w500,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
