import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Instruction banner guiding users to select or adjust the grammatical tense.
class TenseMasteryInstruction extends StatelessWidget {
  /// The primary theme accent color.
  final Color primaryColor;

  /// The instruction text describing the objective.
  final String? instruction;

  /// Creates a [TenseMasteryInstruction] widget.
  const TenseMasteryInstruction({
    super.key,
    required this.primaryColor,
    this.instruction,
  });

  String _resolveInstruction(BuildContext context) {
    final fallback = context.tr(
      'tense_mastery.select_correct_tense',
      fallback: 'Select the correct tense',
    );
    final text = instruction?.trim();
    if (text == null || text.isEmpty) {
      return fallback;
    }
    // Normalize legacy/buzzwordy prompts if present
    final lower = text.toLowerCase();
    if (lower.contains("timeline") || lower.contains("shift through time")) {
      return fallback;
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final displayInstruction = _resolveInstruction(context);
    return Semantics(
      label: displayInstruction,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20.w),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: primaryColor.withValues(alpha: 0.2),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule_rounded, size: 16.r, color: primaryColor),
            SizedBox(width: 8.w),
            Flexible(
              child: Text(
                displayInstruction,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                  letterSpacing: 0.3,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
