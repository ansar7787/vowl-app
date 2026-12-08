import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Layout mode for [InAppQwertyKeyboard].
enum InAppKeyboardMode {
  /// Compact 3-row A–Z layout for single-word spelling & Arena duels.
  compactLetters,

  /// 3-row A–Z + bottom row (`'` / `space` / `-`) for idioms & phrasal verbs.
  phrase,

  /// Full modern 4-row sentence keyboard with Shift/Caps, `123` symbols layer,
  /// quick punctuation, Spacebar, and action key.
  fullSentence,
}

/// Primary bottom-right action button behavior for [InAppKeyboardMode.fullSentence].
enum InAppKeyboardAction {
  /// Submits the current answer (`onSubmit`).
  submit,

  /// Dismisses/collapses the in-app keyboard (`onHide`).
  hide,

  /// Inserts a newline `\n`.
  newline,
}

enum _ShiftState { off, single, locked }

/// Shared modern in-app QWERTY keyboard strictly scoped to Vowl game screens
/// and game mechanics.
///
/// Renders deterministically inside the viewport with zero OS IME latency,
/// preventing OS keyboard height jumps and autocomplete answer leaks while
/// keeping non-game flows (Auth, Profile, Settings, Search, Translation) native.
class InAppQwertyKeyboard extends StatefulWidget {
  final ValueChanged<String> onKeyTap;
  final VoidCallback onBackspace;
  final VoidCallback? onSubmit;
  final VoidCallback? onHide;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final bool canSubmit;
  final ValueListenable<bool>? canSubmitListenable;
  final bool enabled;
  final bool isDark;
  final bool isMidnight;
  final bool lowercase;
  final String keyPrefix;
  final InAppKeyboardMode mode;
  final InAppKeyboardAction actionType;
  final Color accentColor;
  final bool autoCapitalizeSentences;
  final bool enableDoubleSpacePeriod;
  final bool showQuickPunctuationBar;
  final bool showKeyPreview;

  const InAppQwertyKeyboard({
    super.key,
    required this.onKeyTap,
    required this.onBackspace,
    this.onSubmit,
    this.onHide,
    this.controller,
    this.onChanged,
    this.canSubmit = false,
    this.canSubmitListenable,
    this.enabled = true,
    required this.isDark,
    this.isMidnight = false,
    this.lowercase = false,
    this.keyPrefix = 'qwerty_key',
    this.mode = InAppKeyboardMode.compactLetters,
    this.actionType = InAppKeyboardAction.submit,
    this.accentColor = AppColors.indigo500,
    this.autoCapitalizeSentences = true,
    this.enableDoubleSpacePeriod = true,
    this.showQuickPunctuationBar = true,
    this.showKeyPreview = true,
  });

  /// Inserts [text] cleanly at the current cursor/selection of [controller]
  /// and notifies [onChanged] with the updated full string.
  static void insertText(
    TextEditingController controller,
    String text, {
    ValueChanged<String>? onChanged,
  }) {
    final current = controller.text;
    final sel = controller.selection;
    final rawStart = sel.isValid ? sel.start : current.length;
    final rawEnd = sel.isValid ? sel.end : current.length;
    final start = rawStart.clamp(0, current.length);
    final end = rawEnd.clamp(start, current.length);
    final nextText = current.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
    onChanged?.call(nextText);
  }

  /// Deletes the selected range or character immediately before the cursor in
  /// [controller], notifying [onChanged] with the updated full string.
  static void deleteBackward(
    TextEditingController controller, {
    ValueChanged<String>? onChanged,
  }) {
    final current = controller.text;
    if (current.isEmpty) return;
    final sel = controller.selection;
    final rawStart = sel.isValid ? sel.start : current.length;
    final rawEnd = sel.isValid ? sel.end : current.length;
    final start = rawStart.clamp(0, current.length);
    final end = rawEnd.clamp(start, current.length);
    if (start != end) {
      final nextText = current.replaceRange(start, end, '');
      controller.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: start),
      );
      onChanged?.call(nextText);
      return;
    }
    if (start <= 0) return;
    final nextText = current.replaceRange(start - 1, start, '');
    controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start - 1),
    );
    onChanged?.call(nextText);
  }

  /// Returns `true` if sentence-start capitalization should be armed for [controller].
  static bool shouldAutoCapitalize(TextEditingController? controller) {
    if (controller == null) return true;
    final text = controller.text;
    if (text.isEmpty) return true;
    final sel = controller.selection;
    final cursor = (sel.isValid ? sel.start : text.length).clamp(0, text.length);
    if (cursor == 0) return true;
    final before = text.substring(0, cursor);
    if (before.endsWith('\n')) return true;
    return RegExp(r'[.!?]\s+$').hasMatch(before);
  }

  @override
  State<InAppQwertyKeyboard> createState() => _InAppQwertyKeyboardState();
}

