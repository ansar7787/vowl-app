import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Immutable pair extracted from a Mastery quest for Double-Lock Pair Rush.
@immutable
class CollocationTargetPair {
  final String anchor;
  final String partner;
  final String fullPair;

  const CollocationTargetPair({
    required this.anchor,
    required this.partner,
    required this.fullPair,
  });
}

/// Controller for Collocations Mastery phase ("Double-Lock Pair Rush").
class CollocationsMasteryController {
  final Random _random;
  final CollocationMistakeVault _mistakeVault;
  final Duration _mismatchDelay;

  CollocationsMasteryController({
    Random? random,
    CollocationMistakeVault? mistakeVault,
    Duration mismatchDelay = const Duration(milliseconds: 220),
  }) : _random = random ?? Random(),
       _mistakeVault = mistakeVault ?? CollocationMistakeVault(),
       _mismatchDelay = mismatchDelay;

  final ValueNotifier<List<String>> poolTiles = ValueNotifier(const []);
  final ValueNotifier<Set<String>> usedTiles = ValueNotifier(const {});
  final ValueNotifier<Set<String>> eliminatedHintTiles = ValueNotifier(
    const {},
  );
  final ValueNotifier<int> activeSentenceIndex = ValueNotifier(0);
  final ValueNotifier<String?> selectedFirstTile = ValueNotifier(null);
  final ValueNotifier<bool> sentence1Locked = ValueNotifier(false);
  final ValueNotifier<bool> sentence2Locked = ValueNotifier(false);
  final ValueNotifier<int> comboStreak = ValueNotifier(0);
  final ValueNotifier<int> bestStreak = ValueNotifier(0);
  final ValueNotifier<int> sessionXpBonus = ValueNotifier(0);
  final ValueNotifier<bool?> flashStatus = ValueNotifier(null);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<String?> statusBanner = ValueNotifier(null);
  final ValueNotifier<bool> isBoardLocked = ValueNotifier(false);

  String? _loadedQuestId;
  List<CollocationTargetPair> _targetPairs = const [];
  Timer? _flashTimer;
  Timer? _mismatchTimer;
  bool _hadMismatchInQuest = false;
  bool _disposed = false;

  List<CollocationTargetPair> get targetPairs => _targetPairs;

  /// Extracts up to two anchor+partner pairs defensively from [quest].
  static List<CollocationTargetPair> extractTargetPairs(VocabularyQuest quest) {
    final rawPairs = quest.collocations ?? const <String>[];
    final evidence = quest.evidenceWords ?? const <String>[];
    final pairs = <CollocationTargetPair>[];

    for (int i = 0; i < rawPairs.length && pairs.length < 2; i++) {
      final full = rawPairs[i].trim();
      if (full.isEmpty) continue;
      final hintAnchor = i < evidence.length ? evidence[i].trim() : '';
      pairs.add(_splitPair(full, hintAnchor));
    }

    if (pairs.isEmpty) {
      final anchor = (quest.word ?? '').split('/').first.trim();
      final fallbackFull = (quest.correctAnswer ?? anchor).trim();
      if (fallbackFull.isNotEmpty) {
        pairs.add(_splitPair(fallbackFull, anchor));
      }
    }

    return pairs;
  }

  static CollocationTargetPair _splitPair(String fullPair, String anchorHint) {
    final normalizedFull = fullPair.trim();
    if (anchorHint.isNotEmpty &&
        normalizedFull.toLowerCase().startsWith(anchorHint.toLowerCase())) {
      final rest = normalizedFull.substring(anchorHint.length).trim();
      if (rest.isNotEmpty) {
        return CollocationTargetPair(
          anchor: anchorHint,
          partner: rest,
          fullPair: normalizedFull,
        );
      }
    }
    final firstSpace = normalizedFull.indexOf(' ');
    if (firstSpace > 0 && firstSpace < normalizedFull.length - 1) {
      return CollocationTargetPair(
        anchor: normalizedFull.substring(0, firstSpace).trim(),
        partner: normalizedFull.substring(firstSpace + 1).trim(),
        fullPair: normalizedFull,
      );
    }
    return CollocationTargetPair(
      anchor: normalizedFull,
      partner: normalizedFull,
      fullPair: normalizedFull,
    );
  }

