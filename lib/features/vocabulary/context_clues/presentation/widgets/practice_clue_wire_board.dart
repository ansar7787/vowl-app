import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_practice_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clue_wire_painter.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clue_wire_passage.dart';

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

class _PracticeClueWireBoardState extends State<PracticeClueWireBoard>
    with SingleTickerProviderStateMixin {
  static const List<Color> _pairColors = [
    AppColors.emerald500,
    AppColors.indigo500,
    AppColors.amber500,
  ];

  final GlobalKey _stageKey = GlobalKey();
  final Map<int, GlobalKey> _leftPinKeys = {};
  final Map<int, GlobalKey> _rightPinKeys = {};
  late final AnimationController _wireAnimController;
  List<ClueWireSegment> _segments = const [];
  final Set<int> _settledLeftIndices = {};
  int? _animatingLeftIdx;

  Color _pairColor(int leftIdx) => _pairColors[leftIdx % _pairColors.length];

  int? _leftForRight(int rightIdx) {
    for (final entry in widget.connectedWires.entries) {
      if (entry.value == rightIdx) return entry.key;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _wireAnimController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          if (mounted) {
            _recomputeSegments();
          }
        });
    WidgetsBinding.instance.addPostFrameCallback((_) => _recomputeSegments());
  }

  @override
  void didUpdateWidget(covariant PracticeClueWireBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _leftPinKeys.clear();
      _rightPinKeys.clear();
      _settledLeftIndices.clear();
      _animatingLeftIdx = null;
      _wireAnimController.value = 1.0;
      _segments = const [];
    } else if (widget.connectedWires.length > oldWidget.connectedWires.length) {
      int? newest;
      for (final leftIdx in widget.connectedWires.keys) {
        if (!oldWidget.connectedWires.containsKey(leftIdx)) {
          newest = leftIdx;
          break;
        }
      }
      _settledLeftIndices.addAll(oldWidget.connectedWires.keys);
      _animatingLeftIdx = newest;
      final reduceMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (reduceMotion) {
        _wireAnimController.value = 1.0;
      } else {
        _wireAnimController.forward(from: 0.0);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _recomputeSegments());
  }

  @override
  void dispose() {
    _wireAnimController.dispose();
    super.dispose();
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
      final isAnimating =
          leftIdx == _animatingLeftIdx &&
          !_settledLeftIndices.contains(leftIdx);
      next.add(
        ClueWireSegment(
          start: stageBox.globalToLocal(lGlobal),
          end: stageBox.globalToLocal(rGlobal),
          color: _pairColor(leftIdx),
          progress: isAnimating ? _wireAnimController.value : 1.0,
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
        ClueWirePassageCard(item: widget.item, isDark: isDark),
        SizedBox(height: 14.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.isSolved
                    ? 'ALL CLUE WIRES CONNECTED!'
                    : (widget.activeLeftPin == null
                          ? 'STEP 1: TAP A WORD ON THE LEFT'
                          : 'STEP 2: TAP ITS MATCHING MEANING ON THE RIGHT'),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: widget.isSolved
                      ? AppColors.emerald500
                      : (isDark
                            ? Colors.amber.shade300
                            : Colors.amber.shade800),
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              '${widget.connectedWires.length}/${widget.item.pairs.length}',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
          ],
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
                      painter: ClueWirePainter(segments: _segments),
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
                            pairColor: _pairColor(idx),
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
                        final leftIdx = _leftForRight(idx);
                        final isConnected = leftIdx != null;
                        return Padding(
                          padding: EdgeInsets.only(bottom: 10.h),
                          child: ClueWireRightPinCard(
                            meaning: widget.rightMeanings[idx],
                            pinKey: _rightKey(idx),
                            connectedColor: leftIdx != null
                                ? _pairColor(leftIdx)
                                : null,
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
          ClueWireInfoBanner(
            text: widget.item.hint,
            color: AppColors.amber500,
            icon: Icons.lightbulb_rounded,
            isDark: isDark,
          ),
        ],
        if (widget.feedbackMessage != null) ...[
          SizedBox(height: 10.h),
          ClueWireInfoBanner(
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
}
