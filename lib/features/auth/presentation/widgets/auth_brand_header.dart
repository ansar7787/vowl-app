import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_transition_cover_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Option 3 Unified 2027 Swiss Header Compartment placed flush inside the top
/// of every Auth Bento card: `[Mark] + Title/Subtitle` on the leading edge and
/// optional [trailing] pill (`[Log In | Sign Up]` or compact `Back`).
class AuthBrandCardHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leadingBadge;
  final bool heroEnabled;

  const AuthBrandCardHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leadingBadge,
    this.heroEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final brandBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leadingBadge ?? const _VowlMarkBadge(),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                  letterSpacing: -0.35,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final inner = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final shouldStack =
              trailing != null && (constraints.maxWidth < 310 || textScale >= 1.45);
          if (shouldStack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                brandBlock,
                const SizedBox(height: 10),
                trailing!,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: brandBlock),
              if (trailing != null) ...[
                const SizedBox(width: 10),
                trailing!,
              ],
            ],
          );
        },
      ),
    );

    if (!heroEnabled) return inner;
    return Hero(
      tag: 'auth_header',
      flightShuttleBuilder: (_, _, _, _, toContext) => Material(
        color: Colors.transparent,
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: toContext.widget,
        ),
      ),
      child: Material(color: Colors.transparent, child: inner),
    );
  }
}

class _VowlMarkBadge extends StatelessWidget {
  const _VowlMarkBadge();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Container(
      width: 38,
      height: 38,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border),
      ),
      child: Image.asset(
        'assets/images/vowl_logo.webp',
        cacheWidth: 144,
        cacheHeight: 144,
        fit: BoxFit.contain,
        semanticLabel: context.tr('auth.brand_logo_label', fallback: 'Vowl logo'),
        errorBuilder: (_, _, _) => Center(
          child: Text(
            'V',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: indigo,
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm 2-compartment 2027 Swiss Bento transition card (`9.5/10`) with gentle
/// emblem pulse, rotating localized progress steps, and slim `4dp` Indigo bar.
class AuthLoadingCoverCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<String>? statusSteps;

  const AuthLoadingCoverCard({
    super.key,
    required this.title,
    this.subtitle,
    this.statusSteps,
  });

  @override
  Widget build(BuildContext context) {
    return VowlTransitionCoverCard(
      title: title,
      subtitle: subtitle,
      statusSteps: statusSteps,
    );
  }
}
