import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';

/// Flat, zero-gradient, zero-glow surface and typography helpers scoped to Idiom Match,
/// unified around [CategoryColors.eliteMastery].
class IdiomSurfaceStyle {
  IdiomSurfaceStyle._();

  static Color categoryAccent(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return CategoryColors.accessibleAccent(
      CategoryColors.eliteMastery,
      isDark: dark,
    );
  }

  static Color categoryTextInk(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return dark
        ? CategoryColors.accessibleAccent(
            CategoryColors.eliteMastery,
            isDark: true,
          )
        : CategoryColors.eliteMasteryDark;
  }

  static Color onCategorySolid(BuildContext context) =>
      ElitePhaseHelper.isDark(context)
      ? CategoryColors.onEliteMastery
      : Colors.white;

  static Color cardBg(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    if (!dark) return Colors.white;
    final isMidnight =
        Theme.of(context).scaffoldBackgroundColor == Colors.black;
    return isMidnight ? AppColors.midnightSurface : AppColors.slate900;
  }

  static BoxDecoration flatCard(
    BuildContext context, {
    Color? borderColor,
    double borderWidth = 1.2,
    double radius = 16,
    Color? fillColor,
  }) {
    final dark = ElitePhaseHelper.isDark(context);
    return BoxDecoration(
      color: fillColor ?? cardBg(context),
      borderRadius: BorderRadius.circular(radius.r),
      border: Border.all(
        color: borderColor ?? (dark ? AppColors.slate700 : AppColors.slate200),
        width: borderWidth,
      ),
    );
  }

  static TextStyle eyebrowStyle(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 12.sp,
    fontWeight: FontWeight.w600,
    color: color,
    letterSpacing: 0.2,
  );

  static TextStyle bodyStyle(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 14.5.sp,
    fontWeight: FontWeight.w400,
    color: color,
    height: 1.45,
  );

  /// Inline native-language translation bar with Back-to-English toggle,
  /// budget-device TTS pre-warming, and translated voice speaker button.
  static Widget translateBar(
    BuildContext context, {
    required String text,
    Key? buttonKey,
    Key? toggleKey,
    Key? translatedBoxKey,
    String? label,
    Color? accentColor,
  }) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 10.h),
      child: EliteTranslateBar(
        buttonKey: buttonKey,
        toggleKey: toggleKey,
        translatedBoxKey: translatedBoxKey,
        originalText: text,
        accentColor: accentColor ?? categoryTextInk(context),
        label: label ?? context.tr('common.translate', fallback: 'Translate'),
        backToEnglishLabel: context.tr(
          'games.idiom_match_back_to_english',
          fallback: 'Back to English',
        ),
        showTranslationLabel: context.tr(
          'games.idiom_match_show_translation',
          fallback: 'Show translation',
        ),
        minTouchTarget: 48,
        stopAudioOnToggle: true,
        preWarmOnTranslate: true,
      ),
    );
  }
}
