import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/presentation/bloc/arena_duel_state.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';

/// Mechanic 2: Type Duel
/// Shows definition + starting letter hint -> player types the word using the
/// deterministic in-app QWERTY keyboard with real-time rival char tracking.
class ArenaTypeDuelMechanic extends StatefulWidget {
  final ArenaChallenge challenge;
  final ArenaDuelState state;
  final bool isDark;
  final bool isMidnight;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final ValueChanged<String> onTextChanged;
  final ValueChanged<String> onSubmitWord;

  const ArenaTypeDuelMechanic({
    super.key,
    required this.challenge,
    required this.state,
    required this.isDark,
    required this.isMidnight,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTextChanged,
    required this.onSubmitWord,
  });

  @override
  State<ArenaTypeDuelMechanic> createState() => _ArenaTypeDuelMechanicState();
}

class _ArenaTypeDuelMechanicState extends State<ArenaTypeDuelMechanic> {
  List<String> _slotLetters = [];
  int _activeSlotIdx = 0;
  bool _hasSubmittedLocally = false;

  int get _targetLen => math.max(
    1,
    widget.challenge.letterCount ??
        widget.challenge.correctAnswer.trim().length,
  );

  int get _maxTypedLen {
    var longest = _targetLen;
    for (final alt in widget.challenge.acceptedSpellings ?? const <String>[]) {
      final len = alt.trim().length;
      if (len > longest) longest = len;
    }
    return longest;
  }

  String get _firstHintLetter {
    final ans = widget.challenge.correctAnswer.trim();
    return ans.isEmpty ? '' : ans[0].toUpperCase();
  }

  String get _currentDraft =>
      _slotLetters.map((c) => c.isEmpty ? ' ' : c).join().trimRight();

  bool get _isContiguousDraft {
    final lastFilled = _slotLetters.lastIndexWhere((c) => c.isNotEmpty);
    if (lastFilled < 0) return false;
    for (var i = 0; i <= lastFilled; i++) {
      if (_slotLetters[i].isEmpty) return false;
    }
    return true;
  }

  bool get _hasAnyLetter => _slotLetters.any((c) => c.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _initSlots();
  }

