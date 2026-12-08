import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Text field and scoped in-app keyboard for typing in sentence completions on hard mode.
class CompleteSentenceKeyboardInput extends StatefulWidget {
  /// Theme accent color.
  final Color color;

  /// Whether dark theme styling should be applied.
  final bool isDark;

  /// Whether typing is currently enabled (disabled once answered or in anagram phase).
  final bool enabled;

  /// Callback receiving the typed string submission.
  final ValueChanged<String> onFire;

  /// Creates a [CompleteSentenceKeyboardInput] field.
  const CompleteSentenceKeyboardInput({
    super.key,
    required this.color,
    required this.isDark,
    this.enabled = true,
    required this.onFire,
  });

  @override
  State<CompleteSentenceKeyboardInput> createState() =>
      _CompleteSentenceKeyboardInputState();
}

class _CompleteSentenceKeyboardInputState
    extends State<CompleteSentenceKeyboardInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _canSubmit = ValueNotifier<bool>(false);

  void _syncCanSubmit() {
    final next = _controller.text.trim().isNotEmpty;
    if (_canSubmit.value != next) {
      _canSubmit.value = next;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncCanSubmit);
  }

  void _submitInput() {
    if (!widget.enabled) return;
    final rawText = _controller.text.trim();
    if (rawText.isEmpty) return;

    widget.onFire(rawText);
    _controller.clear();
    _focusNode.unfocus();
  }

  @override
  void didUpdateWidget(covariant CompleteSentenceKeyboardInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _focusNode.unfocus();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_syncCanSubmit);
    _controller.dispose();
    _focusNode.dispose();
    _canSubmit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMidnight = AppTheme.isMidnight(context);

    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "TYPE THE MISSING WORD:",
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w600,
              color: widget.isDark ? Colors.white60 : Colors.black54,
              letterSpacing: 0.8,
            ),
          ),
          SizedBox(height: 10.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: widget.isDark ? Colors.grey[850] : Colors.grey[100],
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: widget.color.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('complete_sentence_input_field'),
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    keyboardType: TextInputType.none,
                    showCursor: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.none,
                    textInputAction: TextInputAction.done,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.5.sp,
                      fontWeight: FontWeight.w500,
                      color: widget.isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: "Type your answer here...",
                      hintStyle: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        color: widget.isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                    onSubmitted: (_) => _submitInput(),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Submit answer',
                  child: ScaleButton(
                    key: const Key('complete_sentence_submit_button'),
                    onTap: widget.enabled ? _submitInput : null,
                    child: Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: widget.color,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white,
                        size: 22.sp,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.enabled) ...[
            SizedBox(height: 12.h),
            InAppQwertyKeyboard(
              keyPrefix: 'complete_sentence_qwerty',
              mode: InAppKeyboardMode.phrase,
              controller: _controller,
              accentColor: widget.color,
              isDark: widget.isDark,
              isMidnight: isMidnight,
              lowercase: true,
              canSubmitListenable: _canSubmit,
              onKeyTap: (ch) => InAppQwertyKeyboard.insertText(_controller, ch),
              onBackspace: () =>
                  InAppQwertyKeyboard.deleteBackward(_controller),
              onSubmit: _submitInput,
            ),
          ],
        ],
      ),
    );
  }
}
