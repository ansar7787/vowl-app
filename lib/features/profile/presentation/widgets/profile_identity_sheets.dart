import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_edit_name_sheet.dart';

/// Clean Swiss Bento photo source & display-name modal sheet helpers (`<= 145` lines).
class ProfileIdentitySheets {
  const ProfileIdentitySheets._();

  static void showImageSourceSheet({
    required BuildContext context,
    required ValueChanged<ImageSource> onPickSource,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          20 + MediaQuery.paddingOf(sheetCtx).bottom,
        ),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                sheetCtx.tr(
                  'profile.avatar_projection_title',
                  fallback: 'Profile Photo',
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sheetCtx.tr(
                  'profile.avatar_projection_subtitle',
                  fallback: 'Choose how to update your photo.',
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _SourceOptionCell(
                        icon: Icons.camera_alt_rounded,
                        accent: indigoAccent,
                        label: sheetCtx.tr(
                          'profile.source_reality_label',
                          fallback: 'Camera',
                        ),
                        subtitle: sheetCtx.tr(
                          'profile.source_reality_subtitle',
                          fallback: 'Take a photo',
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          onPickSource(ImageSource.camera);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SourceOptionCell(
                        icon: Icons.photo_library_rounded,
                        accent: emeraldAccent,
                        label: sheetCtx.tr(
                          'profile.source_memory_label',
                          fallback: 'Gallery',
                        ),
                        subtitle: sheetCtx.tr(
                          'profile.source_memory_subtitle',
                          fallback: 'Choose image',
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          onPickSource(ImageSource.gallery);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void showEditNameSheet({
    required BuildContext context,
    required String currentName,
  }) {
    ProfileEditNameSheet.show(context: context, currentName: currentName);
  }
}

class _SourceOptionCell extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceOptionCell({
    required this.icon,
    required this.accent,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
