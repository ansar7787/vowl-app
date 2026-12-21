import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';

export 'package:vowl/features/settings/presentation/widgets/settings_tile_widgets.dart';

/// Clean Swiss uppercase section label with tracked letter-spacing (`<= 80` lines).
class SettingsSectionTitle extends StatelessWidget {
  final String title;
  final bool isDestructive;

  const SettingsSectionTitle({super.key, required this.title, this.isDestructive = false});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
      child: Text(
        title.toUpperCase(),
        softWrap: true,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: isDestructive ? tokens.error : tokens.textTertiary,
        ),
      ),
    );
  }
}

/// Flat `1dp` hairline Bento compartment grouping related settings rows.
class SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const SettingsGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (children.isEmpty) return const SizedBox.shrink();
    final spaced = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      spaced.add(children[i]);
      if (i < children.length - 1) {
        spaced.add(Divider(height: 1, thickness: 1, indent: 60, color: tokens.borderSubtle));
      }
    }
    return VowlBentoCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: spaced,
        ),
      ),
    );
  }
}
