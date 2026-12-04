import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color colorfb7185 = Color(0xFFFB7185);
  static const Color color8b9cf7 = Color(0xFF8B9CF7);
}

/// Modal overlay presenting payment failure details, troubleshooting tips, and retry actions.
class PremiumFailureOverlay extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onClose;
  final String? errorMessage;

  const PremiumFailureOverlay({
    super.key,
    required this.onRetry,
    required this.onClose,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);
    final borderColor = isDark
        ? AppColors.rose500.withValues(alpha: 0.35)
        : AppColors.rose500.withValues(alpha: 0.22);
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textSecondary = isDark ? AppColors.slate300 : AppColors.slate600;
    final textMuted = isDark ? AppColors.slate400 : AppColors.slate500;
    final helpBoxBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : const Color(0xFFF8FAFC);
    final helpBoxBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.slate200;
    final closeBtnBg = isDark
        ? AppColors.slate800.withValues(alpha: 0.6)
        : const Color(0xFFF1F5F9);
    final closeBtnBorder = isDark ? AppColors.slate700 : AppColors.slate200;

    Widget iconWidget = Container(
      width: 86.r,
      height: 86.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [_LocalPalette.colorfb7185, AppColors.rose700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFFE11D48,
            ).withValues(alpha: isDark ? 0.45 : 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.4)
              : AppColors.rose500.withValues(alpha: 0.35),
          width: 2,
        ),
      ),
      child: Icon(LucideIcons.alertTriangle, color: Colors.white, size: 40.r),
    );

    if (!reduceMotion) {
      iconWidget = iconWidget.animate().scale(
        duration: 500.ms,
        curve: Curves.elasticOut,
      );
    }

    Widget titleWidget = ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: isDark
            ? const [_LocalPalette.colorfb7185, AppColors.rose500]
            : const [Color(0xFFE11D48), Color(0xFFBE123C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: Text(
        context.tr('premium.failure_title', fallback: 'TRANSACTION FAILED'),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 24.sp,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          letterSpacing: 0.5,
          height: 1.2,
        ),
      ),
    );

    if (!reduceMotion) {
      titleWidget = titleWidget
          .animate()
          .fadeIn(duration: 500.ms)
          .slideY(begin: 0.2, end: 0);
    }

    Widget? errorWidget;
    if (errorMessage != null && errorMessage!.isNotEmpty) {
      errorWidget = Padding(
        padding: EdgeInsets.only(bottom: 16.h),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.red900.withValues(alpha: 0.35)
                : AppColors.red50,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: isDark
                  ? AppColors.rose500.withValues(alpha: 0.3)
                  : AppColors.rose500.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              color: isDark ? _LocalPalette.colorfb7185 : AppColors.rose700,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      if (!reduceMotion) {
        errorWidget = errorWidget.animate().fadeIn(delay: 200.ms);
      }
    }

    Widget bodyWidget = Text(
      errorMessage == null
          ? context.tr(
              'premium.failure_body_default',
              fallback:
                  'The payment could not be completed. Please try again or use another payment method.',
            )
          : context.tr(
              'premium.failure_body_retry_hint',
              fallback: 'Please try again or use another payment method.',
            ),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 14.sp,
        color: textSecondary,
        height: 1.4,
        fontWeight: FontWeight.w400,
      ),
    );

    if (!reduceMotion) {
      bodyWidget = bodyWidget.animate().fadeIn(delay: 300.ms);
    }

    Widget helpWidget = Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: helpBoxBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: helpBoxBorder),
      ),
      child: Column(
        children: [
          Text(
            context.tr('premium.need_help', fallback: 'Need help?'),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.5.sp,
              color: textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4.h),
          GestureDetector(
            onTap: () {
              final uri = Uri(
                scheme: 'mailto',
                path: 'support@vowl.app',
                queryParameters: {
                  'subject': 'Premium Payment Issue',
                  'body':
                      'Hi, I made a payment but my premium was not activated. Please help.',
                },
              );
              try {
                launchUrl(uri).catchError((_) => false);
              } catch (_) {}
            },
            child: Text(
              'support@vowl.app',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                color: isDark ? _LocalPalette.color8b9cf7 : AppColors.indigo600,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: isDark
                    ? _LocalPalette.color8b9cf7
                    : AppColors.indigo600,
              ),
            ),
          ),
        ],
      ),
    );

    if (!reduceMotion) {
      helpWidget = helpWidget.animate().fadeIn(delay: 400.ms);
    }

    Widget buttonsWidget = Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: context.tr('common.close', fallback: 'Close'),
            child: ScaleButton(
              onTap: onClose,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 14.h),
                decoration: BoxDecoration(
                  color: closeBtnBg,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: closeBtnBorder),
                ),
                child: Text(
                  context.tr('common.close', fallback: 'Close').toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.sp,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 2,
          child: Semantics(
            button: true,
            label: context.tr('premium.retry_button', fallback: 'RETRY'),
            child: ScaleButton(
              onTap: onRetry,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 14.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF43F5E), Color(0xFFBE123C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFFE11D48,
                      ).withValues(alpha: isDark ? 0.4 : 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.refreshCw,
                      size: 14.sp,
                      color: Colors.white,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        context
                            .tr('premium.retry_button', fallback: 'RETRY')
                            .toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5.sp,
                          letterSpacing: 1.0,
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
    );

    if (!reduceMotion) {
      buttonsWidget = buttonsWidget.animate().fadeIn(delay: 500.ms);
    }

    Widget content = Container(
      padding: EdgeInsets.all(AppSpacing.cardSpacious),
      margin: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? AppColors.rose500.withValues(alpha: 0.15)
                : AppColors.rose500.withValues(alpha: 0.08),
            blurRadius: isDark ? 50 : 32,
            spreadRadius: isDark ? 10 : 2,
            offset: isDark ? Offset.zero : const Offset(0, 10),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              label: context.tr(
                'premium.failure_title',
                fallback: 'TRANSACTION FAILED',
              ),
              child: iconWidget,
            ),
            SizedBox(height: 24.h),
            titleWidget,
            SizedBox(height: 12.h),
            // ignore: use_null_aware_elements
            if (errorWidget != null) errorWidget,
            bodyWidget,
            SizedBox(height: 16.h),
            helpWidget,
            SizedBox(height: 28.h),
            buttonsWidget,
          ],
        ),
      ),
    );

    if (!reduceMotion) {
      content = content.animate().fade().scale(
        begin: const Offset(0.95, 0.95),
        curve: Curves.easeOutCubic,
        duration: 400.ms,
      );
    }

    return content;
  }
}