class _InAppQwertyKeyboardState extends State<InAppQwertyKeyboard> {
  static const List<String> _row1 = [
    'Q',
    'W',
    'E',
    'R',
    'T',
    'Y',
    'U',
    'I',
    'O',
    'P',
  ];
  static const List<String> _row2 = [
    'A',
    'S',
    'D',
    'F',
    'G',
    'H',
    'J',
    'K',
    'L',
  ];
  static const List<String> _row3 = ['Z', 'X', 'C', 'V', 'B', 'N', 'M'];

  static const List<String> _numRow1 = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '0',
  ];
  static const List<String> _symRow2 = [
    '-',
    '/',
    ':',
    ';',
    '(',
    ')',
    '\$',
    '&',
    '@',
    '"',
  ];
  static const List<String> _symRow3 = ["'", ',', '.', '?', '!', '_', '+'];
  static const List<String> _quickPunctuation = ["'", ',', '.', '?', '!', '-'];

  final ValueNotifier<_ShiftState> _shiftNotifier = ValueNotifier(
    _ShiftState.off,
  );
  final ValueNotifier<bool> _symbolsNotifier = ValueNotifier(false);
  DateTime? _lastShiftTap;
  DateTime? _lastSpaceTap;

  bool get _isFullSentence => widget.mode == InAppKeyboardMode.fullSentence;

  bool get _effectiveCanSubmit =>
      widget.canSubmitListenable?.value ?? widget.canSubmit;

  bool get _isUppercaseDisplay {
    if (_isFullSentence) {
      return _shiftNotifier.value != _ShiftState.off;
    }
    return !widget.lowercase;
  }

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_syncAutoCapFromController);
    if (_isFullSentence && widget.autoCapitalizeSentences) {
      if (InAppQwertyKeyboard.shouldAutoCapitalize(widget.controller)) {
        _shiftNotifier.value = _ShiftState.single;
      }
    }
  }

  @override
  void didUpdateWidget(covariant InAppQwertyKeyboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_syncAutoCapFromController);
      widget.controller?.addListener(_syncAutoCapFromController);
    }
    if (oldWidget.mode != widget.mode ||
        oldWidget.autoCapitalizeSentences != widget.autoCapitalizeSentences) {
      if (_isFullSentence && widget.autoCapitalizeSentences) {
        _syncAutoCapFromController();
      } else if (!_isFullSentence) {
        _shiftNotifier.value = _ShiftState.off;
        _symbolsNotifier.value = false;
      }
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_syncAutoCapFromController);
    _shiftNotifier.dispose();
    _symbolsNotifier.dispose();
    super.dispose();
  }

  void _syncAutoCapFromController() {
    if (!mounted || !_isFullSentence || !widget.autoCapitalizeSentences) {
      return;
    }
    if (_shiftNotifier.value == _ShiftState.locked) return;
    final shouldCap = InAppQwertyKeyboard.shouldAutoCapitalize(
      widget.controller,
    );
    _shiftNotifier.value = shouldCap ? _ShiftState.single : _ShiftState.off;
  }

  void _hapticLight() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
  }

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _triggerLetter(String letter) {
    if (!widget.enabled) return;
    _hapticLight();
    final emitUpper =
        _isFullSentence && _shiftNotifier.value != _ShiftState.off;
    final emitted = emitUpper ? letter.toUpperCase() : letter.toLowerCase();
    widget.onKeyTap(emitted);
    if (_isFullSentence && _shiftNotifier.value == _ShiftState.single) {
      _shiftNotifier.value = _ShiftState.off;
    }
  }

  void _triggerRawChar(String char) {
    if (!widget.enabled) return;
    _hapticLight();

    if (char == ' ' &&
        _isFullSentence &&
        widget.enableDoubleSpacePeriod &&
        widget.controller != null) {
      final now = DateTime.now();
      final ctrl = widget.controller!;
      final sel = ctrl.selection;
      final cursor = (sel.isValid ? sel.start : ctrl.text.length).clamp(
        0,
        ctrl.text.length,
      );
      if (_lastSpaceTap != null &&
          now.difference(_lastSpaceTap!) < const Duration(milliseconds: 380) &&
          cursor >= 2) {
        final beforeCursor = ctrl.text.substring(0, cursor);
        if (beforeCursor.endsWith(' ') &&
            !beforeCursor.endsWith('  ') &&
            !beforeCursor.endsWith('. ') &&
            !beforeCursor.endsWith('! ') &&
            !beforeCursor.endsWith('? ') &&
            RegExp(r'[A-Za-z0-9]$').hasMatch(
              beforeCursor.substring(0, beforeCursor.length - 1),
            )) {
          final nextText = ctrl.text.replaceRange(cursor - 1, cursor, '. ');
          ctrl.value = TextEditingValue(
            text: nextText,
            selection: TextSelection.collapsed(offset: cursor + 1),
          );
          widget.onChanged?.call(nextText);
          _lastSpaceTap = null;
          if (widget.autoCapitalizeSentences &&
              _shiftNotifier.value != _ShiftState.locked) {
            _shiftNotifier.value = _ShiftState.single;
          }
          return;
        }
      }
      _lastSpaceTap = now;
    } else {
      _lastSpaceTap = null;
    }

    widget.onKeyTap(char);
    if (_isFullSentence &&
        widget.autoCapitalizeSentences &&
        _shiftNotifier.value != _ShiftState.locked &&
        char == '\n') {
      _shiftNotifier.value = _ShiftState.single;
    }
  }

  void _triggerBackspace() {
    if (!widget.enabled) return;
    _hapticLight();
    widget.onBackspace();
    if (_isFullSentence && widget.autoCapitalizeSentences) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncAutoCapFromController();
      });
    }
  }

  void _triggerSubmit() {
    if (!widget.enabled || !_effectiveCanSubmit || widget.onSubmit == null) {
      return;
    }
    _hapticSelection();
    widget.onSubmit!();
  }

  void _triggerHide() {
    if (!widget.enabled) return;
    _hapticSelection();
    if (widget.onHide != null) {
      widget.onHide!();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  void _handleShiftTap() {
    if (!widget.enabled) return;
    _hapticSelection();
    final now = DateTime.now();
    final isDoubleTap =
        _lastShiftTap != null &&
        now.difference(_lastShiftTap!) < const Duration(milliseconds: 350);
    _lastShiftTap = now;

    if (isDoubleTap) {
      _shiftNotifier.value = _shiftNotifier.value == _ShiftState.locked
          ? _ShiftState.off
          : _ShiftState.locked;
      return;
    }

    switch (_shiftNotifier.value) {
      case _ShiftState.off:
        _shiftNotifier.value = _ShiftState.single;
        break;
      case _ShiftState.single:
      case _ShiftState.locked:
        _shiftNotifier.value = _ShiftState.off;
        break;
    }
  }

  void _handleShiftLongPress() {
    if (!widget.enabled) return;
    _hapticSelection();
    _shiftNotifier.value = _shiftNotifier.value == _ShiftState.locked
        ? _ShiftState.off
        : _ShiftState.locked;
  }

  void _toggleSymbols() {
    if (!widget.enabled) return;
    _hapticSelection();
    _symbolsNotifier.value = !_symbolsNotifier.value;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMidnight = widget.isMidnight;
    final accent = widget.accentColor;

    final containerBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final keyBg = isMidnight
        ? AppColors.slate800
        : (isDark ? AppColors.slate800 : Colors.white);
    final keyBorder = isMidnight
        ? Colors.white.withValues(alpha: 0.14)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate300);
    final keyShadow = isDark
        ? Colors.black.withValues(alpha: 0.45)
        : AppColors.slate400.withValues(alpha: 0.35);
    final keyText = isDark ? Colors.white : AppColors.slate900;
    final actionBg = isMidnight
        ? AppColors.slate900
        : (isDark ? AppColors.slate700 : AppColors.slate200);

    final keyboardShell = Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.slate200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isFullSentence && widget.showQuickPunctuationBar) ...[
            _buildQuickPunctuationBar(
              keyBg: keyBg,
              keyBorder: keyBorder,
              keyText: keyText,
              actionBg: actionBg,
              accent: accent,
              isDark: isDark,
            ),
            SizedBox(height: 6.h),
          ],
          ListenableBuilder(
            listenable: Listenable.merge([_shiftNotifier, _symbolsNotifier]),
            builder: (context, _) {
              if (_isFullSentence && _symbolsNotifier.value) {
                return _buildSymbolsRows(
                  keyBg: keyBg,
                  keyBorder: keyBorder,
                  keyShadow: keyShadow,
                  keyText: keyText,
                  actionBg: actionBg,
                  accent: accent,
                );
              }
              return _buildQwertyRows(
                keyBg: keyBg,
                keyBorder: keyBorder,
                keyShadow: keyShadow,
                keyText: keyText,
                actionBg: actionBg,
                accent: accent,
              );
            },
          ),
          if (widget.mode == InAppKeyboardMode.phrase) ...[
            SizedBox(height: 5.h),
            _buildPhraseBottomRow(
              keyBg: keyBg,
              keyBorder: keyBorder,
              keyShadow: keyShadow,
              keyText: keyText,
              accent: accent,
            ),
          ] else if (_isFullSentence) ...[
            SizedBox(height: 5.h),
            _buildFullSentenceBottomRow(
              keyBg: keyBg,
              keyBorder: keyBorder,
              keyShadow: keyShadow,
              keyText: keyText,
              actionBg: actionBg,
              accent: accent,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );

    return RepaintBoundary(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: keyboardShell,
        ),
      ),
    );
  }

  Widget _buildQuickPunctuationBar({
    required Color keyBg,
    required Color keyBorder,
    required Color keyText,
    required Color actionBg,
    required Color accent,
    required bool isDark,
  }) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: _quickPunctuation
                .map(
                  (ch) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: Semantics(
                        button: true,
                        label: _charSemanticLabel(ch),
                        child: Material(
                          color: keyBg.withValues(alpha: isDark ? 0.72 : 0.85),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7.r),
                            side: BorderSide(color: keyBorder, width: 0.7),
                          ),
                          child: InkWell(
                            key: Key(
                              '${widget.keyPrefix}_quick_${_charKeySuffix(ch)}',
                            ),
                            splashFactory: InkRipple.splashFactory,
                            onTap: widget.enabled
                                ? () => _triggerRawChar(ch)
                                : null,
                            borderRadius: BorderRadius.circular(7.r),
                            child: SizedBox(
                              height: math.max(28.0, 28.h),
                              child: Center(
                                child: Text(
                                  ch,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w700,
                                    color: keyText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (widget.actionType != InAppKeyboardAction.hide) ...[
          SizedBox(width: 4.w),
          Semantics(
            button: true,
            label: 'Hide keyboard',
            child: Material(
              color: actionBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7.r),
                side: BorderSide(color: keyBorder, width: 0.7),
              ),
              child: InkWell(
                key: Key('${widget.keyPrefix}_collapse'),
                splashFactory: InkRipple.splashFactory,
                onTap: widget.enabled ? _triggerHide : null,
                borderRadius: BorderRadius.circular(7.r),
                child: SizedBox(
                  width: math.max(36.0, 38.w),
                  height: math.max(28.0, 28.h),
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: 16.sp,
                    color: accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitActionKey({
    required Color actionBg,
    required Color keyBorder,
    required Color keyShadow,
    required Color accent,
    required bool isDark,
  }) {
    Widget buildFor(bool canSubmit) {
      return _KeyboardActionKey(
        key: Key('${widget.keyPrefix}_submit'),
        semanticLabel: 'Submit',
        icon: LucideIcons.check,
        bgColor: canSubmit ? accent : actionBg,
        borderColor: canSubmit ? accent : keyBorder,
        shadowColor: keyShadow,
        iconColor: canSubmit
            ? Colors.white
            : (isDark ? AppColors.slate400 : AppColors.slate500),
        onTap: _triggerSubmit,
      );
    }

    final listenable = widget.canSubmitListenable;
    if (listenable == null) {
      return buildFor(widget.canSubmit);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: listenable,
      builder: (_, canSubmit, _) => buildFor(canSubmit),
    );
  }

  Widget _buildQwertyRows({
    required Color keyBg,
    required Color keyBorder,
    required Color keyShadow,
    required Color keyText,
    required Color actionBg,
    required Color accent,
  }) {
    final isDark = widget.isDark;
    final showUpper = _isUppercaseDisplay;
    final shiftActive = _shiftNotifier.value != _ShiftState.off;
    final shiftLocked = _shiftNotifier.value == _ShiftState.locked;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: _row1
              .map(
                (letter) => Expanded(
                  flex: 10,
                  child: _KeyboardCharKey(
                    key: Key('${widget.keyPrefix}_${letter.toLowerCase()}'),
                    label: showUpper ? letter : letter.toLowerCase(),
                    semanticLabel: letter,
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    shadowColor: keyShadow,
                    textColor: keyText,
                    accentColor: accent,
                    showPreview: widget.showKeyPreview,
                    enabled: widget.enabled,
                    onTap: () => _triggerLetter(letter),
                  ),
                ),
              )
              .toList(),
        ),
        SizedBox(height: 5.h),
        Row(
          children: [
            const Spacer(flex: 5),
            ..._row2.map(
              (letter) => Expanded(
                flex: 10,
                child: _KeyboardCharKey(
                  key: Key('${widget.keyPrefix}_${letter.toLowerCase()}'),
                  label: showUpper ? letter : letter.toLowerCase(),
                  semanticLabel: letter,
                  keyBg: keyBg,
                  borderColor: keyBorder,
                  shadowColor: keyShadow,
                  textColor: keyText,
                  accentColor: accent,
                  showPreview: widget.showKeyPreview,
                  enabled: widget.enabled,
                  onTap: () => _triggerLetter(letter),
                ),
              ),
            ),
            const Spacer(flex: 5),
          ],
        ),
        SizedBox(height: 5.h),
        Row(
          children: [
            if (_isFullSentence)
              Expanded(
                flex: 15,
                child: _KeyboardActionKey(
                  key: Key('${widget.keyPrefix}_shift'),
                  semanticLabel: shiftLocked
                      ? 'Caps Lock active'
                      : (shiftActive ? 'Shift active' : 'Shift'),
                  icon: shiftLocked
                      ? Icons.keyboard_capslock_rounded
                      : (shiftActive
                            ? Icons.arrow_upward_rounded
                            : LucideIcons.arrowBigUp),
                  bgColor: shiftActive ? accent : actionBg,
                  borderColor: shiftActive ? accent : keyBorder,
                  shadowColor: keyShadow,
                  iconColor: shiftActive ? Colors.white : keyText,
                  onTap: _handleShiftTap,
                  onLongPress: _handleShiftLongPress,
                ),
              )
            else if (widget.onSubmit != null)
              Expanded(
                flex: 15,
                child: _buildSubmitActionKey(
                  actionBg: actionBg,
                  keyBorder: keyBorder,
                  keyShadow: keyShadow,
                  accent: accent,
                  isDark: isDark,
                ),
              )
            else
              const Spacer(flex: 15),
            ..._row3.map(
              (letter) => Expanded(
                flex: 10,
                child: _KeyboardCharKey(
                  key: Key('${widget.keyPrefix}_${letter.toLowerCase()}'),
                  label: showUpper ? letter : letter.toLowerCase(),
                  semanticLabel: letter,
                  keyBg: keyBg,
                  borderColor: keyBorder,
                  shadowColor: keyShadow,
                  textColor: keyText,
                  accentColor: accent,
                  showPreview: widget.showKeyPreview,
                  enabled: widget.enabled,
                  onTap: () => _triggerLetter(letter),
                ),
              ),
            ),
            Expanded(
              flex: 15,
              child: _KeyboardActionKey(
                key: Key('${widget.keyPrefix}_backspace'),
                semanticLabel: 'Backspace',
                icon: LucideIcons.delete,
                bgColor: actionBg,
                borderColor: keyBorder,
                shadowColor: keyShadow,
                iconColor: keyText,
                enableRepeat: true,
                onTap: _triggerBackspace,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSymbolsRows({
    required Color keyBg,
    required Color keyBorder,
    required Color keyShadow,
    required Color keyText,
    required Color actionBg,
    required Color accent,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: _numRow1
              .map(
                (digit) => Expanded(
                  flex: 10,
                  child: _KeyboardCharKey(
                    key: Key('${widget.keyPrefix}_$digit'),
                    label: digit,
                    semanticLabel: digit,
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    shadowColor: keyShadow,
                    textColor: keyText,
                    accentColor: accent,
                    showPreview: widget.showKeyPreview,
                    enabled: widget.enabled,
                    onTap: () => _triggerRawChar(digit),
                  ),
                ),
              )
              .toList(),
        ),
        SizedBox(height: 5.h),
        Row(
          children: _symRow2
              .map(
                (sym) => Expanded(
                  flex: 10,
                  child: _KeyboardCharKey(
                    key: Key(
                      '${widget.keyPrefix}_sym_${_charKeySuffix(sym)}',
                    ),
                    label: sym,
                    semanticLabel: _charSemanticLabel(sym),
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    shadowColor: keyShadow,
                    textColor: keyText,
                    accentColor: accent,
                    showPreview: widget.showKeyPreview,
                    enabled: widget.enabled,
                    onTap: () => _triggerRawChar(sym),
                  ),
                ),
              )
              .toList(),
        ),
        SizedBox(height: 5.h),
        Row(
          children: [
            const Spacer(flex: 8),
            ..._symRow3.map(
              (sym) => Expanded(
                flex: 11,
                child: _KeyboardCharKey(
                  key: Key('${widget.keyPrefix}_sym_${_charKeySuffix(sym)}'),
                  label: sym,
                  semanticLabel: _charSemanticLabel(sym),
                  keyBg: keyBg,
                  borderColor: keyBorder,
                  shadowColor: keyShadow,
                  textColor: keyText,
                  accentColor: accent,
                  showPreview: widget.showKeyPreview,
                  enabled: widget.enabled,
                  onTap: () => _triggerRawChar(sym),
                ),
              ),
            ),
            Expanded(
              flex: 15,
              child: _KeyboardActionKey(
                key: Key('${widget.keyPrefix}_backspace'),
                semanticLabel: 'Backspace',
                icon: LucideIcons.delete,
                bgColor: actionBg,
                borderColor: keyBorder,
                shadowColor: keyShadow,
                iconColor: keyText,
                enableRepeat: true,
                onTap: _triggerBackspace,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPhraseBottomRow({
    required Color keyBg,
    required Color keyBorder,
    required Color keyShadow,
    required Color keyText,
    required Color accent,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _BottomBarTextKey(
            key: Key('${widget.keyPrefix}_apostrophe'),
            label: "'",
            semanticLabel: 'Apostrophe',
            keyBg: keyBg,
            borderColor: keyBorder,
            shadowColor: keyShadow,
            textColor: keyText,
            accentColor: accent,
            onTap: widget.enabled ? () => _triggerRawChar("'") : null,
          ),
        ),
        SizedBox(width: 4.w),
        Expanded(
          flex: 6,
          child: _BottomBarTextKey(
            key: Key('${widget.keyPrefix}_space'),
            label: 'space',
            semanticLabel: 'Space',
            keyBg: keyBg,
            borderColor: keyBorder,
            shadowColor: keyShadow,
            textColor: keyText,
            accentColor: accent,
            onTap: widget.enabled ? () => _triggerRawChar(' ') : null,
          ),
        ),
        SizedBox(width: 4.w),
        Expanded(
          flex: 2,
          child: _BottomBarTextKey(
            key: Key('${widget.keyPrefix}_hyphen'),
            label: '-',
            semanticLabel: 'Hyphen',
            keyBg: keyBg,
            borderColor: keyBorder,
            shadowColor: keyShadow,
            textColor: keyText,
            accentColor: accent,
            onTap: widget.enabled ? () => _triggerRawChar('-') : null,
          ),
        ),
      ],
    );
  }

  Widget _buildFullSentenceBottomRow({
    required Color keyBg,
    required Color keyBorder,
    required Color keyShadow,
    required Color keyText,
    required Color actionBg,
    required Color accent,
    required bool isDark,
  }) {
    Widget actionButton;
    switch (widget.actionType) {
      case InAppKeyboardAction.submit:
        actionButton = _buildSubmitActionKey(
          actionBg: actionBg,
          keyBorder: keyBorder,
          keyShadow: keyShadow,
          accent: accent,
          isDark: isDark,
        );
        break;
      case InAppKeyboardAction.hide:
        actionButton = _KeyboardActionKey(
          key: Key('${widget.keyPrefix}_hide'),
          semanticLabel: 'Hide keyboard',
          icon: Icons.keyboard_hide_rounded,
          bgColor: accent.withValues(alpha: isDark ? 0.25 : 0.14),
          borderColor: accent.withValues(alpha: 0.45),
          shadowColor: keyShadow,
          iconColor: accent,
          onTap: _triggerHide,
        );
        break;
      case InAppKeyboardAction.newline:
        actionButton = _KeyboardActionKey(
          key: Key('${widget.keyPrefix}_enter'),
          semanticLabel: 'New line',
          icon: LucideIcons.cornerDownLeft,
          bgColor: actionBg,
          borderColor: keyBorder,
          shadowColor: keyShadow,
          iconColor: keyText,
          onTap: () => _triggerRawChar('\n'),
        );
        break;
    }

    return Row(
      children: [
        Expanded(
          flex: 16,
          child: ValueListenableBuilder<bool>(
            valueListenable: _symbolsNotifier,
            builder: (context, showSymbols, _) {
              return _BottomBarTextKey(
                key: Key('${widget.keyPrefix}_symbols'),
                label: showSymbols ? 'ABC' : '123',
                semanticLabel: showSymbols
                    ? 'Letters keyboard'
                    : 'Numbers and symbols',
                keyBg: actionBg,
                borderColor: showSymbols ? accent : keyBorder,
                shadowColor: keyShadow,
                textColor: showSymbols ? accent : keyText,
                accentColor: accent,
                onTap: widget.enabled ? _toggleSymbols : null,
              );
            },
          ),
        ),
        SizedBox(width: 3.w),
        Expanded(
          flex: 10,
          child: _BottomBarTextKey(
            key: Key('${widget.keyPrefix}_comma'),
            label: ',',
            semanticLabel: 'Comma',
            keyBg: keyBg,
            borderColor: keyBorder,
            shadowColor: keyShadow,
            textColor: keyText,
            accentColor: accent,
            onTap: widget.enabled ? () => _triggerRawChar(',') : null,
          ),
        ),
        SizedBox(width: 3.w),
        Expanded(
          flex: 44,
          child: _BottomBarTextKey(
            key: Key('${widget.keyPrefix}_space'),
            label: 'space',
            semanticLabel: 'Space',
            keyBg: keyBg,
            borderColor: keyBorder,
            shadowColor: keyShadow,
            textColor: keyText,
            accentColor: accent,
            onTap: widget.enabled ? () => _triggerRawChar(' ') : null,
          ),
        ),
        SizedBox(width: 3.w),
        Expanded(
          flex: 10,
          child: _BottomBarTextKey(
            key: Key('${widget.keyPrefix}_period'),
            label: '.',
            semanticLabel: 'Period',
            keyBg: keyBg,
            borderColor: keyBorder,
            shadowColor: keyShadow,
            textColor: keyText,
            accentColor: accent,
            onTap: widget.enabled ? () => _triggerRawChar('.') : null,
          ),
        ),
        SizedBox(width: 3.w),
        Expanded(flex: 17, child: actionButton),
      ],
    );
  }

  static String _charKeySuffix(String ch) {
    switch (ch) {
      case "'":
        return 'apostrophe';
      case ',':
        return 'comma';
      case '.':
        return 'period';
      case '?':
        return 'question';
      case '!':
        return 'exclamation';
      case '-':
        return 'hyphen';
      case '/':
        return 'slash';
      case ':':
        return 'colon';
      case ';':
        return 'semicolon';
      case '(':
        return 'lparen';
      case ')':
        return 'rparen';
      case '\$':
        return 'dollar';
      case '&':
        return 'amp';
      case '@':
        return 'at';
      case '"':
        return 'quote';
      case '_':
        return 'underscore';
      case '+':
        return 'plus';
      default:
        return ch;
    }
  }

  static String _charSemanticLabel(String ch) {
    switch (ch) {
      case "'":
        return 'Apostrophe';
      case ',':
        return 'Comma';
      case '.':
        return 'Period';
      case '?':
        return 'Question mark';
      case '!':
        return 'Exclamation mark';
      case '-':
        return 'Hyphen';
      case '/':
        return 'Slash';
      case ':':
        return 'Colon';
      case ';':
        return 'Semicolon';
      case '(':
        return 'Open parenthesis';
      case ')':
        return 'Close parenthesis';
      case '\$':
        return 'Dollar sign';
      case '&':
        return 'Ampersand';
      case '@':
        return 'At sign';
      case '"':
        return 'Quotation mark';
      case '_':
        return 'Underscore';
      case '+':
        return 'Plus';
      default:
        return ch;
    }
  }
}

class _KeyboardCharKey extends StatefulWidget {
  final String label;
  final String semanticLabel;
  final Color keyBg;
  final Color borderColor;
  final Color shadowColor;
  final Color textColor;
  final Color accentColor;
  final bool showPreview;
  final bool enabled;
  final VoidCallback onTap;

  const _KeyboardCharKey({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.keyBg,
    required this.borderColor,
    required this.shadowColor,
    required this.textColor,
    required this.accentColor,
    required this.showPreview,
    this.enabled = true,
    required this.onTap,
  });

  @override
  State<_KeyboardCharKey> createState() => _KeyboardCharKeyState();
}

class _KeyboardCharKeyState extends State<_KeyboardCharKey> {
  bool _isPressed = false;
  OverlayEntry? _previewEntry;

  @override
  void didUpdateWidget(covariant _KeyboardCharKey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _isPressed) {
      _isPressed = false;
      _removePreview();
    }
  }

  @override
  void deactivate() {
    _removePreview();
    super.deactivate();
  }

  @override
  void dispose() {
    _removePreview();
    super.dispose();
  }

  void _showPreview() {
    if (!widget.enabled ||
        !widget.showPreview ||
        !mounted ||
        VowlMotion.shouldReduceMotion(context)) {
      return;
    }
    _removePreview();
    final overlay = Overlay.maybeOf(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    if (overlay == null || renderBox == null || !renderBox.hasSize) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final screenSize = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final popWidth = math.max(size.width + 10, 42.0);
    final popHeight = 46.0;
    final maxLeft = math.max(4.0, screenSize.width - popWidth - 4.0);
    final left = (offset.dx + (size.width - popWidth) / 2).clamp(4.0, maxLeft);
    final top = math.max(safeTop + 4.0, offset.dy - popHeight - 4);

    _previewEntry = OverlayEntry(
      builder: (_) => Positioned(
        left: left,
        top: top,
        width: popWidth,
        height: popHeight,
        child: IgnorePointer(
          child: Material(
            color: widget.keyBg,
            elevation: 6,
            shadowColor: widget.shadowColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.r),
              side: BorderSide(color: widget.accentColor, width: 1.4),
            ),
            child: Center(
              child: Text(
                widget.label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                  color: widget.accentColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_previewEntry!);
  }

  void _removePreview() {
    _previewEntry?.remove();
    _previewEntry = null;
  }

  void _onHighlightChanged(bool pressed) {
    if (_isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
    if (pressed) {
      _showPreview();
    } else {
      _removePreview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeBorder = _isPressed ? widget.accentColor : widget.borderColor;
    final activeBg = _isPressed
        ? widget.accentColor.withValues(alpha: 0.16)
        : widget.keyBg;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 1.5.w),
        child: AnimatedScale(
          scale: _isPressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 55),
          curve: Curves.easeOut,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.r),
              boxShadow: _isPressed
                  ? const []
                  : [
                      BoxShadow(
                        color: widget.shadowColor,
                        offset: const Offset(0, 1.5),
                        blurRadius: 0,
                      ),
                    ],
            ),
            child: Material(
              color: activeBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
                side: BorderSide(
                  color: activeBorder,
                  width: _isPressed ? 1.3 : 0.8,
                ),
              ),
              child: InkWell(
                splashFactory: InkRipple.splashFactory,
                onTap: widget.enabled ? widget.onTap : null,
                onHighlightChanged: widget.enabled ? _onHighlightChanged : null,
                borderRadius: BorderRadius.circular(8.r),
                child: SizedBox(
                  height: math.max(36.0, 39.h),
                  child: Center(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w800,
                        color: _isPressed
                            ? widget.accentColor
                            : widget.textColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyboardActionKey extends StatefulWidget {
  final IconData icon;
  final String semanticLabel;
  final Color bgColor;
  final Color borderColor;
  final Color shadowColor;
  final Color iconColor;
  final bool enableRepeat;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _KeyboardActionKey({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.bgColor,
    required this.borderColor,
    required this.shadowColor,
    required this.iconColor,
    this.enableRepeat = false,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<_KeyboardActionKey> createState() => _KeyboardActionKeyState();
}

class _KeyboardActionKeyState extends State<_KeyboardActionKey> {
  bool _isPressed = false;
  Timer? _repeatTimer;

  @override
  void didUpdateWidget(covariant _KeyboardActionKey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enableRepeat && _repeatTimer != null) {
      _stopRepeat();
    }
  }

  @override
  void deactivate() {
    _stopRepeat();
    super.deactivate();
  }

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  void _startRepeat() {
    _stopRepeat();
    widget.onTap();
    _repeatTimer = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (mounted) widget.onTap();
    });
  }

  void _stopRepeat() {
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: Listener(
        onPointerUp: (_) => _stopRepeat(),
        onPointerCancel: (_) => _stopRepeat(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 1.5.w),
          child: AnimatedScale(
            scale: _isPressed ? 0.93 : 1.0,
            duration: const Duration(milliseconds: 55),
            curve: Curves.easeOut,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
                boxShadow: _isPressed
                    ? const []
                    : [
                        BoxShadow(
                          color: widget.shadowColor,
                          offset: const Offset(0, 1.5),
                          blurRadius: 0,
                        ),
                      ],
              ),
              child: Material(
                color: widget.bgColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                  side: BorderSide(color: widget.borderColor, width: 0.8),
                ),
                child: InkWell(
                  splashFactory: InkRipple.splashFactory,
                  onTap: widget.onTap,
                  onLongPress: widget.enableRepeat
                      ? _startRepeat
                      : widget.onLongPress,
                  onHighlightChanged: (pressed) {
                    if (!pressed) _stopRepeat();
                    if (_isPressed != pressed) {
                      setState(() => _isPressed = pressed);
                    }
                  },
                  borderRadius: BorderRadius.circular(8.r),
                  child: SizedBox(
                    height: math.max(36.0, 39.h),
                    child: Center(
                      child: Icon(
                        widget.icon,
                        size: 16.sp,
                        color: widget.iconColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBarTextKey extends StatefulWidget {
  final String label;
  final String semanticLabel;
  final Color keyBg;
  final Color borderColor;
  final Color shadowColor;
  final Color textColor;
  final Color accentColor;
  final VoidCallback? onTap;

  const _BottomBarTextKey({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.keyBg,
    required this.borderColor,
    required this.shadowColor,
    required this.textColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<_BottomBarTextKey> createState() => _BottomBarTextKeyState();
}

class _BottomBarTextKeyState extends State<_BottomBarTextKey> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final activeBorder = _isPressed ? widget.accentColor : widget.borderColor;
    final activeBg = _isPressed
        ? widget.accentColor.withValues(alpha: 0.16)
        : widget.keyBg;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 55),
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.r),
            boxShadow: _isPressed
                ? const []
                : [
                    BoxShadow(
                      color: widget.shadowColor,
                      offset: const Offset(0, 1.5),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: Material(
            color: activeBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
              side: BorderSide(
                color: activeBorder,
                width: _isPressed ? 1.2 : 0.8,
              ),
            ),
            child: InkWell(
              splashFactory: InkRipple.splashFactory,
              onTap: widget.onTap,
              onHighlightChanged: (pressed) {
                if (_isPressed != pressed) {
                  setState(() => _isPressed = pressed);
                }
              },
              borderRadius: BorderRadius.circular(8.r),
              child: SizedBox(
                height: math.max(34.0, 37.h),
                child: Center(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: _isPressed
                          ? widget.accentColor
                          : widget.textColor.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
