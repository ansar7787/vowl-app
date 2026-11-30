import 'package:flutter/foundation.dart';

/// Immutable representation of a matched opposite word pair with optional sense cue.
@immutable
class OppositePair {
  final String left;
  final String right;
  final String leftCue;
  final String rightCue;

  const OppositePair({
    required this.left,
    required this.right,
    this.leftCue = '',
    this.rightCue = '',
  });
}

/// Provides disambiguation sense tags for polysemous opposite pairs.
class AntonymContextCueHelper {
  static const Map<String, (String, String)> _pairCues = {
    'HEAVY|LIGHT': ('weight', 'weight'),
    'DARK|LIGHT': ('brightness', 'brightness'),
    'EASY|HARD': ('task', 'task'),
    'HARD|SOFT': ('texture', 'texture'),
    'FAIR|STORMY': ('weather', 'weather'),
    'FAIR|UNFAIR': ('rules', 'rules'),
    'DULL|SHARP': ('edge', 'edge'),
    'CLEAR|CONFUSING': ('meaning', 'meaning'),
    'COOL|WARM': ('temp', 'temp'),
    'COLD|HOT': ('temp', 'temp'),
  };

  /// Returns `(leftCue, rightCue)` when [left] / [right] is polysemous.
  static (String, String) cuesFor(String left, String right) {
    final l = left.trim().toUpperCase();
    final r = right.trim().toUpperCase();
    final sorted = [l, r]..sort();
    final key = '${sorted[0]}|${sorted[1]}';
    final entry = _pairCues[key];
    if (entry == null) return ('', '');
    return l == sorted[0] ? entry : (entry.$2, entry.$1);
  }
}
