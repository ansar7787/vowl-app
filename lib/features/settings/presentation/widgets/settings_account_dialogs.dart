import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/image_utils.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialog_primitives.dart';

/// Clean-White Swiss Bento profile editor dialog (`<= 215` lines).
class EditProfileDialogContent extends StatefulWidget {
  final UserEntity user;

  const EditProfileDialogContent({super.key, required this.user});

  @override
  State<EditProfileDialogContent> createState() => _EditProfileDialogContentState();
}

class _EditProfileDialogContentState extends State<EditProfileDialogContent> {
  late final TextEditingController _nameController;
  String? _errorText;
  bool _isUploadingPhoto = false;
  String? _localPreviewPath;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.displayName ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAndCropAvatar() async {
    if (_isUploadingPhoto) return;
    setState(() => _isUploadingPhoto = true);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88);
      if (picked == null || !mounted) {
        if (mounted) setState(() => _isUploadingPhoto = false);
        return;
      }
      final croppedFile = await ImageUtils.cropToSquare(File(picked.path));
      if (!mounted) return;
      setState(() {
        _localPreviewPath = croppedFile.path;
        _isUploadingPhoto = false;
      });
      context.read<ProfileBloc>().add(ProfileUpdatePictureRequested(croppedFile.path));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      CustomSnackBar.show(
        context: context,
        message: context.tr('settings_dialogs.photo_update_failed', fallback: 'Could not update profile photo.'),
        type: CustomSnackBarType.error,
      );
    }
  }

  void _saveName() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = context.tr('settings_dialogs.name_required', fallback: 'Please enter a display name.'));
      return;
    }
    if (trimmed.length > 32) {
      setState(() => _errorText = context.tr('settings_dialogs.name_too_long', fallback: 'Display name must be 32 characters or fewer.'));
      return;
    }
    if (trimmed != (widget.user.displayName ?? '').trim()) {
      context.read<ProfileBloc>().add(ProfileUpdateDisplayNameRequested(trimmed));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return SettingsDialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('settings_dialogs.edit_profile_title', fallback: 'Edit Profile'),
            softWrap: true,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
          ),
          const SizedBox(height: 16),
          Center(
            child: InkWell(
              onTap: _pickAndCropAvatar,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: tokens.border),
                  color: tokens.bentoCompartment,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_localPreviewPath != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(File(_localPreviewPath!), width: 72, height: 72, fit: BoxFit.cover),
                      )
                    else
                      UserAvatar(photoUrl: widget.user.photoUrl, size: 72, borderRadius: 14),
                    const SizedBox(height: 6),
                    Text(
                      _isUploadingPhoto
                          ? context.tr('settings_dialogs.updating_photo', fallback: 'Updating...')
                          : context.tr('settings_dialogs.change_photo', fallback: 'Change Photo'),
                      style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: indigo),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('settings_dialogs.display_name_label', fallback: 'Display Name'),
            style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            maxLength: 32,
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            decoration: InputDecoration(
              counterText: '',
              errorText: _errorText,
              hintText: context.tr('settings_dialogs.display_name_hint', fallback: 'Your name'),
              filled: true,
              fillColor: tokens.bentoCompartment,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: tokens.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: tokens.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: indigo, width: 1.5)),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SettingsDialogSecondaryButton(
                  label: context.tr('common.cancel', fallback: 'Cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SettingsDialogPrimaryButton(
                  label: context.tr('common.save', fallback: 'Save'),
                  onPressed: _saveName,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
