import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/presentation/bloc/arena_duel_state.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';

/// Mechanic 7: Speed Spell
/// Tap-selectable blank letter slots paired with the in-app QWERTY keyboard:
/// 0ms latency, instant auto-advance, deterministic backspace, and auto-submit.
class ArenaSpeedSpellMechanic extends StatefulWidget {
  final ArenaChallenge challenge;
  final ArenaDuelState state;
  final bool isDark;
  final bool isMidnight;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final ValueChanged<String> onDraftChanged;
  final ValueChanged<String> onSubmitLetters;

  const ArenaSpeedSpellMechanic({
    super.key,
    required this.challenge,
    required this.state,
    required this.isDark,
    required this.isMidnight,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.onDraftChanged,
    required this.onSubmitLetters,
  });

  @override
  State<ArenaSpeedSpellMechanic> createState() =>
      _ArenaSpeedSpellMechanicState();
}

class _ArenaSpeedSpellMechanicState extends State<ArenaSpeedSpellMechanic> {
  List<String> _typedLetters = [];
  int _activeBlankIdx = 0;
  bool _hasSubmittedLocally = false;

  bool get _areAllBlanksFilled =>
      _typedLetters.isNotEmpty && _typedLetters.every((c) => c.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _initBlanks();
  }

  @override
  void didUpdateWidget(covariant ArenaSpeedSpellMechanic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.challenge.id != widget.challenge.id) {
      _hasSubmittedLocally = false;
      _initBlanks();
    }
  }

  void _initBlanks() {
    final blankCount = widget.challenge.missingPositions?.length ?? 0;
    _typedLetters = List<String>.filled(blankCount, '');
    _activeBlankIdx = 0;
  }

  void _notifyDraft() {
    widget.onDraftChanged(_typedLetters.join(''));
  }

  void _onKeyTap(String letter) {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    if (_typedLetters.isEmpty) return;

    final idx = _activeBlankIdx.clamp(0, _typedLetters.length - 1);
    final nextLetters = List<String>.from(_typedLetters);
    nextLetters[idx] = letter.toLowerCase();

    var nextActive = -1;
    for (var j = idx + 1; j < nextLetters.length; j++) {
      if (nextLetters[j].isEmpty) {
        nextActive = j;
        break;
      }
    }
    if (nextActive == -1) {
      for (var j = 0; j < idx; j++) {
        if (nextLetters[j].isEmpty) {
          nextActive = j;
          break;
        }
      }
    }

    setState(() {
      _typedLetters = nextLetters;
      _activeBlankIdx = nextActive != -1 ? nextActive : idx;
    });
    _notifyDraft();
    _checkAutoSubmit();
  }

  void _onBackspace() {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    if (_typedLetters.isEmpty) return;

    final idx = _activeBlankIdx.clamp(0, _typedLetters.length - 1);
    final nextLetters = List<String>.from(_typedLetters);
    var nextActive = idx;

    if (nextLetters[idx].isNotEmpty) {
      nextLetters[idx] = '';
    } else if (idx > 0) {
      nextActive = idx - 1;
      nextLetters[nextActive] = '';
    }

    setState(() {
      _typedLetters = nextLetters;
      _activeBlankIdx = nextActive;
    });
    _notifyDraft();
  }

  void _onBlankTap(int blankIdx) {
    if (widget.state.isAnswered || _hasSubmittedLocally) return;
    if (blankIdx < 0 || blankIdx >= _typedLetters.length) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    setState(() {
      _activeBlankIdx = blankIdx;
    });
  }

  void _checkAutoSubmit() {
    if (_hasSubmittedLocally || widget.state.isAnswered) return;
    if (!_areAllBlanksFilled) return;

    final filled = _typedLetters.join('').toLowerCase();
    final expected = (widget.challenge.missingLetters ?? [])
        .join('')
        .toLowerCase();
    final isCorrect = filled == expected;

    if (isCorrect) {
      _submitLetters(filled, isCorrect: true);
    } else if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _submitLetters(String filled, {required bool isCorrect}) {
    if (_hasSubmittedLocally || widget.state.isAnswered) return;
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

    widget.onSubmitLetters(filled);
  }

  void _handleManualSubmit() {
    if (_hasSubmittedLocally ||
        widget.state.isAnswered ||
        !_areAllBlanksFilled) {
      return;
    }
    final filled = _typedLetters.join('').toLowerCase();
    final expected = (widget.challenge.missingLetters ?? [])
        .join('')
        .toLowerCase();
    _submitLetters(filled, isCorrect: filled == expected);
  }

  Widget _buildCharTile({
    required int charIdx,
    required String answer,
    required Map<int, int> posToBlank,
    required bool isAnswered,
    required bool isCorrect,
    required bool needsReview,
    required double clueWidth,
    required double blankWidth,
    required double tileHeight,
    required double fontSize,
  }) {
    final blankIdx = posToBlank[charIdx];
    if (blankIdx == null || blankIdx >= _typedLetters.length) {
      return Container(
        width: clueWidth,
        height: tileHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.isDark ? AppColors.slate900 : AppColors.slate100,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: widget.borderColor),
        ),
        child: Text(
          answer[charIdx].toUpperCase(),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: widget.textPrimary,
          ),
        ),
      );
    }

    final letter = _typedLetters[blankIdx];
    final hasChar = letter.isNotEmpty;
    final isActive = !isAnswered && blankIdx == _activeBlankIdx;
    final boxBorderColor = isAnswered
        ? (isCorrect ? AppColors.emerald500 : AppColors.rose500)
        : (isActive ? AppColors.indigo500 : AppColors.amber500);

    return GestureDetector(
      key: Key('speed_spell_blank_$blankIdx'),
      onTap: () => _onBlankTap(blankIdx),
      child: Container(
        width: blankWidth,
        height: tileHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.indigo500.withValues(
                  alpha: widget.isDark ? 0.18 : 0.10,
                )
              : AppColors.amber500.withValues(alpha: needsReview ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: boxBorderColor,
            width: isActive ? 2.0 : 1.5,
          ),
        ),
        child: hasChar
            ? Text(
                letter.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: isAnswered
                      ? (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                      : AppColors.amber500,
                ),
              )
            : (isActive
                  ? Container(
                      width: blankWidth * 0.45,
                      height: 2.h,
                      decoration: BoxDecoration(
                        color: AppColors.indigo500,
                        borderRadius: BorderRadius.circular(1.r),
                      ),
                    )
                  : null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = widget.isMidnight
        ? AppColors.midnightSurface
        : (widget.isDark ? AppColors.slate800 : Colors.white);
    final answer = widget.challenge.correctAnswer;
    final missingPositions = widget.challenge.missingPositions ?? const <int>[];
    final isAnswered = widget.state.isAnswered;
    final isCorrect = widget.state.isCorrect == true;
    final needsReviewSubmit = !isAnswered && _areAllBlanksFilled;

    final posToBlank = <int, int>{};
    for (var b = 0; b < missingPositions.length; b++) {
      posToBlank[missingPositions[b]] = b;
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.card,
              vertical: 14.h,
            ),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: AppColors.amber500.withValues(
                  alpha: needsReviewSubmit ? 0.75 : 0.4,
                ),
                width: needsReviewSubmit ? 1.8 : 1.5,
              ),
            ),
            child: Column(
              children: [
                Text(
                  context.tr(
                    'arena.speed_spell_label',
                    fallback: 'Fill in the missing letters',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amber500,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  widget.challenge.prompt,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color: widget.textPrimary,
                  ),
                ),
                SizedBox(height: 14.h),

                // Responsive single-row word tiles + tappable blank boxes
                LayoutBuilder(
                  builder: (context, constraints) {
                    final charCount = answer.isEmpty ? 1 : answer.length;
                    final gap = charCount <= 7
                        ? 5.w
                        : (charCount <= 10 ? 3.5.w : 2.5.w);
                    final budget =
                        (constraints.maxWidth - (charCount - 1) * gap) /
                        charCount;
                    final maxClueW = math.max(30.w, 22.0);
                    final clueW = budget.clamp(18.0, maxClueW);
                    final maxBlankW = math.max(34.w, 24.0);
                    final blankW = budget.clamp(20.0, maxBlankW);
                    final maxTileH = math.max(42.h, 34.0);
                    final tileH = (budget * 1.35).clamp(32.0, maxTileH);
                    final maxFont = math.max(17.sp, 13.0);
                    final fontSize = (budget * 0.54).clamp(11.0, maxFont);

                    return SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(answer.length, (charIdx) {
                            return Padding(
                              padding: EdgeInsets.only(
                                right: charIdx < answer.length - 1 ? gap : 0,
                              ),
                              child: _buildCharTile(
                                charIdx: charIdx,
                                answer: answer,
                                posToBlank: posToBlank,
                                isAnswered: isAnswered,
                                isCorrect: isCorrect,
                                needsReview: needsReviewSubmit,
                                clueWidth: clueW,
                                blankWidth: blankW,
                                tileHeight: tileH,
                                fontSize: fontSize,
                              ),
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),

                if (needsReviewSubmit) ...[
                  SizedBox(height: 10.h),
                  Text(
                    context.tr(
                      'arena.check_letters_backspace',
                      fallback: 'Check letters or tap Backspace',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.amber500,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ScaleButton(
                    onTap: _handleManualSubmit,
                    child: Container(
                      height: 38.h,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.indigo500,
                        borderRadius: BorderRadius.circular(11.r),
                      ),
                      child: Text(
                        context.tr(
                          'arena.submit_answer',
                          fallback: 'Submit Answer',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (!isAnswered) ...[
            SizedBox(height: 10.h),
            InAppQwertyKeyboard(
              keyPrefix: 'arena_key',
              onKeyTap: _onKeyTap,
              onBackspace: _onBackspace,
              onSubmit: needsReviewSubmit ? _handleManualSubmit : null,
              canSubmit: needsReviewSubmit,
              isDark: widget.isDark,
              isMidnight: widget.isMidnight,
            ),
          ],

          if (isAnswered) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: widget.isDark ? AppColors.slate900 : AppColors.slate100,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: isCorrect ? AppColors.emerald500 : AppColors.rose500,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.lightbulb,
                        size: 15.sp,
                        color: AppColors.amber500,
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        'Word: ${answer.toUpperCase()}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w900,
                          color: isCorrect
                              ? AppColors.emerald500
                              : AppColors.rose500,
                        ),
                      ),
                    ],
                  ),
                  if (widget.challenge.explanation.isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Text(
                      widget.challenge.explanation,
                      style: TextStyle(
                        fontSize: 11.5.sp,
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
