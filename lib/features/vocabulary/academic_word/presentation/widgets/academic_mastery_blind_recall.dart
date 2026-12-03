import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';

/// Active zero-options letter-tile recall builder for Stage-1 Pro Recall mode.
class AcademicMasteryBlindRecall extends StatefulWidget {
  final String targetWord;
  final Color primaryColor;
  final bool isDisabled;
  final ValueChanged<String> onWordCompleted;

  const AcademicMasteryBlindRecall({
    super.key,
    required this.targetWord,
    required this.primaryColor,
    required this.isDisabled,
    required this.onWordCompleted,
  });

  @override
  State<AcademicMasteryBlindRecall> createState() =>
      _AcademicMasteryBlindRecallState();
}

class _AcademicMasteryBlindRecallState
    extends State<AcademicMasteryBlindRecall> {
  late List<String> _bankLetters;
  final List<int> _pickedIndices = [];

  String get _cleanTarget => widget.targetWord.trim().toUpperCase();

  @override
  void initState() {
    super.initState();
    _initBank();
  }

  @override
  void didUpdateWidget(covariant AcademicMasteryBlindRecall oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetWord != widget.targetWord ||
        (oldWidget.isDisabled && !widget.isDisabled)) {
      _pickedIndices.clear();
      if (oldWidget.targetWord != widget.targetWord) {
        _initBank();
      }
    }
  }

  void _initBank() {
    final chars = _cleanTarget.split('');
    if (chars.isEmpty) {
      _bankLetters = const [];
      return;
    }
    const extras = ['E', 'A', 'R', 'T', 'N', 'S', 'I', 'O'];
    final rand = math.Random(_cleanTarget.hashCode);
    for (final e in extras) {
      if (_bankLettersLengthTarget(chars.length, chars.length + 2) &&
          chars.length < 10) {
        chars.add(e);
        break;
      }
    }
    if (chars.length == _cleanTarget.length) {
      chars.add(extras[rand.nextInt(extras.length)]);
    }
    chars.shuffle(rand);
    _bankLetters = chars;
  }

  bool _bankLettersLengthTarget(int len, int maxLen) => len < maxLen;

  void _tapBank(int bankIdx) {
    if (widget.isDisabled || _pickedIndices.contains(bankIdx)) return;
    if (_pickedIndices.length >= _cleanTarget.length) return;
    setState(() => _pickedIndices.add(bankIdx));
    if (_pickedIndices.length == _cleanTarget.length) {
      final built = _pickedIndices.map((i) => _bankLetters[i]).join();
      widget.onWordCompleted(built);
    }
  }

  void _tapClearLast() {
    if (widget.isDisabled || _pickedIndices.isEmpty) return;
    setState(() => _pickedIndices.removeLast());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final target = _cleanTarget;
    if (target.isEmpty) return const SizedBox.shrink();

    final hintLead = '${target[0]}• (${target.length} letters)';

    return Column(
      key: const Key('academic_mastery_blind_recall'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Spell the word ($hintLead)',
                style: AcademicWordType.caption(AcademicWordPalette.infoIndigo),
              ),
            ),
            if (_pickedIndices.isNotEmpty)
              ScaleButton(
                onTap: _tapClearLast,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: AcademicWordConstants.minTouchTarget,
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.backspace_rounded,
                    size: 18.r,
                    color: AcademicWordPalette.secondaryText(isDark),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 6.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.center,
          children: List.generate(target.length, (slot) {
            final filled = slot < _pickedIndices.length;
            final letter = filled
                ? _bankLetters[_pickedIndices[slot]]
                : (slot == 0 ? target[0].toLowerCase() : '');
            return Container(
              width: 34.w,
              height: 40.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: filled
                    ? widget.primaryColor.withValues(
                        alpha: isDark ? 0.24 : 0.14,
                      )
                    : AcademicWordPalette.cardSubSurface(isDark),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: filled
                      ? widget.primaryColor
                      : AcademicWordPalette.cardBorder(isDark),
                  width: filled ? 1.6 : 1.0,
                ),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                  color: filled
                      ? widget.primaryColor
                      : AcademicWordPalette.secondaryText(
                          isDark,
                        ).withValues(alpha: 0.45),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: 12.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          alignment: WrapAlignment.center,
          children: List.generate(_bankLetters.length, (i) {
            final used = _pickedIndices.contains(i);
            return ScaleButton(
              key: Key('academic_blind_letter_$i'),
              debounceDuration: const Duration(milliseconds: 90),
              onTap: used ? null : () => _tapBank(i),
              child: AnimatedOpacity(
                opacity: used ? 0.28 : 1.0,
                duration: const Duration(milliseconds: 140),
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: AcademicWordConstants.minTouchTarget,
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AcademicWordPalette.cardSurface(isDark),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: widget.primaryColor.withValues(alpha: 0.45),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    _bankLetters[i],
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: AcademicWordPalette.primaryText(isDark),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Listen-first masked claim box for Stage-1 audio training.
class AcademicMasteryListenPrompt extends StatelessWidget {
  final Color primaryColor;
  final VoidCallback? onSpeakPrompt;

  const AcademicMasteryListenPrompt({
    super.key,
    required this.primaryColor,
    required this.onSpeakPrompt,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const Key('academic_mastery_listen_only_box'),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AcademicWordPalette.cardSubSurface(isDark),
        borderRadius: BorderRadius.circular(AcademicWordSpace.tileRadius.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          ScaleButton(
            key: const Key('academic_mastery_listen_prompt_btn'),
            debounceDuration: const Duration(milliseconds: 120),
            onTap: onSpeakPrompt,
            child: Container(
              constraints: const BoxConstraints(
                minWidth: AcademicWordConstants.minTouchTarget,
                minHeight: AcademicWordConstants.minTouchTarget,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(
                  AcademicWordSpace.tileRadius.r,
                ),
              ),
              child: Icon(
                Icons.volume_up_rounded,
                size: 22.r,
                color: primaryColor,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Tap to hear the sentence, then pick or spell the missing word.',
              style: AcademicWordType.body(
                AcademicWordPalette.primaryText(isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sleek centered mode-toggle pill (`Listen Only` / `Spell It`) keeping 48dp hit target.
class AcademicMasteryModeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color primaryColor;
  final VoidCallback onTap;

  const AcademicMasteryModeChip({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = active ? AcademicWordPalette.infoIndigo : primaryColor;
    return Semantics(
      button: true,
      toggled: active,
      label: label,
      child: ScaleButton(
        debounceDuration: const Duration(milliseconds: 120),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minWidth: AcademicWordConstants.minTouchTarget,
            minHeight: AcademicWordConstants.minTouchTarget,
          ),
          alignment: Alignment.center,
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: c.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: c.withValues(alpha: active ? 0.55 : 0.28),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(icon, size: 15.r, color: c),
                  SizedBox(width: 6.w),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AcademicWordType.label(c),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