  void loadQuest(VocabularyQuest quest, {bool forceReset = false}) {
    if (_disposed) return;
    if (!forceReset && _loadedQuestId == quest.id) return;

    _loadedQuestId = quest.id;
    _targetPairs = extractTargetPairs(quest);

    final rawOptions = quest.options ?? const <String>[];
    final uniquePool = <String>[];
    final seen = <String>{};
    for (final opt in rawOptions) {
      final trimmed = opt.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        uniquePool.add(trimmed);
      }
    }
    for (final pair in _targetPairs) {
      if (pair.anchor.isNotEmpty && seen.add(pair.anchor.toLowerCase())) {
        uniquePool.add(pair.anchor);
      }
      if (pair.partner.isNotEmpty && seen.add(pair.partner.toLowerCase())) {
        uniquePool.add(pair.partner);
      }
    }
    uniquePool.shuffle(_random);

    _flashTimer?.cancel();
    _mismatchTimer?.cancel();
    _hadMismatchInQuest = false;
    poolTiles.value = uniquePool;
    usedTiles.value = const {};
    eliminatedHintTiles.value = const {};
    activeSentenceIndex.value = 0;
    selectedFirstTile.value = null;
    sentence1Locked.value = false;
    sentence2Locked.value = false;
    flashStatus.value = null;
    statusBanner.value = null;
    isBoardLocked.value = false;
  }

  void resetSession() {
    if (_disposed) return;
    _loadedQuestId = null;
    comboStreak.value = 0;
    bestStreak.value = 0;
    sessionXpBonus.value = 0;
    _flashTimer?.cancel();
    _mismatchTimer?.cancel();
    flashStatus.value = null;
    statusBanner.value = null;
    isBoardLocked.value = false;
  }

  void selectSentence(int index) {
    if (_disposed || isBoardLocked.value) return;
    if (index == 0 && !sentence1Locked.value) {
      activeSentenceIndex.value = 0;
      selectedFirstTile.value = null;
    } else if (index == 1 &&
        !sentence2Locked.value &&
        _targetPairs.length > 1) {
      activeSentenceIndex.value = 1;
      selectedFirstTile.value = null;
    }
  }

  void onTileTapped(
    String tile, {
    required VocabularyQuest quest,
    required VoidCallback onAllLocked,
    required void Function(String attempt) onMismatch,
  }) {
    if (_disposed || isBoardLocked.value) return;
    final lowerTile = tile.toLowerCase();
    if (usedTiles.value.contains(lowerTile) ||
        eliminatedHintTiles.value.contains(lowerTile)) {
      return;
    }

    final idx = activeSentenceIndex.value;
    if (idx < 0 || idx >= _targetPairs.length) return;

    final first = selectedFirstTile.value;
    if (first == null) {
      selectedFirstTile.value = tile;
      return;
    }

    if (first.toLowerCase() == lowerTile) {
      selectedFirstTile.value = null;
      return;
    }

    final target = _targetPairs[idx];
    final expectedSet = {
      target.anchor.toLowerCase(),
      target.partner.toLowerCase(),
    };
    final chosenSet = {first.toLowerCase(), lowerTile};

    if (chosenSet.length == expectedSet.length &&
        chosenSet.containsAll(expectedSet)) {
      selectedFirstTile.value = null;
      usedTiles.value = {...usedTiles.value, ...chosenSet};
      final nextStreak = comboStreak.value + 1;
      comboStreak.value = nextStreak;
      if (nextStreak > bestStreak.value) {
        bestStreak.value = nextStreak;
      }
      sessionXpBonus.value = sessionXpBonus.value + (10 * nextStreak);
      statusBanner.value = null;
      _triggerFlash(true);
      _speak(target.fullPair);

      final nextLocked1 = sentence1Locked.value || idx == 0;
      final nextLocked2 = sentence2Locked.value || idx == 1;
      sentence1Locked.value = nextLocked1;
      sentence2Locked.value = nextLocked2;

      if (nextLocked1 && (_targetPairs.length <= 1 || nextLocked2)) {
        activeSentenceIndex.value = 2;
        isBoardLocked.value = true;
        if (!_hadMismatchInQuest) {
          for (final p in _targetPairs) {
            unawaited(_mistakeVault.recordCleanRecall(p.fullPair));
          }
        }
        onAllLocked();
      } else {
        activeSentenceIndex.value = nextLocked1 ? 1 : 0;
      }
    } else {
      _hadMismatchInQuest = true;
      selectedFirstTile.value = null;
      comboStreak.value = 0;
      shakeCount.value = shakeCount.value + 1;
      isBoardLocked.value = true;
      statusBanner.value =
          quest.nuanceDifference ??
          quest.hint ??
          'Those two words don\'t go together here.';
      _triggerFlash(false);
      final attempt = '$first + $tile';
      unawaited(
        _mistakeVault.recordDetailedMistake(
          pair: target.fullPair,
          wrongAttempt: '$first $tile',
        ),
      );
      _mismatchTimer?.cancel();
      if (_mismatchDelay <= Duration.zero) {
        onMismatch(attempt);
      } else {
        _mismatchTimer = Timer(_mismatchDelay, () {
          if (!_disposed) {
            onMismatch(attempt);
          }
        });
      }
    }
  }

  void activateHint(VocabularyQuest? quest) {
    if (_disposed || isBoardLocked.value || quest == null) return;
    final validTokens = <String>{
      for (final p in _targetPairs) ...[
        p.anchor.toLowerCase(),
        p.partner.toLowerCase(),
      ],
    };

    for (final tile in poolTiles.value) {
      final lower = tile.toLowerCase();
      if (!validTokens.contains(lower) &&
          !eliminatedHintTiles.value.contains(lower) &&
          !usedTiles.value.contains(lower)) {
        eliminatedHintTiles.value = {...eliminatedHintTiles.value, lower};
        if (selectedFirstTile.value?.toLowerCase() == lower) {
          selectedFirstTile.value = null;
        }
        break;
      }
    }

    statusBanner.value = quest.nuanceDifference ?? quest.hint;
  }

  void lockOnTimeout() {
    if (_disposed) return;
    _mismatchTimer?.cancel();
    selectedFirstTile.value = null;
    comboStreak.value = 0;
    isBoardLocked.value = true;
    _triggerFlash(false);
    unawaited(
      _mistakeVault.recordMistakes(_targetPairs.map((p) => p.fullPair)),
    );
  }

  void _triggerFlash(bool isSuccess) {
    _flashTimer?.cancel();
    flashStatus.value = isSuccess;
    _flashTimer = Timer(const Duration(milliseconds: 220), () {
      if (!_disposed) flashStatus.value = null;
    });
  }

  void _speak(String text) {
    if (text.trim().isEmpty) return;
    if (di.sl.isRegistered<TtsService>()) {
      try {
        di.sl<TtsService>().speak(text);
      } catch (_) {}
    }
  }

  void dispose() {
    _disposed = true;
    _flashTimer?.cancel();
    _mismatchTimer?.cancel();
    poolTiles.dispose();
    usedTiles.dispose();
    eliminatedHintTiles.dispose();
    activeSentenceIndex.dispose();
    selectedFirstTile.dispose();
    sentence1Locked.dispose();
    sentence2Locked.dispose();
    comboStreak.dispose();
    bestStreak.dispose();
    sessionXpBonus.dispose();
    flashStatus.dispose();
    shakeCount.dispose();
    statusBanner.dispose();
    isBoardLocked.dispose();
  }
}
