import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean, production-grade brand lockup and calm contextual status header
/// shared across Login, Sign Up, and Password Reset screens.
///
/// Uses Vowl's glossy Kit3 Owl mark paired with Outfit typography and a subtle,
/// motion-accessible 200ms focus transition instead of cartoon mascot popups.
class AuthBrandHeader extends StatelessWidget {
  /// Primary screen heading (e.g. "Welcome back").
  final String title;

  /// Optional focus node for a display name input (Sign Up only).
  final FocusNode? nameFocus;

  /// Optional focus node for an email address input.
  final FocusNode? emailFocus;

  /// Optional focus node for a password input.
  final FocusNode? passwordFocus;

  /// Default subtitle shown when no field holds focus.
  final String defaultSubtitle;

  /// Subtitle shown when the name field holds focus.
  final String? nameFocusedSubtitle;

  /// Subtitle shown when the email field holds focus.
  final String? emailFocusedSubtitle;

  /// Subtitle shown when the password field holds focus.
  final String? passwordFocusedSubtitle;

  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.defaultSubtitle,
    this.nameFocus,
    this.emailFocus,
    this.passwordFocus,
    this.nameFocusedSubtitle,
    this.emailFocusedSubtitle,
    this.passwordFocusedSubtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final contrastColor = isDark ? Colors.white : AppColors.slate900;

    final badgeBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.indigo950.withValues(alpha: 0.75)
              : AppColors.indigo50);
    final badgeBorder = isDark
        ? AppColors.indigo400.withValues(alpha: 0.30)
        : AppColors.indigo500.withValues(alpha: 0.22);

    final listenables = <Listenable>[?nameFocus, ?emailFocus, ?passwordFocus];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Hero(
          tag: 'auth_title',
          child: Material(
            color: Colors.transparent,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48.r,
                  height: 48.r,
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(15.r),
                    border: Border.all(color: badgeBorder, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.indigo500.withValues(
                          alpha: isDark ? 0.22 : 0.14,
                        ),
                        blurRadius: 16.r,
                        offset: Offset(0, 4.h),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/vowl_logo.webp',
                    fit: BoxFit.contain,
                    semanticLabel: context.tr(
                      'auth.brand_logo_label',
                      fallback: 'Vowl logo',
                    ),
                    errorBuilder: (_, _, _) => Center(
                      child: Text(
                        'V',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 24.sp,
                          fontWeight: FontWeight.w900,
                          color: AppColors.indigo500,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Vowl',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 36.sp,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : AppColors.slate900,
                        letterSpacing: -1.0,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 22.sp,
            fontWeight: FontWeight.w800,
            color: contrastColor,
            letterSpacing: -0.4,
            height: 1.2,
          ),
        ),
        SizedBox(height: 6.h),
        listenables.isEmpty
            ? _SubtitleRow(
                text: defaultSubtitle,
                isPrivacyCue: false,
                isDark: isDark,
              )
            : ListenableBuilder(
                listenable: Listenable.merge(listenables),
                builder: (context, _) {
                  final bool passwordFocused = passwordFocus?.hasFocus ?? false;
                  final bool emailFocused = emailFocus?.hasFocus ?? false;
                  final bool nameFocused = nameFocus?.hasFocus ?? false;

                  String activeText = defaultSubtitle;
                  if (passwordFocused && passwordFocusedSubtitle != null) {
                    activeText = passwordFocusedSubtitle!;
                  } else if (emailFocused && emailFocusedSubtitle != null) {
                    activeText = emailFocusedSubtitle!;
                  } else if (nameFocused && nameFocusedSubtitle != null) {
                    activeText = nameFocusedSubtitle!;
                  }

                  return _SubtitleRow(
                    text: activeText,
                    isPrivacyCue:
                        passwordFocused && passwordFocusedSubtitle != null,
                    isDark: isDark,
                  );
                },
              ),
      ],
    );
  }
}

class _SubtitleRow extends StatelessWidget {
  final String text;
  final bool isPrivacyCue;
  final bool isDark;

  const _SubtitleRow({
    required this.text,
    required this.isPrivacyCue,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final mutedColor = isDark ? AppColors.slate400 : AppColors.slate500;
    final cueColor = isPrivacyCue
        ? (isDark ? AppColors.indigo400 : AppColors.indigo600)
        : mutedColor;

    final row = Row(
      key: ValueKey(text),
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isPrivacyCue) ...[
          Icon(Icons.verified_user_outlined, size: 15.r, color: cueColor),
          SizedBox(width: 6.w),
        ],
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.5.sp,
              fontWeight: isPrivacyCue ? FontWeight.w600 : FontWeight.w500,
              color: cueColor,
              height: 1.35,
            ),
          ),
        ),
      ],
    );

    if (reduceMotion) return row;

    return AnimatedSwitcher(
      duration: VowlMotion.fast,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: row,
    );
  }
}
