import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_practice_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/tts_speak_icon.dart';

/// Live sentence-in-context card with 1.0x / 0.7x audio playback controls
/// for the Practice phase ("Sound-Beat Chunk Forge").
class PracticeSentenceHeader extends StatelessWidget {
  final SpeedSpellingPracticeItem item;
  final List<int?> placedPoolIndices;
  final bool isVerifiedCorrect;
  final bool isSlowAudio;
  final VoidCallback onPlayWord;
  final VoidCallback onToggleSpeed;

  const PracticeSentenceHeader({
    super.key,
    required this.item,
    required this.placedPoolIndices,
    required this.isVerifiedCorrect,
    required this.isSlowAudio,
    required this.onPlayWord,
    required this.onToggleSpeed,
  });

  String _builtPreviewWord() {
    final buffer = StringBuffer();
    for (var i = 0; i < item.soundBeats.length; i++) {
      final poolIdx = i < placedPoolIndices.length
          ? placedPoolIndices[i]
          : null;
      if (poolIdx != null && poolIdx < item.chunkPool.length) {
        buffer.write(item.chunkPool[poolIdx]);
      } else {
        buffer.write('_');
      }
    }
    return buffer.toString();
  }

  Widget _buildLiveSentence(Color primaryInk, Color accentInk) {
    final raw = item.contextSentence.isNotEmpty
        ? item.contextSentence
        : 'Listen and snap each sound chunk below.';
    final marker = raw.indexOf('____');
    if (marker == -1) {
      return Text(
        raw,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
          color: primaryInk,
          height: 1.4,
        ),
      );
    }
    final built = _builtPreviewWord();
    final hasAnyChunk = placedPoolIndices.any((idx) => idx != null);
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
          color: primaryInk,
          height: 1.4,
        ),
        children: [
          TextSpan(text: raw.substring(0, marker)),
          TextSpan(
            text: hasAnyChunk ? built : '____',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: hasAnyChunk ? accentInk : primaryInk,
              decoration: isVerifiedCorrect
                  ? TextDecoration.none
                  : TextDecoration.underline,
            ),
          ),
          TextSpan(text: raw.substring(marker + 4)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      CategoryColors.accessibleAccent(
        CategoryColors.eliteMastery,
        isDark: true,
      ),
      CategoryColors.eliteMasteryDark,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: ElitePhaseHelper.cardDecoration(
        context,
        borderAccent: CategoryColors.eliteMastery,
        borderWidth: 1.4,
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              _PracticeTag(
                label: 'CEFR ${item.cefr}',
                bg: CategoryColors.eliteMastery.withValues(alpha: 0.14),
                fg: categoryInk,
              ),
              _PracticeTag(
                label: item.spellingRule,
                bg: dark ? AppColors.slate800 : AppColors.slate100,
                fg: ElitePhaseHelper.secondaryInk(context),
              ),
              _PracticeTag(
                label: item.difficultyTier,
                bg: AppColors.emerald500.withValues(alpha: 0.12),
                fg: emeraldInk,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Listen and build the missing word:',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: mutedInk,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    _buildLiveSentence(
                      primaryInk,
                      isVerifiedCorrect ? emeraldInk : categoryInk,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Semantics(
                button: true,
                label: isSlowAudio ? 'Slow speed active' : 'Normal speed',
                child: ScaleButton(
                  key: const Key('practice_speed_toggle'),
                  onTap: onToggleSpeed,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSlowAudio
                          ? CategoryColors.eliteMastery.withValues(
                              alpha: dark ? 0.22 : 0.14,
                            )
                          : (dark ? AppColors.slate800 : AppColors.slate100),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isSlowAudio
                            ? CategoryColors.eliteMastery
                            : (dark ? AppColors.slate700 : AppColors.slate300),
                      ),
                    ),
                    child: Text(
                      isSlowAudio ? '0.7x' : '1.0x',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: isSlowAudio ? categoryInk : primaryInk,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              Semantics(
                button: true,
                label: 'Hear word pronunciation',
                child: ScaleButton(
                  key: const Key('practice_audio_button'),
                  onTap: onPlayWord,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: dark
                          ? CategoryColors.eliteMastery
                          : CategoryColors.eliteMasteryDark,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: SpeedSpellingSpeakIcon(
                      size: 22.r,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (item.contextSentence.trim().isNotEmpty) ...[
            SizedBox(height: 8.h),
            PhaseTranslateBar(
              buttonKey: const Key('practice_sentence_translate_button'),
              toggleKey: const Key('practice_sentence_translate_toggle'),
              originalText: item.contextSentence.replaceAll(
                '____',
                isVerifiedCorrect ? item.word : '...',
              ),
              accentColor: categoryInk,
              label: 'Translate sentence',
              minTouchTarget: 48,
              stopAudioOnToggle: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _PracticeTag extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _PracticeTag({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
