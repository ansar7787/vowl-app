import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_card.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_learn_echo_card.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Learn Phase screen for Accent Shadowing: "Flat vs. Native Decoder".
class AccentShadowingLearnScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onCompleteOverride;
  final AccentShadowingVoiceController? voiceController;

  const AccentShadowingLearnScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onCompleteOverride,
    this.voiceController,
  });

  @override
  State<AccentShadowingLearnScreen> createState() =>
      _AccentShadowingLearnScreenState();
}

class _AccentShadowingLearnScreenState
    extends State<AccentShadowingLearnScreen> {
  final ScrollController _scrollController = ScrollController();
  late final AccentShadowingVoiceController _voice;
  late final bool _ownsVoiceController;

  final ValueNotifier<bool> _isLoading = ValueNotifier(true);
  final ValueNotifier<String?> _loadError = ValueNotifier(null);
  final ValueNotifier<List<Map<String, dynamic>>> _quests = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> _currentIndex = ValueNotifier(0);
  final ValueNotifier<bool> _showNativeFlow = ValueNotifier(true);
  final ValueNotifier<bool> _hasEchoed = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _ownsVoiceController = widget.voiceController == null;
    _voice = widget.voiceController ?? AccentShadowingVoiceController();
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    _loadCurriculum();
  }

  @override
  void dispose() {
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    if (_ownsVoiceController) _voice.dispose();
    _scrollController.dispose();
    _isLoading.dispose();
    _loadError.dispose();
    _quests.dispose();
    _currentIndex.dispose();
    _showNativeFlow.dispose();
    _hasEchoed.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    _isLoading.value = true;
    _loadError.value = null;
    try {
      final levelQuests = await ElitePhaseHelper.loadQuests(
        gameType: 'accentShadowing',
        phase: 'learn',
        level: widget.level,
        assetLoader: widget.assetLoader,
      );
      if (!mounted) return;
      if (levelQuests.isEmpty) {
        _loadError.value = 'No phrases found for this level yet.';
      } else {
        _quests.value = levelQuests;
      }
    } catch (_) {
      if (mounted) {
        _loadError.value =
            'Could not load Accent Shadowing phrases. Please try again.';
      }
    } finally {
      if (mounted) _isLoading.value = false;
    }
  }

  void _onNextOrComplete() {
    final quests = _quests.value;
    if (quests.isEmpty) return;

    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    _voice.selectionHaptic();

    if (_currentIndex.value < quests.length - 1) {
      _currentIndex.value++;
      _showNativeFlow.value = true;
      _hasEchoed.value = false;
      _voice.resetForNewPrompt();
      ElitePhaseHelper.resetScroll(context, _scrollController);
    } else {
      ElitePhaseHelper.completePhase(
        context,
        gameType: 'accentShadowing',
        level: widget.level,
        phase: 'learn',
        onOverrideComplete: widget.onCompleteOverride,
      );
    }
  }

  void _onPrevious() {
    if (_currentIndex.value <= 0) return;
    PhaseTtsHelper.stopAll(stopService: true);
    _voice.stopAllAudio();
    _voice.selectionHaptic();
    _currentIndex.value--;
    _showNativeFlow.value = true;
    _hasEchoed.value = false;
    _voice.resetForNewPrompt();
    ElitePhaseHelper.resetScroll(context, _scrollController);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _isLoading,
        _loadError,
        _quests,
        _currentIndex,
      ]),
      builder: (context, _) {
        final loading = _isLoading.value;
        final error = _loadError.value;
        final quests = _quests.value;
        final index = _currentIndex.value;
        final hasMore = quests.isNotEmpty && index < quests.length - 1;

        return LearnPhaseScaffold(
          title: 'Accent Shadowing',
          gameType: 'accentShadowing',
          level: widget.level,
          isLoading: loading,
          isActionEnabled: !loading && error == null && quests.isNotEmpty,
          actionLabel: hasMore ? 'Next Phrase' : 'Start Practice',
          onComplete: _onNextOrComplete,
          onPrevious: index > 0 ? _onPrevious : null,
          child: _buildBody(context, loading, error, quests, index),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool loading,
    String? error,
    List<Map<String, dynamic>> quests,
    int index,
  ) {
    if (loading) {
      return const GameShimmerLoading(
        includeHeader: false,
        includeFooter: false,
      );
    }
    if (error != null || quests.isEmpty) {
      return GameErrorView(
        message: error ?? 'Unable to load phrases for this level.',
        primaryColor: CategoryColors.eliteMastery,
        onRetry: _loadCurriculum,
      );
    }

    final current = quests[index];
    final targetPhrase = current['targetPhrase'] as String? ?? '';
    final flatBreakdown =
        current['flatBreakdown'] as String? ??
        AccentShadowingVoiceController.toSpacedFlatText(targetPhrase);
    final nativeGuide = current['nativeSpokenGuide'] as String? ?? targetPhrase;
    final ipa = current['ipa'] as String? ?? '';
    final scenario = current['scenario'] as String? ?? '';
    final mouthTip = current['mouthTip'] as String? ?? '';
    final linkingNotes = (current['linkingNotes'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    final speedLevel = (current['speedLevel'] as num? ?? 0.85).toDouble();
    final cefr = (current['cefr'] as String? ?? '').trim();
    final intonationTone = current['intonationTone'] as String? ?? 'fall';
    final stressIndices =
        (current['stressIndices'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toSet() ??
        const <int>{};
    final explanation = current['explanation'] as String? ?? '';
    final words = targetPhrase
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );

    return PhaseScrollbar(
      controller: _scrollController,
      category: 'elite_mastery',
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  key: const Key('learn_progress_badge'),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: CategoryColors.eliteMastery.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    'Phrase ${index + 1} of ${quests.length}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: categoryInk,
                    ),
                  ),
                ),
                if (cefr.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      cefr,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: ElitePhaseHelper.accentInk(
                          context,
                          AppColors.emerald500,
                          AppColors.emerald600,
                        ),
                      ),
                    ),
                  ),
                Text(
                  'Tap any word to hear it',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: ElitePhaseHelper.secondaryInk(context),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            ListenableBuilder(
              listenable: Listenable.merge([
                _showNativeFlow,
                _voice.isPlayingBack,
                _voice.playingLabel,
                _voice.matchedWordIndices,
              ]),
              builder: (context, _) {
                return AccentShadowingContrastCard(
                  targetPhrase: targetPhrase,
                  flatBreakdown: flatBreakdown,
                  nativeSpokenGuide: nativeGuide,
                  ipa: ipa,
                  scenario: scenario,
                  mouthTip: mouthTip,
                  linkingNotes: linkingNotes,
                  showNativeFlow: _showNativeFlow.value,
                  isPlayingAudio: _voice.isPlayingBack.value,
                  activeAudioLabel: _voice.playingLabel.value,
                  matchedWordIndices: _voice.matchedWordIndices.value,
                  stressIndices: stressIndices,
                  intonationTone: intonationTone,
                  onWordTap: (word) => _voice.playTts(
                    text: word,
                    speedMultiplier: 0.90,
                    label: 'word',
                  ),
                  onToggleMode: () {
                    _voice.selectionHaptic();
                    _showNativeFlow.value = !_showNativeFlow.value;
                  },
                  onPlayFlat: () {
                    _showNativeFlow.value = false;
                    _voice.playTts(
                      text: AccentShadowingVoiceController.toSpacedFlatText(
                        targetPhrase,
                      ),
                      speedMultiplier: 0.72,
                      label: 'flat',
                    );
                  },
                  onPlayNative: () {
                    _showNativeFlow.value = true;
                    _voice.playTts(
                      text: targetPhrase,
                      speedMultiplier: speedLevel,
                      label: 'native',
                    );
                  },
                );
              },
            ),
            SizedBox(height: 12.h),
            AccentShadowingLearnEchoCard(
              voice: _voice,
              words: words,
              hasEchoed: _hasEchoed,
              targetPhrase: targetPhrase,
              explanation: explanation,
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }
}
