import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Silent-environment Practice ear check: instead of skipping a pass for free,
/// learners listen and tap the stressed anchor word(s) to unlock the step.
class QuietStressTapQuiz extends StatefulWidget {
  final List<String> words;
  final Set<int> anchorIndices;
  final VoidCallback onPassed;

  const QuietStressTapQuiz({
    super.key,
    required this.words,
    required this.anchorIndices,
    required this.onPassed,
  });

  @override
  State<QuietStressTapQuiz> createState() => _QuietStressTapQuizState();
}

class _QuietStressTapQuizState extends State<QuietStressTapQuiz> {
  final ValueNotifier<Set<int>> _selected = ValueNotifier(<int>{});
  final ValueNotifier<String?> _feedback = ValueNotifier(null);

  Set<int> get _expectedAnchors =>
      widget.anchorIndices.isNotEmpty ? widget.anchorIndices : const {0};

  @override
  void didUpdateWidget(covariant QuietStressTapQuiz oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.words != widget.words ||
        oldWidget.anchorIndices.length != widget.anchorIndices.length) {
      _selected.value = <int>{};
      _feedback.value = null;
    }
  }

  @override
  void dispose() {
    _selected.dispose();
    _feedback.dispose();
    super.dispose();
  }

  void _toggle(int idx) {
    final next = Set<int>.from(_selected.value);
    if (!next.add(idx)) next.remove(idx);
    _selected.value = next;
    _feedback.value = null;

    if (next.length == _expectedAnchors.length) {
      final isExact =
          next.containsAll(_expectedAnchors) &&
          _expectedAnchors.containsAll(next);
      if (isExact) {
        widget.onPassed();
      } else {
        _feedback.value =
            'Listen once more — tap the ${_expectedAnchors.length} word(s) spoken loudest.';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final goldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );

    return ValueListenableBuilder<Set<int>>(
      valueListenable: _selected,
      builder: (context, picked, _) {
        return Column(
          key: const Key('practice_quiet_stress_quiz'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Can\'t speak right now? Listen above and tap the ${_expectedAnchors.length} stressed word(s):',
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: secondaryInk,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6.w,
              runSpacing: 6.h,
              children: List.generate(widget.words.length, (i) {
                final isPicked = picked.contains(i);
                return ScaleButton(
                  key: Key('quiet_stress_word_$i'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => _toggle(i),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: isPicked
                          ? CategoryColors.eliteMastery.withValues(alpha: 0.18)
                          : (dark ? AppColors.slate800 : AppColors.slate100),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isPicked
                            ? CategoryColors.eliteMastery
                            : (dark ? AppColors.slate700 : AppColors.slate300),
                      ),
                    ),
                    child: Text(
                      widget.words[i],
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: isPicked ? goldInk : primaryInk,
                      ),
                    ),
                  ),
                );
              }),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: _feedback,
              builder: (context, msg, _) {
                if (msg == null) return const SizedBox.shrink();
                return Padding(
                  padding: EdgeInsets.only(top: 8.h),
                  child: Text(
                    msg,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: goldInk,
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
