import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact filled brand-colored `Edit` pill beside Buddy name on `/hatching`.
class HatchingBrandEditPill extends StatelessWidget {
  final String label;
  final Color fill;
  final VoidCallback onTap;

  const HatchingBrandEditPill({
    super.key,
    required this.label,
    required this.fill,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('hatching.rename', fallback: 'Edit buddy name'),
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 24),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            alignment: Alignment.center,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared KPI compartment cell used in [HatchingRevealCard]'s bottom 50/50 row.
class HatchingKpiCell extends StatelessWidget {
  final String eyebrow;
  final Widget valueChild;
  final String? actionText;
  final Color? actionColor;
  final String? semanticsLabel;
  final VoidCallback? onTap;

  const HatchingKpiCell({
    super.key,
    required this.eyebrow,
    required this.valueChild,
    this.actionText,
    this.actionColor,
    this.semanticsLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  eyebrow,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (actionText != null) ...[
                const SizedBox(width: 6),
                Text(
                  actionText!,
                  style: textTheme.labelSmall?.copyWith(
                    color: actionColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          valueChild,
        ],
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// Compact hairline `Listen` capsule aligned inside the Voice Intro header.
class HatchingListenPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color indigo;
  final Color activeFill;
  final bool filled;
  final VoidCallback onTap;

  const HatchingListenPill({
    super.key,
    required this.icon,
    required this.label,
    required this.indigo,
    required this.activeFill,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: filled ? activeFill : tokens.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 30),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: filled ? activeFill : tokens.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: filled ? Colors.white : indigo),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: filled ? Colors.white : indigo,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
