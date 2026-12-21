import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Result returned when [BuddyRenameDialog] completes.
class BuddyRenameResult {
  final String? customNickname;
  const BuddyRenameResult(this.customNickname);
}

/// Compact Swiss Bento `EDIT` badge signaling buddy customization.
class BuddyEditChip extends StatelessWidget {
  final VoidCallback onTap;
  final EdgeInsetsGeometry? padding;

  const BuddyEditChip({super.key, required this.onTap, this.padding});

  @override
  Widget build(BuildContext context) {
    final label = context.tr('common.edit', fallback: 'Edit').toUpperCase();
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: context.tr(
        'hatching.rename_buddy_title',
        fallback: 'Name your buddy',
      ),
      child: Material(
        color: AppColors.indigo600,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: () {
            try {
              if (di.sl.isRegistered<HapticService>()) {
                di.sl<HapticService>().selection();
              }
            } catch (_) {}
            onTap();
          },
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.5,
                height: 1.15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
