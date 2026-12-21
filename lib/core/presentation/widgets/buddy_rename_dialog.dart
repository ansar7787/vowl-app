import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/buddy_edit_chip.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

export 'package:vowl/core/presentation/widgets/buddy_edit_chip.dart';

/// Clean Swiss Bento dialog for customizing or resetting a buddy's nickname.
class BuddyRenameDialog extends StatefulWidget {
  static const int minNameLength = 2;
  static const int maxNameLength = 9;

  final String mascotId;
  final String? currentNickname;

  const BuddyRenameDialog({
    super.key,
    required this.mascotId,
    this.currentNickname,
  });

  static Future<BuddyRenameResult?> show(
    BuildContext context, {
    required String mascotId,
    String? currentNickname,
  }) {
    return showDialog<BuddyRenameResult>(
      context: context,
      builder: (_) =>
          BuddyRenameDialog(mascotId: mascotId, currentNickname: currentNickname),
    );
  }

  @override
  State<BuddyRenameDialog> createState() => _BuddyRenameDialogState();
}

class _BuddyRenameDialogState extends State<BuddyRenameDialog> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  late final String _defaultName;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _defaultName = VowlAssets.getMascotName(widget.mascotId);
    final initial = widget.currentNickname?.trim().isNotEmpty == true
        ? widget.currentNickname!.trim()
        : _defaultName;
    _controller = TextEditingController(text: initial);
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _normalize(String input) =>
      input.replaceAll(RegExp(r'\s+'), ' ').trim();

  void _submit([String? overrideValue]) {
    final raw = _normalize(overrideValue ?? _controller.text);
    final clamped = raw.characters.length > BuddyRenameDialog.maxNameLength
        ? raw.characters.take(BuddyRenameDialog.maxNameLength).toString().trimRight()
        : raw;

    if (clamped.isNotEmpty &&
        clamped != _defaultName &&
        clamped.characters.length < BuddyRenameDialog.minNameLength) {
      setState(() {
        _errorText = context.tr(
          'auth.validation_name_too_short',
          fallback: 'Name is too short',
        );
      });
      return;
    }

    final resultName = (clamped.isEmpty || clamped == _defaultName) ? null : clamped;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(BuddyRenameResult(resultName));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandColor = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackActions = MediaQuery.sizeOf(context).width < 340 || textScale >= 1.35;

    final cancelButton = OutlinedButton(
      onPressed: () {
        FocusManager.instance.primaryFocus?.unfocus();
        Navigator.of(context).pop();
      },
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 44),
        backgroundColor: tokens.bentoCompartment,
        foregroundColor: tokens.textPrimary,
        side: BorderSide(color: tokens.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(context.tr('common.cancel', fallback: 'Cancel'), style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
    final saveButton = ElevatedButton(
      onPressed: () => _submit(),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(48, 44),
        elevation: 0,
        backgroundColor: AppColors.indigo600,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(context.tr('common.save', fallback: 'Save'), style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Dialog(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: tokens.border, width: 1.0)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: tokens.brandTint, border: Border.all(color: brandColor.withValues(alpha: 0.3))),
                    child: Center(child: BuddyAvatar(buddyKey: widget.mascotId, emotion: 'happy', size: 36)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr('hatching.rename_buddy_title', fallback: 'Name your buddy'),
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) => TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: true,
                  keyboardType: TextInputType.name,
                  maxLength: BuddyRenameDialog.maxNameLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  onSubmitted: (_) => _submit(),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\p{N}\s\-']", unicode: true)),
                  ],
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: _defaultName,
                    hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textTertiary),
                    filled: true,
                    fillColor: tokens.bentoCompartment,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            tooltip: context.tr('common.clear', fallback: 'Clear'),
                            icon: Icon(Icons.close_rounded, size: 18, color: tokens.textSecondary),
                            onPressed: () {
                              _controller.clear();
                              if (_errorText != null) setState(() => _errorText = null);
                            },
                          )
                        : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _errorText != null ? tokens.error : tokens.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: _errorText != null ? tokens.error : brandColor,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) {
                  final trimmed = _normalize(value.text);
                  final hasSavedCustom =
                      widget.currentNickname?.trim().isNotEmpty == true &&
                      widget.currentNickname!.trim() != _defaultName;
                  final hasEditedDiff = trimmed.isNotEmpty && trimmed != _defaultName;
                  final charCount = value.text.characters.length;
                  final atLimit = charCount >= BuddyRenameDialog.maxNameLength;

                  return Row(
                    children: [
                      Expanded(
                        child: _errorText != null
                            ? Text(_errorText!, style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: tokens.error))
                            : (hasSavedCustom || hasEditedDiff)
                            ? InkWell(
                                onTap: () => _submit(''),
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.restart_alt_rounded, size: 15, color: brandColor),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          context.tr('vowl_mascot.reset_buddy_name', fallback: 'Reset to $_defaultName', args: [_defaultName]),
                                          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: brandColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$charCount/${BuddyRenameDialog.maxNameLength}',
                        style: textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: (_errorText != null || atLimit) ? tokens.warning : tokens.textSecondary,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (stackActions) ...[
                saveButton,
                const SizedBox(height: 8),
                cancelButton,
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cancelButton),
                      const SizedBox(width: 10),
                      Expanded(child: saveButton),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
