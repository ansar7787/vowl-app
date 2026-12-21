import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Shared Clean-White Swiss Bento decoration builder for auth & setup inputs.
InputDecoration buildAuthDecoration({
  required BuildContext context,
  required Color contrastColor,
  required String hint,
  required IconData prefixIcon,
  Widget? suffixIcon,
  Widget? label,
  FloatingLabelBehavior? floatingLabelBehavior,
  EdgeInsetsGeometry? contentPadding,
}) {
  final tokens = context.tokens;
  final textTheme = Theme.of(context).textTheme;
  final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
  final isMidnight =
      context.isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

  final fill = isMidnight
      ? const Color(0xFF070B14)
      : (context.isDark ? AppColors.slate800 : tokens.surface);

  return InputDecoration(
    hintText: label != null ? null : hint,
    label: label,
    floatingLabelBehavior: floatingLabelBehavior,
    hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textTertiary),
    errorStyle: textTheme.labelSmall?.copyWith(
      color: tokens.error,
      fontWeight: FontWeight.w600,
    ),
    errorMaxLines: 3,
    isDense: true,
    prefixIcon: Icon(prefixIcon, color: tokens.textTertiary, size: 19),
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 46),
    suffixIcon: suffixIcon,
    suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 46),
    filled: true,
    fillColor: fill,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: tokens.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: tokens.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: indigo, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: tokens.error, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: tokens.error, width: 1.5),
    ),
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
  );
}
