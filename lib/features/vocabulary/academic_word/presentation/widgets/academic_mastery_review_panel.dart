import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

/// Stage 2 Peer Review Verdict card ("Publish Valid" vs "Flag Flaw") with tap + interactive swipe.
class AcademicMasteryReviewPanel extends StatefulWidget {
  final AcademicReviewClaim claim;
  final Color primaryColor;
  final bool isAnswered;
  final bool? isCorrect;
  final bool? selectedValid;
  final ValueChanged<bool> onVerdict;
  final VoidCallback? onSpeakClaim;

  const AcademicMasteryReviewPanel({
    super.key,
    required this.claim,
    required this.primaryColor,
    required this.isAnswered,
    required this.isCorrect,
    required this.selectedValid,
    required this.onVerdict,
    this.onSpeakClaim,
  });

  @override
  State<AcademicMasteryReviewPanel> createState() =>
      _AcademicMasteryReviewPanelState();
}

class _AcademicMasteryReviewPanelState
    extends State<AcademicMasteryReviewPanel> {
  double _dragDx = 0;

  @override
  void didUpdateWidget(covariant AcademicMasteryReviewPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.claim != widget.claim ||
        (!widget.isAnswered && oldWidget.isAnswered)) {
      _dragDx = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        VowlMotion.lowAnimationModeOverride.value;

    final draggingLeft = !widget.isAnswered && _dragDx < -14;
    final draggingRight = !widget.isAnswered && _dragDx > 14;
    final activeBorderColor = draggingRight
        ? AcademicWordPalette.validEmerald
        : (draggingLeft
              ? AcademicWordPalette.flawRose
              : widget.primaryColor.withValues(alpha: isDark ? 0.45 : 0.35));

    final cardContent = Container(
      key: const Key('academic_mastery_review_panel'),
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AcademicWordPalette.cardSurface(isDark),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: activeBorderColor,
          width: (draggingLeft || draggingRight) ? 2.2 : 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.fact_check_rounded,
                color: widget.primaryColor,
                size: 18.r,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'STEP 2 • PEER REVIEW VERDICT',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: widget.primaryColor,
                  ),
                ),
              ),
              if (draggingLeft || draggingRight)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: activeBorderColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    draggingRight ? 'PUBLISH VALID →' : '← FLAG FLAW',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: activeBorderColor,
                    ),
                  ),
                )
              else if (widget.onSpeakClaim != null)
                Semantics(
                  button: true,
                  label: 'Hear review claim aloud',
                  child: ScaleButton(
                    key: const Key('academic_mastery_speak_review_btn'),
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: widget.onSpeakClaim,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: AcademicWordConstants.minTouchTarget,
                        minHeight: AcademicWordConstants.minTouchTarget,
                      ),
                      decoration: BoxDecoration(
                        color: widget.primaryColor.withValues(
                          alpha: isDark ? 0.18 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.volume_up_rounded,
                        size: 20.r,
                        color: widget.primaryColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Does this claim use the academic word with accurate grammar and logic?',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w600,
              color: AcademicWordPalette.secondaryText(isDark),
            ),
          ),
          SizedBox(height: 10.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AcademicWordPalette.cardSubSurface(isDark),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: AcademicWordPalette.cardBorder(isDark)),
            ),
            child: Text(
              '"${widget.claim.claimSentence}"',
              key: const Key('academic_mastery_review_sentence'),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
                height: 1.45,
                color: AcademicWordPalette.primaryText(isDark),
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: _VerdictButton(
                  buttonKey: const Key('academic_mastery_flag_flaw_btn'),
                  label: 'Flag Flaw',
                  subtitle: '← Swipe Left',
                  icon: Icons.flag_rounded,
                  color: AcademicWordPalette.flawRose,
                  isSelected: widget.selectedValid == false,
                  isAnswered: widget.isAnswered,
                  isCorrect: widget.isCorrect,
                  isDark: isDark,
                  onTap: widget.isAnswered
                      ? null
                      : () => widget.onVerdict(false),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _VerdictButton(
                  buttonKey: const Key('academic_mastery_publish_valid_btn'),
                  label: 'Publish Valid',
                  subtitle: 'Swipe Right →',
                  icon: Icons.verified_rounded,
                  color: AcademicWordPalette.validEmerald,
                  isSelected: widget.selectedValid == true,
                  isAnswered: widget.isAnswered,
                  isCorrect: widget.isCorrect,
                  isDark: isDark,
                  onTap: widget.isAnswered
                      ? null
                      : () => widget.onVerdict(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final interactive = GestureDetector(
      onHorizontalDragUpdate: widget.isAnswered
          ? null
          : (d) => setState(() {
              _dragDx = (_dragDx + d.delta.dx).clamp(-64.0, 64.0);
            }),
      onHorizontalDragCancel: () => setState(() => _dragDx = 0),
      onHorizontalDragEnd: widget.isAnswered
          ? null
          : (details) {
              final vx = details.primaryVelocity ?? 0;
              final dx = _dragDx;
              setState(() => _dragDx = 0);
              if (vx > 180 || dx >= 48) {
                widget.onVerdict(true);
              } else if (vx < -180 || dx <= -48) {
                widget.onVerdict(false);
              }
            },
      child: reduceMotion
          ? cardContent
          : Transform.translate(
              offset: Offset(_dragDx * 0.4, 0),
              child: Transform.rotate(
                angle: _dragDx * 0.0007,
                child: cardContent,
              ),
            ),
    );

    if (reduceMotion) return interactive;
    return interactive
        .animate()
        .fadeIn(duration: 240.ms)
        .slideY(begin: 0.08, end: 0, duration: 240.ms, curve: Curves.easeOut);
  }
}

class _VerdictButton extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final bool isAnswered;
  final bool? isCorrect;
  final bool isDark;
  final VoidCallback? onTap;

  const _VerdictButton({
    required this.buttonKey,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.isAnswered,
    required this.isCorrect,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected
        ? color.withValues(alpha: isDark ? 0.25 : 0.16)
        : color.withValues(alpha: isDark ? 0.12 : 0.06);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ScaleButton(
        key: buttonKey,
        debounceDuration: const Duration(milliseconds: 120),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(
            minHeight: AcademicWordConstants.minTouchTarget + 12,
          ),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: isSelected ? color : color.withValues(alpha: 0.45),
              width: isSelected ? 2.0 : 1.4,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22.r),
              SizedBox(height: 4.h),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                  color: AcademicWordPalette.primaryText(isDark),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