  @override
  void didUpdateWidget(covariant ArenaTypeDuelMechanic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.challenge.id != widget.challenge.id) {
      _hasSubmittedLocally = false;
      _initSlots();
    }
  }

  void _initSlots() {
    _slotLetters = List<String>.filled(_targetLen, '', growable: true);
    _activeSlotIdx = 0;
  }

  bool _matchesTarget(String candidate) {
    final normalized = candidate.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    if (normalized == widget.challenge.correctAnswer.trim().toLowerCase()) {
      return true;
    }
    return (widget.challenge.acceptedSpellings ?? const <String>[]).any(
      (s) => s.trim().toLowerCase() == normalized,
    );
  }

  void _onSlotTap(int idx) {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    if (idx < 0 || idx >= _slotLetters.length) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    setState(() {
      _activeSlotIdx = idx;
    });
  }

  void _onKeyTap(String letter) {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    if (_slotLetters.isEmpty) return;

    final nextSlots = List<String>.from(_slotLetters, growable: true);
    var idx = _activeSlotIdx.clamp(0, nextSlots.length - 1);

    // Expand up to longest accepted spelling when user keeps typing past the end.
    if (idx == nextSlots.length - 1 &&
        nextSlots[idx].isNotEmpty &&
        nextSlots.length < _maxTypedLen) {
      nextSlots.add('');
      idx = nextSlots.length - 1;
    }

    nextSlots[idx] = letter.toLowerCase();

    var nextActive = -1;
    for (var j = idx + 1; j < nextSlots.length; j++) {
      if (nextSlots[j].isEmpty) {
        nextActive = j;
        break;
      }
    }
    if (nextActive == -1) {
      for (var j = 0; j < idx; j++) {
        if (nextSlots[j].isEmpty) {
          nextActive = j;
          break;
        }
      }
    }
    if (nextActive == -1) {
      nextActive = idx < nextSlots.length - 1 ? idx + 1 : idx;
    }

    setState(() {
      _slotLetters = nextSlots;
      _activeSlotIdx = nextActive;
    });

    final draft = _currentDraft;
    widget.onTextChanged(draft);

    if (_isContiguousDraft && _matchesTarget(draft)) {
      _submitWord(draft, isCorrect: true);
    } else if (nextSlots.every((c) => c.isNotEmpty) &&
        di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _onBackspace() {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    if (_slotLetters.isEmpty) return;

    final nextSlots = List<String>.from(_slotLetters, growable: true);
    final idx = _activeSlotIdx.clamp(0, nextSlots.length - 1);
    var nextActive = idx;

    if (nextSlots[idx].isNotEmpty) {
      nextSlots[idx] = '';
      if (nextSlots.length > _targetLen && idx == nextSlots.length - 1) {
        nextSlots.removeLast();
        nextActive = nextSlots.length - 1;
      }
    } else {
      var prevFilled = -1;
      for (var j = idx - 1; j >= 0; j--) {
        if (nextSlots[j].isNotEmpty) {
          prevFilled = j;
          break;
        }
      }
      if (prevFilled == -1) {
        prevFilled = nextSlots.lastIndexWhere((c) => c.isNotEmpty);
      }
      if (prevFilled != -1) {
        nextActive = prevFilled;
        nextSlots[nextActive] = '';
        if (nextSlots.length > _targetLen &&
            nextActive == nextSlots.length - 1) {
          nextSlots.removeLast();
          nextActive = nextSlots.length - 1;
        }
      }
    }

    setState(() {
      _slotLetters = nextSlots;
      _activeSlotIdx = nextActive;
    });
    widget.onTextChanged(_currentDraft);
  }

  void _handleManualSubmit() {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    final trimmed = _currentDraft;
    if (trimmed.isEmpty) return;
    _submitWord(trimmed, isCorrect: _matchesTarget(trimmed));
  }

  void _submitWord(String word, {required bool isCorrect}) {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    _hasSubmittedLocally = true;

    if (isCorrect) {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      }
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playCorrect(
          comboStep: widget.state.currentQuestionIndex + 1,
        );
      }
    } else {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().error();
      }
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playWrong();
      }
    }
    widget.onSubmitWord(word);
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = widget.isMidnight
        ? AppColors.midnightSurface
        : (widget.isDark ? AppColors.slate800 : Colors.white);
    final isAnswered = widget.state.isAnswered;
    final isCorrect = widget.state.isCorrect == true;
    final targetLen = _targetLen;
    final slotCount = math.max(targetLen, _slotLetters.length);
    final rivalTyped = (widget.state.rivalCharactersTyped ?? 0).clamp(
      0,
      targetLen,
    );
    final firstHint = _firstHintLetter;
    final badgeText = firstHint.isNotEmpty
        ? 'Starts with $firstHint · $targetLen letters'
        : '$targetLen letters';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Definition + Clue Header + Opponent Typing Progress
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.emerald500.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'arena.type_duel_label',
                          fallback: 'Type the matching word',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w600,
                          color: widget.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emerald500,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  widget.challenge.prompt,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    height: 1.32,
                    color: widget.textPrimary,
                  ),
                ),
                SizedBox(height: 10.h),
                Divider(
                  height: 1,
                  color: widget.borderColor.withValues(alpha: 0.7),
                ),
                SizedBox(height: 7.h),
                Row(
                  children: [
                    Icon(
                      LucideIcons.keyboard,
                      size: 13.sp,
                      color: AppColors.amber500,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        context.tr(
                          'arena.rival_typing',
                          fallback: 'Opponent typing:',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w700,
                          color: widget.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3.r),
                        child: LinearProgressIndicator(
                          value: (rivalTyped / targetLen).clamp(0.0, 1.0),
                          minHeight: 5.h,
                          backgroundColor: widget.isDark
                              ? AppColors.slate700
                              : AppColors.slate200,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.amber500,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '$rivalTyped/$targetLen',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.amber500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 10.h),

          // Interactive Word Letter Slots (tap any slot to edit + subtle first-letter ghost hint)
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = slotCount <= 7
                  ? 5.w
                  : (slotCount <= 10 ? 3.5.w : 2.5.w);
              final budget =
                  (constraints.maxWidth - (slotCount - 1) * gap) / slotCount;
              final double tileW = budget
                  .clamp(22.0, math.max(36.w, 26.0))
                  .toDouble();
              final double tileH = (tileW * 1.18)
                  .clamp(32.0, math.max(42.h, 34.0))
                  .toDouble();
              final double fontSize = (tileW * 0.52)
                  .clamp(11.0, math.max(17.sp, 13.0))
                  .toDouble();

              return Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: 6.h,
                  children: List.generate(slotCount, (idx) {
                    final rawChar = idx < _slotLetters.length
                        ? _slotLetters[idx]
                        : '';
                    final hasTyped = rawChar.isNotEmpty;
                    final isActive = !isAnswered && idx == _activeSlotIdx;
                    final showGhostFirst =
                        idx == 0 && !hasTyped && firstHint.isNotEmpty;
                    final letter = hasTyped
                        ? rawChar.toUpperCase()
                        : (showGhostFirst ? firstHint : '');

                    final borderColor = isAnswered
                        ? (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                        : (isActive
                              ? AppColors.indigo500
                              : (hasTyped
                                    ? AppColors.indigo500.withValues(
                                        alpha: 0.45,
                                      )
                                    : widget.borderColor));

                    return GestureDetector(
                      key: Key('type_duel_slot_$idx'),
                      onTap: () => _onSlotTap(idx),
                      child: Container(
                        width: tileW,
                        height: tileH,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.indigo500.withValues(
                                  alpha: widget.isDark ? 0.22 : 0.12,
                                )
                              : (hasTyped
                                    ? AppColors.indigo500.withValues(
                                        alpha: widget.isDark ? 0.14 : 0.07,
                                      )
                                    : cardBg),
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: borderColor,
                            width: isActive ? 2.0 : 1.3,
                          ),
                        ),
                        child: letter.isNotEmpty
                            ? Text(
                                letter,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w900,
                                  color: showGhostFirst
                                      ? widget.textSecondary.withValues(
                                          alpha: 0.35,
                                        )
                                      : widget.textPrimary,
                                ),
                              )
                            : (isActive
                                  ? Container(
                                      width: tileW * 0.42,
                                      height: 2.h,
                                      decoration: BoxDecoration(
                                        color: AppColors.indigo500,
                                        borderRadius: BorderRadius.circular(
                                          1.r,
                                        ),
                                      ),
                                    )
                                  : null),
                      ),
                    );
                  }),
                ),
              );
            },
          ),

          if (!isAnswered) ...[
            SizedBox(height: 10.h),
            ScaleButton(
              onTap: !_hasAnyLetter ? null : _handleManualSubmit,
              child: Container(
                height: 40.h,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !_hasAnyLetter
                      ? (widget.isDark
                            ? AppColors.slate800
                            : AppColors.slate200)
                      : AppColors.indigo500,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.send,
                      size: 14.sp,
                      color: !_hasAnyLetter
                          ? widget.textSecondary
                          : Colors.white,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      context.tr('arena.submit_word', fallback: 'Submit Word'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        color: !_hasAnyLetter
                            ? widget.textSecondary
                            : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 10.h),
            InAppQwertyKeyboard(
              keyPrefix: 'arena_key',
              onKeyTap: _onKeyTap,
              onBackspace: _onBackspace,
              onSubmit: _hasAnyLetter ? _handleManualSubmit : null,
              canSubmit: _hasAnyLetter,
              isDark: widget.isDark,
              isMidnight: widget.isMidnight,
            ),
          ],

          if (isAnswered) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: isCorrect
                    ? AppColors.emerald500.withValues(alpha: 0.1)
                    : AppColors.rose500.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: isCorrect ? AppColors.emerald500 : AppColors.rose500,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isCorrect
                        ? 'Exact match! ${widget.challenge.correctAnswer}'
                        : 'Correct answer: ${widget.challenge.correctAnswer}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w900,
                      color: isCorrect
                          ? AppColors.emerald500
                          : AppColors.rose500,
                    ),
                  ),
                  if (widget.challenge.explanation.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      widget.challenge.explanation,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: widget.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
