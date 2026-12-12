/// Deterministic O(k) keypad consonant generator for Mastery Speed Spelling.
///
/// Includes all distinct consonants required by [word], merges curated phonetic
/// decoys from [options], falls back to phonetic neighbors, and pads cleanly up
/// to at least 10 keys without giving away doubled letters.
List<String> buildSpeedSpellingConsonantKeys(
  String word,
  List<String>? options,
) {
  const vowelSet = {'a', 'e', 'i', 'o', 'u'};
  const phoneticNeighbors = <String, List<String>>{
    'b': ['p', 'd'],
    'c': ['k', 's'],
    'd': ['t', 'b'],
    'f': ['v', 'p'],
    'g': ['j', 'k'],
    'h': ['w', 'y'],
    'j': ['g', 'y'],
    'k': ['c', 'q'],
    'l': ['r', 'n'],
    'm': ['n', 'b'],
    'n': ['m', 'l'],
    'p': ['b', 'f'],
    'q': ['k', 'w'],
    'r': ['l', 'w'],
    's': ['z', 'c'],
    't': ['d', 'k'],
    'v': ['f', 'w'],
    'w': ['v', 'h'],
    'x': ['z', 's'],
    'y': ['j', 'h'],
    'z': ['s', 'x'],
  };
  const fallbackConsonants = ['s', 't', 'n', 'r', 'l', 'c', 'd', 'm', 'p', 'k'];

  bool isAsciiLetter(String ch) {
    if (ch.length != 1) return false;
    final code = ch.codeUnitAt(0);
    return code >= 97 && code <= 122;
  }

  final chosen = <String>{};
  for (var i = 0; i < word.length; i++) {
    final ch = word[i];
    if (isAsciiLetter(ch) && !vowelSet.contains(ch)) {
      chosen.add(ch);
    }
  }

  if (options != null) {
    for (final raw in options) {
      final clean = raw.trim().toLowerCase();
      if (clean.length == 1 &&
          isAsciiLetter(clean) &&
          !vowelSet.contains(clean)) {
        chosen.add(clean);
      }
      if (chosen.length >= 10) break;
    }
  }

  if (chosen.length < 10) {
    for (var i = 0; i < word.length && chosen.length < 10; i++) {
      final neighbors = phoneticNeighbors[word[i]];
      if (neighbors == null) continue;
      for (final n in neighbors) {
        if (!vowelSet.contains(n)) {
          chosen.add(n);
          if (chosen.length >= 10) break;
        }
      }
    }
  }

  for (final fb in fallbackConsonants) {
    if (chosen.length >= 10) break;
    chosen.add(fb);
  }

  return chosen.toList()..sort();
}
