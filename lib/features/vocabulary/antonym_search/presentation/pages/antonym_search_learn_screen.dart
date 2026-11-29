import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_progress_recorder.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_confusable_drawer.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_split_curtain_card.dart';

/// Interactive Learn phase screen for Antonym Search: Split-Curtain Wipe Card.
class AntonymSearchLearnScreen extends StatefulWidget {
  final int level;

  const AntonymSearchLearnScreen({super.key, required this.level});

  @override
  State<AntonymSearchLearnScreen> createState() =>
      _AntonymSearchLearnScreenState();
}

class _AntonymSearchLearnScreenState extends State<AntonymSearchLearnScreen> {
  late final AntonymLearnController _controller;
  bool _didStartLoad = false;

  @override
  void initState() {
    super.initState();
    _controller = AntonymLearnController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartLoad) {
      _didStartLoad = true;
      _controller.loadLevel(
        widget.level,
        bundle: DefaultAssetBundle.of(context),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onActionPressed() {
    final moved = _controller.nextPair();
    if (!moved) {
      PhaseProgressRecorder.recordPhaseCompleted(
        context,
        gameType: 'antonymSearch',
        level: widget.level,
        phase: 'learn',
      );
      context.pushReplacement(
        '/practice?category=vocabulary&gameType=antonymSearch&level=${widget.level}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, loading, _) {
        if (loading) {
          return Scaffold(
            backgroundColor: isDark ? AppColors.slate950 : AppColors.slate50,
            body: const SafeArea(child: GameShimmerLoading()),
          );
        }

        return ListenableBuilder(
          listenable: Listenable.merge([
            _controller.pairs,
            _controller.currentIndex,
          ]),
          builder: (context, _) {
            final pairs = _controller.pairs.value;
            final index = _controller.currentIndex.value;
            final pair = (pairs.isNotEmpty && index < pairs.length)
                ? pairs[index]
                : null;
            final isLast = pairs.isEmpty || index >= pairs.length - 1;

            return LearnPhaseScaffold(
              title: pairs.isEmpty
                  ? 'Split Reality'
                  : 'Split Reality (${index + 1}/${pairs.length})',
              gameType: 'antonymSearch',
              level: widget.level,
              onPrevious: index > 0 ? _controller.previousPair : null,
              onComplete: _onActionPressed,
              actionLabel: isLast ? 'Start Practice' : 'Next Opposite Pair',
              child: pair == null
                  ? const Center(child: Text('No learn content available.'))
                  : SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 12.h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ValueListenableBuilder<double>(
                            valueListenable: _controller.curtainFraction,
                            builder: (context, fraction, _) {
                              return LearnSplitCurtainCard(
                                pair: pair,
                                curtainFraction: fraction,
                                onDragUpdateFraction: _controller.updateCurtain,
                                onDragEnd: _controller.releaseCurtainDrag,
                                onSnapSide: (opp) =>
                                    _controller.snapCurtain(showOpposite: opp),
                                onSpeak: _controller.speak,
                              );
                            },
                          ),
                          SizedBox(height: 16.h),
                          ValueListenableBuilder<bool>(
                            valueListenable: _controller.showConfusable,
                            builder: (context, expanded, _) {
                              return LearnConfusableDrawer(
                                confusableWord: pair.confusableWord,
                                confusableNote: pair.confusableNote,
                                nativeTip: pair.nativeTip,
                                isExpanded: expanded,
                                onToggle: _controller.toggleConfusable,
                              );
                            },
                          ),
                          SizedBox(height: 16.h),
                        ],
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}
