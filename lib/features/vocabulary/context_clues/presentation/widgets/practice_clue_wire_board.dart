import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_practice_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clue_wire_painter.dart';

/// Two-column Visual Clue Wire puzzle with a dedicated center Bezier gutter.
class PracticeClueWireBoard extends StatefulWidget {
  final ContextCluesPracticeItem item;
  final List<String> rightMeanings;
  final int? activeLeftPin;
  final Map<int, int> connectedWires;
  final bool hintVisible;
  final String? feedbackMessage;
  final bool isSolved;
  final int shakeTick;
  final ValueChanged<int> onSelectLeftPin;
  final ValueChanged<int> onSelectRightPin;

  const PracticeClueWireBoard({
    super.key,
    required this.item,
    required this.rightMeanings,
    required this.activeLeftPin,
    required this.connectedWires,
    required this.hintVisible,
    required this.feedbackMessage,
    required this.isSolved,
    required this.shakeTick,
    required this.onSelectLeftPin,
    required this.onSelectRightPin,
  });

  @override
  State<PracticeClueWireBoard> createState() => _PracticeClueWireBoardState();
}

class _PracticeClueWireBoardState extends State<PracticeClueWireBoard> {
  final GlobalKey _stageKey = GlobalKey();
  final Map<int, GlobalKey> _leftPinKeys = {};
  final Map<int, GlobalKey> _rightPinKeys = {};
  List<ClueWireSegment> _segments = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recomputeSegments());
  }

  @override
  void didUpdateWidget(covariant PracticeClueWireBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _leftPinKeys.clear();
      _rightPinKeys.clear();
      _segments = const [];
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _recomputeSegments());
  }

  GlobalKey _leftKey(int idx) =>
      _leftPinKeys.putIfAbsent(idx, () => GlobalKey());

  GlobalKey _rightKey(int idx) =>
      _rightPinKeys.putIfAbsent(idx, () => GlobalKey());

  void _recomputeSegments() {
    if (!mounted) return;
    final stageCtx = _stageKey.currentContext;
    if (stageCtx == null) return;
    final stageBox = stageCtx.findRenderObject() as RenderBox?;
    if (stageBox == null || !stageBox.hasSize) return;

    final next = <ClueWireSegment>[];
    widget.connectedWires.forEach((leftIdx, rightIdx) {
      final lCtx = _leftPinKeys[leftIdx]?.currentContext;
      final rCtx = _rightPinKeys[rightIdx]?.currentContext;
      if (lCtx == null || rCtx == null) return;
      final lBox = lCtx.findRenderObject() as RenderBox?;
      final rBox = rCtx.findRenderObject() as RenderBox?;
      if (lBox == null || rBox == null || !lBox.hasSize || !rBox.hasSize) {
        return;
      }

      final lGlobal = lBox.localToGlobal(lBox.size.center(Offset.zero));
      final rGlobal = rBox.localToGlobal(rBox.size.center(Offset.zero));
      next.add(
        ClueWireSegment(
          start: stageBox.globalToLocal(lGlobal),
          end: stageBox.globalToLocal(rGlobal),
        ),
      );
    });

    if (mounted) {
      setState(() {
        _segments = next;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPassageCard(isDark),
        SizedBox(height: 14.h),
        Text(
          'CONNECT EACH WORD & CLUE TO ITS MEANING',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
          ),
        ),
        SizedBox(height: 10.h),
        ShakeableWrapper(
          shakeCount: widget.shakeTick,
          offset: 4.0,
          child: Stack(
            key: _stageKey,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: ClueWirePainter(
                        segments: _segments,
                        color: AppColors.emerald500,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: List.generate(widget.item.pairs.length, (idx) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: 10.h),
                          child: ClueWireLeftPinCard(
                            pair: widget.item.pairs[idx],
                            pinKey: _leftKey(idx),
                            isConnected: widget.connectedWires.containsKey(idx),
                            isActive: widget.activeLeftPin == idx,
                            isDark: isDark,
                            onTap: () => widget.onSelectLeftPin(idx),
                          ),
                        );
                      }),
                    ),
                  ),
                  SizedBox(width: 44.w),
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: List.generate(widget.rightMeanings.length, (
                        idx,
                      ) {
                        final isConnected = widget.connectedWires.containsValue(
                          idx,
                        );
                        return Padding(
                          padding: EdgeInsets.only(bottom: 10.h),
                          child: ClueWireRightPinCard(
                            meaning: widget.rightMeanings[idx],
                            pinKey: _rightKey(idx),
                            isConnected: isConnected,
                            hasActiveLeft: widget.activeLeftPin != null,
                            canTap: !isConnected && !widget.isSolved,
                            isDark: isDark,
                            onTap: () => widget.onSelectRightPin(idx),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.hintVisible) ...[
          SizedBox(height: 10.h),
          _buildInfoBanner(
            text: widget.item.hint,
            color: AppColors.amber500,
            icon: Icons.lightbulb_rounded,
            isDark: isDark,
          ),
        ],
        if (widget.feedbackMessage != null) ...[
          SizedBox(height: 10.h),
          _buildInfoBanner(
            text: widget.feedbackMessage!,
            color: widget.isSolved ? AppColors.emerald500 : AppColors.indigo500,
            icon: widget.isSolved
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            isDark: isDark,
          ),
        ],
      ],
    );
  }

  Widget _buildPassageCard(bool isDark) {
    final targetWords = widget.item.pairs
        .map((p) => p.word.toLowerCase())
        .toSet();
    final rawWords = widget.item.passage.split(RegExp(r'\s+'));

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'CLUE WIRE',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? Colors.amber.shade300
                          : Colors.amber.shade800,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              TtsSpeakerButtonWidget(
                text: widget.item.passage,
                color: Colors.amber.shade600,
                size: 20.r,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text.rich(
            TextSpan(
              children: rawWords.map((token) {
                final clean = token.toLowerCase().replaceAll(
                  RegExp(r'[^a-z0-9-]'),
                  '',
                );
                final isTarget = targetWords.contains(clean);
                return TextSpan(
                  text: '$token ',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.5.sp,
                    height: 1.5,
                    fontWeight: isTarget ? FontWeight.w800 : FontWeight.w500,
                    color: isTarget
                        ? (isDark ? AppColors.indigo400 : AppColors.indigo600)
                        : (isDark ? AppColors.slate200 : AppColors.slate800),
                    decoration: isTarget
                        ? TextDecoration.underline
                        : TextDecoration.none,
                  ),
                );
              }).toList(),
            ),
            softWrap: true,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner({
    required String text,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.09),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.r, color: color),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AppColors.slate900,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
