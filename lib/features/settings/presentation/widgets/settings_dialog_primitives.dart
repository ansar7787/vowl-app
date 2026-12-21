import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Responsive modal dialog container in Clean-White Swiss Bento style (`<= 235` lines).
class SettingsDialogShell extends StatelessWidget {
  final Widget child;
  final double? maxWidth;

  const SettingsDialogShell({
    super.key,
    required this.child,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final availableWidth = MediaQuery.sizeOf(context).width;
    final resolvedWidth = (availableWidth - 32).clamp(260.0, maxWidth ?? 400.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: resolvedWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.border),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Framed monochrome or semantic icon badge for Settings dialogs.
class SettingsDialogIconBadge extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;

  const SettingsDialogIconBadge({
    super.key,
    required this.icon,
    this.color,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final iconColor = color ?? tokens.textPrimary;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: Icon(icon, size: 22, color: iconColor),
    );
  }
}

/// Flat hairline-sharp primary action button for Settings dialogs.
class SettingsDialogPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final bool isLoading;

  const SettingsDialogPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fill =
        backgroundColor ??
        (context.isDark ? AppColors.indigo500 : AppColors.indigo600);

    return Material(
      color: onPressed == null || isLoading ? fill.withValues(alpha: 0.5) : fill,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Calm `1dp` hairline secondary action button for Settings dialogs.
class SettingsDialogSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const SettingsDialogSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tokens.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            softWrap: true,
            textAlign: TextAlign.center,
            style: textTheme.labelLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
