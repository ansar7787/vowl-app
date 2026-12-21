import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Centered 2027 Clean-White Swiss Bento brand & headline lockup for `/welcome-setup`.
class WelcomeSetupHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const WelcomeSetupHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.border, width: 1.0),
          ),
          child: Image.asset(
            'assets/images/vowl_logo.webp',
            cacheWidth: 192,
            cacheHeight: 192,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              Icons.menu_book_rounded,
              color: indigo,
              size: 24,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          softWrap: true,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
