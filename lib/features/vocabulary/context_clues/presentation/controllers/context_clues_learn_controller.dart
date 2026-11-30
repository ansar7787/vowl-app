import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_phase_data_source.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_learn_item.dart';

/// Manages Learn clue highlighting, deduction reveal, and live reply state.
class ContextCluesLearnController {
  final ContextCluesPhaseDataSource _dataSource;

  ContextCluesLearnController({ContextCluesPhaseDataSource? dataSource})
    : _dataSource = dataSource ?? const AssetContextCluesPhaseDataSource();

  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);
  final ValueNotifier<List<ContextCluesLearnItem>> items =
      ValueNotifier<List<ContextCluesLearnItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<Set<int>> paintedIndices = ValueNotifier<Set<int>>({});
  final ValueNotifier<bool> isClueUnlocked = ValueNotifier<bool>(false);
  final ValueNotifier<String?> nudgeMessage = ValueNotifier<String?>(null);
  final ValueNotifier<String?> helperGlossMessage = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<int?> selectedReplyIndex = ValueNotifier<int?>(null);
  final ValueNotifier<bool> isReplyCorrect = ValueNotifier<bool>(false);
  final ValueNotifier<int> shakeTick = ValueNotifier<int>(0);

  bool _disposed = false;

  ContextCluesLearnItem? get currentItem {
    final list = items.value;
    if (list.isEmpty || currentIndex.value >= list.length) return null;
    return list[currentIndex.value];
  }

  int get totalCluesForCurrent {
    final item = currentItem;
    if (item == null) return 0;
    return item.tokens.where((t) => t.isClueWord).length;
  }

  int get paintedCluesCount {
    final item = currentItem;
    if (item == null) return 0;
    return paintedIndices.value
        .where((idx) => idx < item.tokens.length && item.tokens[idx].isClueWord)
        .length;
  }

  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = await _dataSource.loadLearnItems(level, bundle: bundle);
      if (_disposed) return;
      items.value = loaded;
      currentIndex.value = 0;
      _resetItemState();
    } on ContextCluesDataException catch (e) {
      if (_disposed) return;
      items.value = const [];
      errorMessage.value = e.message;
    } catch (_) {
      if (_disposed) return;
      items.value = const [];
      errorMessage.value =
          'Could not load Context Clues Learn exercises. Please try again.';
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void paintToken(int index) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.tokens.length) return;
    if (isClueUnlocked.value) return;

    final token = item.tokens[index];
    if (token.isClueWord) {
      if (paintedIndices.value.contains(index)) return;
      final updated = Set<int>.from(paintedIndices.value)..add(index);
      paintedIndices.value = updated;
      nudgeMessage.value = null;
      helperGlossMessage.value = null;

      final totalClues = totalCluesForCurrent;
      final requiredClues = totalClues <= 1
          ? totalClues
          : (totalClues >= 3 ? 2 : 1);
      if (paintedCluesCount >= requiredClues) {
        paintedIndices.value = item.tokens
            .where((t) => t.isClueWord)
            .map((t) => t.index)
            .toSet();
        isClueUnlocked.value = true;
      }
    } else if (!token.isTargetWord) {
      final gloss = item.helperGlosses[token.normalized];
      if (gloss != null) {
        helperGlossMessage.value = '${token.display}: $gloss';
        nudgeMessage.value = null;
        return;
      }
      helperGlossMessage.value = null;
      nudgeMessage.value = _strategyCoachingTip(item.word, item.clueType);
      shakeTick.value++;
    }
  }

  String _strategyCoachingTip(String word, String clueType) {
    switch (clueType.trim().toLowerCase()) {
      case 'contrast':
        return 'Contrast clue: scan around "$word" for opposites or shift words like "but", "instead", or "although".';
      case 'causeeffect':
      case 'cause_effect':
        return 'Cause & effect clue: look for what happened because of "$word" (reasons or results).';
      case 'example':
        return 'Example clue: look for concrete actions or examples connected to "$word".';
      default:
        return 'Restatement clue: look closely around "$word" for words that directly explain it.';
    }
  }

  void revealAllCluesAssist() {
    final item = currentItem;
    if (item == null) return;
    paintedIndices.value = item.tokens
        .where((t) => t.isClueWord)
        .map((t) => t.index)
        .toSet();
    nudgeMessage.value = null;
    helperGlossMessage.value = null;
    isClueUnlocked.value = true;
  }

  void selectReply(int index) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.replyOptions.length) return;
    selectedReplyIndex.value = index;
    final chosen = item.replyOptions[index];
    isReplyCorrect.value = chosen.isNatural;
    if (!chosen.isNatural) {
      shakeTick.value++;
    }
  }

  bool nextItem() {
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value++;
      _resetItemState();
      return true;
    }
    return false;
  }

  bool previousItem() {
    if (currentIndex.value > 0) {
      currentIndex.value--;
      _resetItemState();
      return true;
    }
    return false;
  }

  void _resetItemState() {
    paintedIndices.value = {};
    isClueUnlocked.value = totalCluesForCurrent == 0;
    nudgeMessage.value = null;
    helperGlossMessage.value = null;
    selectedReplyIndex.value = null;
    isReplyCorrect.value = false;
  }

  void dispose() {
    _disposed = true;
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    paintedIndices.dispose();
    isClueUnlocked.dispose();
    nudgeMessage.dispose();
    helperGlossMessage.dispose();
    selectedReplyIndex.dispose();
    isReplyCorrect.dispose();
    shakeTick.dispose();
  }
}
