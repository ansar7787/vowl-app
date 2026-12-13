import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_learn_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Displays the target idiom, CEFR/register tags, natural quote with bolded
/// idiom highlight, speed-calibrated TTS playback, and native translation bar.
class IdiomXrayQuoteCard extends StatelessWidget {
  final IdiomLearnItem item;
  final int currentIndex;
  final int totalCount;
  final bool isSlowSpeed;
  final String? activeAudioSource;
  final VoidCallback onToggleSpeed;
  final VoidCallback onSpeakQuote;
  final VoidCallback onSpeakIdiom;

  const IdiomXrayQuoteCard({
    super.key,
    required this.item,
    required this.currentIndex,
    required this.totalCount,
    required this.isSlowSpeed,
    required this.activeAudioSource,
    required this.onToggleSpeed,
    required this.onSpeakQuote,
    required this.onSpeakIdiom,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);

    return RepaintBoundary(
      child: Container(
        key: const Key('idiom_xray_quote_card'),
        width: double.infinity,
        padding: EdgeInsets.all(16.r),
        decoration: IdiomSurfaceStyle.flatCard(
          context,
          borderColor: catAccent.withValues(alpha: dark ? 0.45 : 0.38),
          borderWidth: 1.5,
          radius: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _TagBadge(
                  label: '${currentIndex + 1}/$totalCount • ${item.cefr}',
                  bgColor: catAccent.withValues(alpha: 0.14),
                  textColor: catTextInk,
                ),
                _TagBadge(
                  label: item.registerTag,
                  bgColor: dark ? AppColors.slate800 : AppColors.slate100,
                  textColor: mutedInk,
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    '"${item.idiom}"',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w700,
                      color: primaryInk,
                      height: 1.28,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                _AudioActionChip(
                  key: const Key('learn_audio_button'),
                  icon: Icons.volume_up_rounded,
                  label: 'Hear',
                  isPlaying: activeAudioSource == 'idiom',
                  onTap: onSpeakIdiom,
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: dark
                    ? AppColors.slate950.withValues(alpha: 0.55)
                    : AppColors.slate50,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: dark ? AppColors.slate700 : AppColors.slate200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HighlightedQuoteText(
                    quote: item.naturalQuote,
                    idiom: item.idiom,
                    textColor: primaryInk,
                    highlightColor: catTextInk,
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _AudioActionChip(
                        key: const Key('learn_quote_audio_button'),
                        icon: Icons.record_voice_over_rounded,
                        label: 'Hear sentence',
                        isPlaying: activeAudioSource == 'quote',
                        onTap: onSpeakQuote,
                      ),
                      Semantics(
                        button: true,
                        label: isSlowSpeed
                            ? 'Playback speed Slow. Tap for Normal.'
                            : 'Playback speed Normal. Tap for Slow.',
                        child: ScaleButton(
                          key: const Key('learn_speed_toggle'),
                          onTap: onToggleSpeed,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: isSlowSpeed
                                    ? catAccent.withValues(alpha: 0.14)
                                    : (dark
                                          ? AppColors.slate800
                                          : AppColors.slate100),
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: isSlowSpeed
                                      ? catAccent
                                      : (dark
                                            ? AppColors.slate600
                                            : AppColors.slate300),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.speed_rounded,
                                    size: 16.sp,
                                    color: isSlowSpeed
                                        ? catTextInk
                                        : primaryInk,
                                  ),
                                  SizedBox(width: 6.w),
                                  Flexible(
                                    child: Text(
                                      isSlowSpeed ? 'Slow' : 'Normal',
                                      softWrap: true,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w600,
                                        color: primaryInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IdiomSurfaceStyle.translateBar(
              context,
              buttonKey: const Key('learn_quote_translate_button'),
              toggleKey: const Key('learn_quote_translate_toggle'),
              text: item.naturalQuote,
              accentColor: catTextInk,
            ),
          ],
        ),
      ),
    );
  }
}

class _TagBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _TagBadge({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        label,
        softWrap: true,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class _AudioActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPlaying;
  final VoidCallback onTap;

  const _AudioActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final dark = ElitePhaseHelper.isDark(context);
    final accent = IdiomSurfaceStyle.categoryAccent(context);
    final fg = IdiomSurfaceStyle.categoryTextInk(context);

    final iconWidget = Icon(icon, size: 18.sp, color: fg);

    return Semantics(
      button: true,
      label: label,
      child: ScaleButton(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: dark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: accent.withValues(alpha: isPlaying ? 0.9 : 0.38),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                (!reduceMotion && isPlaying)
                    ? iconWidget
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scale(
                            begin: const Offset(1.0, 1.0),
                            end: const Offset(1.16, 1.16),
                            duration: VowlMotion.fast,
                          )
                    : iconWidget,
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    label,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HighlightedQuoteText extends StatelessWidget {
  final String quote;
  final String idiom;
  final Color textColor;
  final Color highlightColor;

  const _HighlightedQuoteText({
    required this.quote,
    required this.idiom,
    required this.textColor,
    required this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final lowerQuote = quote.toLowerCase();
    final lowerIdiom = idiom.toLowerCase();
    var start = lowerIdiom.isEmpty ? -1 : lowerQuote.indexOf(lowerIdiom);
    var length = idiom.length;

    // Handle inflected head verbs in natural quotes (e.g., "bit the bullet" for "bite the bullet").
    if (start < 0 && lowerIdiom.contains(' ')) {
      final parts = idiom
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        final tail = parts.sublist(1).map(RegExp.escape).join(r'\s+');
        final pattern = RegExp(
          r"\b[a-z']+\s+" + tail + r"\b",
          caseSensitive: false,
        );
        final m = pattern.firstMatch(quote);
        if (m != null) {
          start = m.start;
          length = m.end - m.start;
        }
      }
    }

    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 15.sp,
      fontWeight: FontWeight.w400,
      color: textColor,
      height: 1.48,
    );

    if (start < 0) {
      return Text(quote, softWrap: true, style: baseStyle);
    }

    final before = quote.substring(0, start);
    final match = quote.substring(start, start + length);
    final after = quote.substring(start + length);

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: before),
          TextSpan(
            text: match,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: highlightColor,
              decoration: TextDecoration.underline,
              decorationColor: highlightColor.withValues(alpha: 0.45),
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      softWrap: true,
    );
  }
}
