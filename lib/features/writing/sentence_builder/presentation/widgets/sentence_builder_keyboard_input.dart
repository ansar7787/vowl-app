import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Text input alternative allowing users to type sentences directly with a
/// focus-activated in-app game keyboard.
class SentenceBuilderKeyboardInput extends StatefulWidget {
  /// Text editing controller managing typed sentence input.
  final TextEditingController controller;

  /// Theme accent color applied to focus borders and keyboard accents.
  final Color color;

  /// Whether the active theme is in dark mode.
  final bool isDark;

  /// Whether typing is enabled (disabled once answered or when confirm overlay is open).
  final bool enabled;

  /// Creates a [SentenceBuilderKeyboardInput] widget.
  const SentenceBuilderKeyboardInput({
    super.key,
    required this.controller,
    required this.color,
    required this.isDark,
    this.enabled = true,
  });

  @override
  State<SentenceBuilderKeyboardInput> createState() =>
      _SentenceBuilderKeyboardInputState();
}

class _SentenceBuilderKeyboardInputState
    extends State<SentenceBuilderKeyboardInput> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant SentenceBuilderKeyboardInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled && _focusNode.hasFocus) {
      _focusNode.unfocus();
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? Colors.white : AppColors.slate900;
    final hintColor = widget.isDark ? Colors.white38 : Colors.black38;
    final isFocused = _focusNode.hasFocus && widget.enabled;
    final isMidnight = AppTheme.isMidnight(context);

    return TextFieldTapRegion(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: widget.isDark
                  ? Colors.black.withValues(alpha: 0.25)
                  : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: isFocused
                    ? widget.color
                    : widget.color.withValues(alpha: 0.25),
                width: isFocused ? 2.0 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(
                    alpha: widget.isDark
                        ? (isFocused ? 0.15 : 0.05)
                        : (isFocused ? 0.12 : 0.05),
                  ),
                  blurRadius: isFocused ? 16 : 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              key: const Key('sentence_builder_text_field'),
              controller: widget.controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              minLines: 3,
              maxLines: 5,
              keyboardType: TextInputType.none,
              showCursor: true,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.none,
              textInputAction: TextInputAction.done,
              cursorColor: widget.color,
              cursorWidth: 2.0,
              cursorRadius: Radius.circular(2.r),
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: textColor,
                height: 1.4,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: "Type the complete sentence here...",
                hintStyle: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                  color: hintColor,
                  height: 1.4,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 18.w,
                  vertical: 18.h,
                ),
              ),
            ),
          ),
          if (isFocused)
            Padding(
              padding: EdgeInsets.only(top: 12.h),
              child: InAppQwertyKeyboard(
                keyPrefix: 'sentence_builder_qwerty',
                mode: InAppKeyboardMode.fullSentence,
                actionType: InAppKeyboardAction.hide,
                controller: widget.controller,
                accentColor: widget.color,
                isDark: widget.isDark,
                isMidnight: isMidnight,
                onKeyTap: (ch) =>
                    InAppQwertyKeyboard.insertText(widget.controller, ch),
                onBackspace: () =>
                    InAppQwertyKeyboard.deleteBackward(widget.controller),
                onHide: () => _focusNode.unfocus(),
              ),
            ),
        ],
      ),
    );
  }
}
