import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Vault Clue Banner for the Prefix & Suffix Practice Phase ("Vault Combination Cracker").
///
/// Displays:
/// - Target Root Word anchor with its base meaning.
/// - Mission prompt and context sentence with an animated `{{gap}}` placeholder.
/// - Vault latch lock status with mechanical horizontal rattle animation on jam.
class PrefixSuffixClueBanner extends StatefulWidget {
  /// The root word being cracked (e.g. "VIEW").
  final String rootWord;

  /// The dictionary meaning of the root word.
  final String rootMeaning;

  /// The contextual sentence containing `{{gap}}` or target usage.
  final String contextSentence;

  /// The currently slotted affix, or null if empty.
  final String? slottedAffix;

  /// The complete synthesized target word displayed upon unlocking.
  final String? targetWord;

  /// Whether the vault lock is currently jammed due to an invalid combination.
  final bool isJammed;

  /// Whether the vault has successfully unlatched.
  final bool isUnlocked;

  const PrefixSuffixClueBanner({
    super.key,
    required this.rootWord,
    required this.rootMeaning,
    required this.contextSentence,
    this.slottedAffix,
    this.targetWord,
    this.isJammed = false,
    this.isUnlocked = false,
  });

  @override
  State<PrefixSuffixClueBanner> createState() => _PrefixSuffixClueBannerState();
}

class _PrefixSuffixClueBannerState extends State<PrefixSuffixClueBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _shakeAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0.0, end: -6.0), weight: 1),
          TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
          TweenSequenceItem(tween: Tween(begin: 6.0, end: -4.0), weight: 2),
          TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
          TweenSequenceItem(tween: Tween(begin: 4.0, end: 0.0), weight: 1),
        ]).animate(
          CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
        );
  }

  @override
  void didUpdateWidget(covariant PrefixSuffixClueBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isJammed && !oldWidget.isJammed) {
      _shakeController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Widget _buildSentenceWithGap(bool isDark) {
    final rawSentence = widget.contextSentence;
    const gapPlaceholder = '{{gap}}';
    final textColor = isDark ? AppColors.slate50 : AppColors.slate900;

    if (!rawSentence.contains(gapPlaceholder)) {
      return Text(
        rawSentence,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 15.sp,
          height: 1.45,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    final parts = rawSentence.split(gapPlaceholder);
    final hasSlotted = widget.slottedAffix != null;
    final slotText =
        widget.isUnlocked && (widget.targetWord?.isNotEmpty ?? false)
        ? widget.targetWord!
        : (widget.slottedAffix ?? ' _ _ _ ');

    final Color slotBorder;
    final Color slotBg;
    final Color slotFg;
    if (widget.isUnlocked) {
      slotBorder = isDark ? AppColors.emerald400 : AppColors.emerald600;
      slotBg = isDark ? const Color(0xFF0A2E23) : AppColors.emerald50;
      slotFg = isDark ? AppColors.emerald400 : AppColors.emerald950;
    } else if (widget.isJammed) {
      slotBorder = AppColors.rose500;
      slotBg = isDark ? const Color(0xFF2B1218) : AppColors.red50;
      slotFg = isDark ? const Color(0xFFFDA4AF) : AppColors.rose700;
    } else if (hasSlotted) {
      slotBorder = isDark ? AppColors.indigo400 : AppColors.indigo500;
      slotBg = isDark ? AppColors.indigo950 : AppColors.indigo50;
      slotFg = isDark ? AppColors.indigo400 : AppColors.indigo600;
    } else {
      slotBorder = isDark ? AppColors.slate600 : AppColors.slate300;
      slotBg = isDark ? AppColors.slate800 : AppColors.slate100;
      slotFg = isDark ? AppColors.slate400 : AppColors.slate500;
    }

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 15.sp,
          height: 1.45,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
        children: [
          TextSpan(text: parts[0]),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: slotBg,
                borderRadius: BorderRadius.circular(6.r),
                border: Border.all(color: slotBorder, width: 1.5),
              ),
              child: Text(
                slotText,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: slotFg,
                ),
              ),
            ),
          ),
          if (parts.length > 1) TextSpan(text: parts[1]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color borderColor;
    final Color statusBg;
    final Color statusFg;
    final IconData lockIcon;
    final String statusLabel;

    if (widget.isUnlocked) {
      borderColor = AppColors.emerald500;
      statusBg = isDark ? const Color(0xFF0A2E23) : AppColors.emerald50;
      statusFg = isDark ? AppColors.emerald400 : AppColors.emerald600;
      lockIcon = Icons.lock_open_rounded;
      statusLabel = 'Unlocked!';
    } else if (widget.isJammed) {
      borderColor = AppColors.rose500;
      statusBg = isDark ? const Color(0xFF2B1218) : AppColors.red50;
      statusFg = isDark ? const Color(0xFFFDA4AF) : AppColors.rose700;
      lockIcon = Icons.lock_clock_rounded;
      statusLabel = 'Not quite — try again';
    } else {
      borderColor = isDark ? AppColors.slate700 : AppColors.slate200;
      statusBg = isDark ? AppColors.slate800 : AppColors.slate100;
      statusFg = isDark ? AppColors.slate300 : AppColors.slate600;
      lockIcon = Icons.lock_outline_rounded;
      statusLabel = 'Find the missing affix';
    }

    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Status Header
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Lock Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(lockIcon, size: 14.sp, color: statusFg),
                      SizedBox(width: 4.w),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                          color: statusFg,
                        ),
                      ),
                    ],
                  ),
                ),

                // Root Word Indicator
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.indigo950 : AppColors.indigo50,
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: AppColors.indigo500.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Root: ',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate600,
                        ),
                      ),
                      Text(
                        widget.rootWord,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),

            // Sentence Clue
            _buildSentenceWithGap(isDark),
            SizedBox(height: 8.h),

            // Root Meaning Hint
            if (widget.rootMeaning.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                'Root meaning: "${widget.rootMeaning}"',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5.sp,
                  fontStyle: FontStyle.italic,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
