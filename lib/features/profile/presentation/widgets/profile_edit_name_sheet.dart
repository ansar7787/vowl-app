import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';

/// Clean Swiss Bento modal bottom sheet to update display name (`<= 190` lines).
class ProfileEditNameSheet extends StatefulWidget {
  final String currentName;

  const ProfileEditNameSheet({super.key, required this.currentName});

  static void show({
    required BuildContext context,
    required String currentName,
  }) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<ProfileBloc>(),
        child: ProfileEditNameSheet(currentName: currentName),
      ),
    );
  }

  @override
  State<ProfileEditNameSheet> createState() => _ProfileEditNameSheetState();
}

class _ProfileEditNameSheetState extends State<ProfileEditNameSheet> {
  static const int _minNameLength = 2;
  static const int _maxNameLength = 20;

  late final TextEditingController _nameController;
  late final FocusNode _focusNode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitName() {
    final normalized = _nameController.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final newName = normalized.characters.length > _maxNameLength
        ? normalized.characters.take(_maxNameLength).toString().trimRight()
        : normalized;

    if (newName.characters.length < _minNameLength) {
      setState(() {
        _errorText = context.tr(
          'auth.validation_name_too_short',
          fallback: 'Name is too short',
        );
      });
      return;
    }

    if (newName != widget.currentName.trim()) {
      context.read<ProfileBloc>().add(
        ProfileUpdateDisplayNameRequested(newName),
      );
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + bottomInset + MediaQuery.paddingOf(context).bottom,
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
                context.tr('profile.edit_name_title', fallback: 'Edit Display Name'),
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'profile.edit_name_subtitle',
                  fallback: 'Shown on your Passport & Weekly Leaderboard.',
                ),
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameController,
                focusNode: _focusNode,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                maxLength: _maxNameLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
                onSubmitted: (_) => _submitName(),
                style: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: tokens.bentoCompartment,
                  errorText: _errorText,
                  hintText: context.tr(
                    'profile.name_hint',
                    fallback: 'Enter your name',
                  ),
                  hintStyle: textTheme.bodyMedium?.copyWith(
                    color: tokens.textDisabled,
                  ),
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
                    borderSide: BorderSide(color: indigoAccent, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              VowlBentoButton(
                label: context.tr('common.save', fallback: 'Save Name'),
                backgroundColor: indigoAccent,
                onTap: _submitName,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
