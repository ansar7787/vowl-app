import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

export 'welcome_setup_header.dart';

/// Descriptor for one compartment inside [WelcomeGroupedPreferencesCard].
@immutable
class WelcomePreferenceItem {
  final IconData icon;
  final String label;
  final String valueText;
  final VoidCallback onTap;
  final Widget? trailingAction;

  const WelcomePreferenceItem({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.trailingAction,
  });
}

/// 2027 Clean-White Swiss Bento 2+1 compartment grid:
/// - Top tier: symmetric 50/50 side-by-side Language & Translation cells
///   bounded by a `1dp` vertical hairline (stacks cleanly at extreme scale).
/// - Bottom tier: full-width Voice Studio cell with trailing preview action.
class WelcomeGroupedPreferencesCard extends StatelessWidget {
  final WelcomePreferenceItem leftItem;
  final WelcomePreferenceItem rightItem;
  final WelcomePreferenceItem bottomItem;

  const WelcomeGroupedPreferencesCard({
    super.key,
    required this.leftItem,
    required this.rightItem,
    required this.bottomItem,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return VowlBentoCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackPair = constraints.maxWidth < 310 || textScale >= 1.6;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (stackPair) ...[
                _WelcomeFullRowCell(item: leftItem),
                Divider(height: 1, thickness: 1, color: tokens.border),
                _WelcomeFullRowCell(item: rightItem),
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _WelcomePairCell(item: leftItem)),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: tokens.border,
                      ),
                      Expanded(child: _WelcomePairCell(item: rightItem)),
                    ],
                  ),
                ),
              Divider(height: 1, thickness: 1, color: tokens.border),
              _WelcomeFullRowCell(item: bottomItem),
            ],
          );
        },
      ),
    );
  }
}

class _WelcomeIconSquare extends StatelessWidget {
  final IconData icon;

  const _WelcomeIconSquare({required this.icon});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: tokens.brandTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: indigo.withValues(alpha: 0.22),
          width: 1.0,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: indigo),
    );
  }
}

class _WelcomeLabelValue extends StatelessWidget {
  final String label;
  final String valueText;

  const _WelcomeLabelValue({required this.label, required this.valueText});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          softWrap: true,
          style: textTheme.labelMedium?.copyWith(
            fontSize: 11.5,
            letterSpacing: 0.0,
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          valueText,
          softWrap: true,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _WelcomePairCell extends StatelessWidget {
  final WelcomePreferenceItem item;

  const _WelcomePairCell({required this.item});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: '${item.label}: ${item.valueText}',
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _WelcomeIconSquare(icon: item.icon),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: tokens.textTertiary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _WelcomeLabelValue(
                label: item.label,
                valueText: item.valueText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeFullRowCell extends StatelessWidget {
  final WelcomePreferenceItem item;

  const _WelcomeFullRowCell({required this.item});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: '${item.label}: ${item.valueText}',
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _WelcomeIconSquare(icon: item.icon),
              const SizedBox(width: 12),
              Expanded(
                child: _WelcomeLabelValue(
                  label: item.label,
                  valueText: item.valueText,
                ),
              ),
              if (item.trailingAction != null) ...[
                const SizedBox(width: 8),
                item.trailingAction!,
              ],
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: tokens.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
