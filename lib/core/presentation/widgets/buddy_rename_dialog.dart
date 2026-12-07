import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Result returned when [BuddyRenameDialog] completes.
///
/// A `null` future result indicates dismissal/cancellation; a non-null result
/// carries the sanitized custom nickname, or `null` when reset to species default.
class BuddyRenameResult {
  final String? customNickname;

  const BuddyRenameResult(this.customNickname);
}

/// Compact solid brand-filled `EDIT` badge matching the profile name badge,
/// signaling that the buddy's name can be customized.
class BuddyEditChip extends StatelessWidget {
  final VoidCallback onTap;
  final EdgeInsetsGeometry? padding;

  const BuddyEditChip({
    super.key,
    required this.onTap,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final label = context.tr('common.edit', fallback: 'Edit').toUpperCase();

    return Semantics(
      button: true,
      label: context.tr(
        'hatching.rename_buddy_title',
        fallback: 'Name your buddy',
      ),
      child: Material(
        color: AppColors.indigo600,
        borderRadius: BorderRadius.circular(5.r),
        child: InkWell(
          onTap: () {
            try {
              if (di.sl.isRegistered<HapticService>()) {
                di.sl<HapticService>().selection();
              }
            } catch (_) {}
            onTap();
          },
          borderRadius: BorderRadius.circular(5.r),
          child: Padding(
            padding:
                padding ??
                EdgeInsets.symmetric(horizontal: 5.5.w, vertical: 1.5.h),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 8.5.sp,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stateful dialog that safely owns and disposes its [TextEditingController]
/// inside [State.dispose] so route exit animations never access a disposed
/// controller.
class BuddyRenameDialog extends StatefulWidget {
  /// Minimum allowed custom buddy nickname length.
  static const int minNameLength = 2;

  /// Maximum allowed custom buddy nickname length so names fit cleanly across
  /// buddy badges, roster cards, and celebration banners without truncation.
  static const int maxNameLength = 9;

  final String mascotId;
  final String? currentNickname;

  const BuddyRenameDialog({
    super.key,
    required this.mascotId,
    this.currentNickname,
  });

  /// Shows the rename dialog and returns a [BuddyRenameResult] when saved,
  /// or `null` if cancelled/dismissed.
  static Future<BuddyRenameResult?> show(
    BuildContext context, {
    required String mascotId,
    String? currentNickname,
  }) {
    return showDialog<BuddyRenameResult>(
      context: context,
      builder: (_) => BuddyRenameDialog(
        mascotId: mascotId,
        currentNickname: currentNickname,
      ),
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
    final initial = (widget.currentNickname != null &&
            widget.currentNickname!.trim().isNotEmpty)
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
    // Disposing inside State.dispose guarantees the dialog exit transition
    // has finished before the controller is torn down.
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _normalize(String input) =>
      input.replaceAll(RegExp(r'\s+'), ' ').trim();

  void _submit([String? overrideValue]) {
    final normalizedRaw = _normalize(overrideValue ?? _controller.text);
    final clamped =
        normalizedRaw.characters.length > BuddyRenameDialog.maxNameLength
        ? normalizedRaw.characters
              .take(BuddyRenameDialog.maxNameLength)
              .toString()
              .trimRight()
        : normalizedRaw;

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

    final resultName =
        (clamped.isEmpty || clamped == _defaultName) ? null : clamped;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(BuddyRenameResult(resultName));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final surfaceColor = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.slate900 : Colors.white);
    final titleColor = isDark ? Colors.white : AppColors.slate900;
    final mutedColor = isDark ? Colors.white60 : AppColors.slate500;
    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: AlertDialog(
        scrollable: true,
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
        side: BorderSide(
          color: brandColor.withValues(alpha: isDark ? 0.25 : 0.14),
        ),
      ),
      titlePadding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 8.h),
      contentPadding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 8.h),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 8.h, 20.w, 16.h),
      title: Row(
        children: [
          Container(
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: brandColor.withValues(alpha: 0.12),
              border: Border.all(color: brandColor.withValues(alpha: 0.25)),
            ),
            child: Center(
              child: BuddyAvatar(
                buddyKey: widget.mascotId,
                emotion: 'happy',
                size: 36.r,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              context.tr(
                'hatching.rename_buddy_title',
                fallback: 'Name your buddy',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              return TextField(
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
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  }
                },
                onSubmitted: (_) => _submit(),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r"[\p{L}\p{N}\s\-']", unicode: true),
                  ),
                ],
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: _defaultName,
                  hintStyle: TextStyle(
                    fontFamily: 'Outfit',
                    color: mutedColor,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : AppColors.slate50,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                          tooltip: context.tr('common.clear', fallback: 'Clear'),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18.r,
                            color: mutedColor,
                          ),
                          onPressed: () {
                            _controller.clear();
                            if (_errorText != null) {
                              setState(() => _errorText = null);
                            }
                          },
                        )
                      : null,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: BorderSide(
                      color: _errorText != null
                          ? AppColors.rose500
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : AppColors.slate200),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: BorderSide(
                      color: _errorText != null ? AppColors.rose500 : brandColor,
                      width: 1.8,
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 6.h),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              final currentTrimmed = _normalize(value.text);
              final hasSavedCustomName =
                  widget.currentNickname != null &&
                  widget.currentNickname!.trim().isNotEmpty &&
                  widget.currentNickname!.trim() != _defaultName;
              final hasEditedDifferentName =
                  currentTrimmed.isNotEmpty && currentTrimmed != _defaultName;
              final charCount = value.text.characters.length;
              final isAtLimit = charCount >= BuddyRenameDialog.maxNameLength;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _errorText != null
                        ? Text(
                            _errorText!,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.rose500,
                            ),
                          )
                        : (hasSavedCustomName || hasEditedDifferentName)
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4.w,
                                  vertical: 4.h,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _submit(''),
                              icon: Icon(
                                Icons.restart_alt_rounded,
                                size: 15.r,
                                color: brandColor,
                              ),
                              label: Text(
                                context.tr(
                                  'vowl_mascot.reset_buddy_name',
                                  fallback: 'Reset to $_defaultName',
                                  args: [_defaultName],
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: brandColor,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '$charCount/${BuddyRenameDialog.maxNameLength}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: (_errorText != null || isAtLimit)
                          ? (isDark ? AppColors.amber400 : AppColors.amber600)
                          : mutedColor,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            Navigator.of(context).pop();
          },
          child: Text(
            context.tr('common.cancel', fallback: 'Cancel'),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w700,
              color: mutedColor,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => _submit(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.indigo500,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
          child: Text(
            context.tr('common.save', fallback: 'Save'),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
      ),
    );
  }
}
