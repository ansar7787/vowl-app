import 'dart:math';
import 'dart:typed_data';

/// Abstract contract defining the Text similarity and speech comparison helper.
///
/// Decouples scoring algorithms from calling evaluation systems, satisfying SOLID principles.
abstract class TextSimilarityHelper {
  /// Factory mapping constructor supporting seamless backwards compatibility for callers.
  factory TextSimilarityHelper() = TextSimilarityHelperImpl;

  /// Backward-compatible static delegation method to normalize text strings.
  static String normalize(String text) =>
      TextSimilarityHelperImpl().normalizeText(text);

  /// Backward-compatible static delegation method to calculate Levenshtein distances.
  static int levenshteinDistance(String s, String t) =>
      TextSimilarityHelperImpl().calculateLevenshteinDistance(s, t);

  /// Backward-compatible static delegation method to calculate Levenshtein similarities.
  static double levenshteinSimilarity(String s1, String s2) =>
      TextSimilarityHelperImpl().calculateLevenshteinSimilarity(s1, s2);

  /// Backward-compatible static delegation method to calculate word match scores.
  static double wordMatchScore(String spoken, String target) =>
      TextSimilarityHelperImpl().calculateWordMatchScore(spoken, target);

  /// Backward-compatible static delegation method to retrieve matched index arrays.
  static Set<int> getMatchedIndices(String spoken, String target) =>
      TextSimilarityHelperImpl().findMatchedIndices(spoken, target);

  /// Backward-compatible static delegation method to evaluate sufficiency thresholds.
  static bool isMatch(
    String spoken,
    String target, {
    double threshold = 0.80,
  }) => TextSimilarityHelperImpl().checkIsMatch(
    spoken,
    target,
    threshold: threshold,
  );

  /// Evaluates whether [spoken] matches a spoken vocabulary word/phrase [target]
  /// using token, split-syllable, inflection, fuzzy, and English phonetic checks.
  static bool isSpokenWordMatch(String spoken, String target) =>
      TextSimilarityHelperImpl().checkSpokenWordMatch(spoken, target);

  /// Normalizes text for comparison by lowercasing and removing punctuation.
  String normalizeText(String text);

  /// Calculates the Levenshtein distance between two strings using typed Int32List memory arrays.
  int calculateLevenshteinDistance(String s, String t);

  /// Calculates similarity score between 0.0 and 1.0 based on Levenshtein distance.
  double calculateLevenshteinSimilarity(String s1, String s2);

  /// Calculates word-based match score.
  double calculateWordMatchScore(String spoken, String target);

  /// Returns the indices of target words that are present in the spoken text.
  Set<int> findMatchedIndices(String spoken, String target);

  /// Determines if the spoken text matches the target text sufficiently.
  bool checkIsMatch(String spoken, String target, {double threshold = 0.80});

  /// Determines if a spoken STT candidate matches a target vocabulary word/phrase,
  /// accounting for split syllables, inflections, near-homophones, and phonetic variants.
  bool checkSpokenWordMatch(String spoken, String target);
}

/// Concrete implementation of [TextSimilarityHelper] utilizing highly optimized typing layouts.
class TextSimilarityHelperImpl implements TextSimilarityHelper {
  const TextSimilarityHelperImpl();

  static const List<List<String>> _homophoneGroups = [
    ['accept', 'except'],
    ['affect', 'effect'],
    ['adapt', 'adopt'],
    ['advice', 'advise'],
    ['aloud', 'allowed'],
    ['altar', 'alter'],
    ['bare', 'bear'],
    ['bored', 'board'],
    ['break', 'brake'],
    ['breath', 'breathe'],
    ['buy', 'by', 'bye'],
    ['cite', 'site', 'sight'],
    ['coarse', 'course'],
    ['complement', 'compliment'],
    ['council', 'counsel'],
    ['desert', 'dessert'],
    ['eight', 'ate', '8'],
    ['elicit', 'illicit'],
    ['emigrate', 'immigrate'],
    ['ensure', 'insure'],
    ['fair', 'fare'],
    ['feat', 'feet'],
    ['flee', 'flea'],
    ['flour', 'flower'],
    ['forth', 'fourth'],
    ['four', 'for', '4'],
    ['grate', 'great'],
    ['heal', 'heel'],
    ['hear', 'here'],
    ['herd', 'heard'],
    ['hole', 'whole'],
    ['idle', 'idol'],
    ['knight', 'night'],
    ['know', 'no'],
    ['lesson', 'lessen'],
    ['loose', 'lose'],
    ['made', 'maid'],
    ['mail', 'male'],
    ['meat', 'meet'],
    ['miner', 'minor'],
    ['morning', 'mourning'],
    ['new', 'knew'],
    ['one', 'won', '1'],
    ['pair', 'pear'],
    ['patience', 'patients'],
    ['pause', 'paws'],
    ['peace', 'piece'],
    ['peak', 'peek'],
    ['plain', 'plane'],
    ['pray', 'prey'],
    ['principal', 'principle'],
    ['profit', 'prophet'],
    ['raise', 'rays'],
    ['real', 'reel'],
    ['right', 'write'],
    ['role', 'roll'],
    ['sale', 'sail'],
    ['scene', 'seen'],
    ['sea', 'see'],
    ['seam', 'seem'],
    ['sell', 'cell'],
    ['sent', 'scent', 'cent'],
    ['sole', 'soul'],
    ['some', 'sum'],
    ['stair', 'stare'],
    ['stationary', 'stationery'],
    ['steal', 'steel'],
    ['suite', 'sweet'],
    ['tail', 'tale'],
    ['there', 'their', 'theyre'],
    ['threw', 'through'],
    ['two', 'to', 'too', '2'],
    ['vain', 'vein'],
    ['vary', 'very'],
    ['waist', 'waste'],
    ['wait', 'weight'],
    ['warn', 'worn'],
    ['way', 'weigh'],
    ['weak', 'week'],
    ['wear', 'where'],
    ['weather', 'whether'],
    ['wood', 'would'],
  ];

  static final Map<String, Set<String>> _homophoneLookup = _buildHomophoneMap();

  static Map<String, Set<String>> _buildHomophoneMap() {
    final map = <String, Set<String>>{};
    for (final group in _homophoneGroups) {
      final set = group.toSet();
      for (final word in group) {
        map[word] = set;
      }
    }
    return map;
  }

  @override
  String normalizeText(String text) {
    return text.toLowerCase().replaceAll(RegExp(r"[^\w\s]"), "").trim();
  }

  @override
  int calculateLevenshteinDistance(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    // Use zero-GC Int32List typing layout rather than dynamic heap lists
    final Int32List v0 = Int32List(t.length + 1);
    for (int i = 0; i <= t.length; i++) {
      v0[i] = i;
    }
    final Int32List v1 = Int32List(t.length + 1);

    for (int i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < t.length; j++) {
        final int cost = (s[i] == t[j]) ? 0 : 1;
        v1[j + 1] = [
          v1[j] + 1,
          v0[j + 1] + 1,
          v0[j] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
      for (int j = 0; j <= t.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v0[t.length];
  }

  @override
  double calculateLevenshteinSimilarity(String s1, String s2) {
    if (s1.isEmpty && s2.isEmpty) return 1.0;
    final int distance = calculateLevenshteinDistance(s1, s2);
    return 1.0 - (distance / max(s1.length, s2.length));
  }

  @override
  double calculateWordMatchScore(String spoken, String target) {
    final String s = normalizeText(spoken);
    final String t = normalizeText(target);

    final spokenWords = s
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    final targetWords = t
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    if (targetWords.isEmpty) return spokenWords.isEmpty ? 1.0 : 0.0;

    int matches = 0;
    for (final String word in targetWords) {
      if (spokenWords.contains(word)) {
        matches++;
      }
    }

    return matches / targetWords.length;
  }

  @override
  Set<int> findMatchedIndices(String spoken, String target) {
    final String s = normalizeText(spoken);
    final String t = normalizeText(target);

    final spokenWords = s
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    final targetWords = t
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final Set<int> matchedIndices = {};
    for (int i = 0; i < targetWords.length; i++) {
      if (spokenWords.contains(targetWords[i])) {
        matchedIndices.add(i);
      }
    }
    return matchedIndices;
  }

  @override
  bool checkIsMatch(String spoken, String target, {double threshold = 0.80}) {
    final String s = normalizeText(spoken);
    final String t = normalizeText(target);

    if (s == t) return true;
    if (s.isEmpty || t.isEmpty) return false;

    // Word boundary containment check.
    // This allows "big" to match "very big", but prevents "he" from matching "hello".
    final RegExp wordBoundaryRegExp = RegExp(r'\b' + RegExp.escape(t) + r'\b');
    if (wordBoundaryRegExp.hasMatch(s)) {
      return true;
    }

    // Direct containment fallback for very short or non-standard characters
    if (s.contains(t) || t.contains(s)) {
      final double lengthRatio =
          min(s.length, t.length) / max(s.length, t.length);
      if (lengthRatio > 0.6) return true;
    }

    final double levScore = calculateLevenshteinSimilarity(s, t);
    final double wordScore = calculateWordMatchScore(s, t);

    // Guard: If spoken text is significantly shorter than target, reject
    final double lengthRatio =
        min(s.length, t.length) / max(s.length, t.length);
    if (lengthRatio < 0.3) return false;

    // Weighted score bias: Word match is more critical for speech comprehension
    final double combinedScore = (levScore * 0.3) + (wordScore * 0.7);

    return combinedScore >= threshold;
  }

  @override
  bool checkSpokenWordMatch(String spoken, String target) {
    final cleanSpoken = _normalizeForSpeech(spoken);
    final cleanTarget = _normalizeForSpeech(target);
    if (cleanSpoken.isEmpty || cleanTarget.isEmpty) return false;

    final joinedSpoken = cleanSpoken.replaceAll(' ', '');
    final joinedTarget = cleanTarget.replaceAll(' ', '');
    if (cleanSpoken == cleanTarget || joinedSpoken == joinedTarget) return true;

    final spokenTokens = cleanSpoken.split(' ').where((w) => w.isNotEmpty).toList();
    final targetTokens = cleanTarget.split(' ').where((w) => w.isNotEmpty).toList();
    if (spokenTokens.isEmpty || targetTokens.isEmpty) return false;

    if (targetTokens.length == 1) {
      final targetWord = targetTokens.first;
      // Check individual spoken tokens
      for (final token in spokenTokens) {
        if (_matchesSingleWord(token, targetWord)) return true;
      }
      // Check joined 2-token, 3-token, and 4-token sliding windows (handles STT
      // splitting slow/syllable-spaced words such as "a void" -> "avoid",
      // "pro tect" -> "protect", "re vo lu tion" -> "revolution")
      for (int i = 0; i < spokenTokens.length - 1; i++) {
        final pair = '${spokenTokens[i]}${spokenTokens[i + 1]}';
        if (_matchesSingleWord(pair, targetWord)) return true;
        if (i + 2 < spokenTokens.length) {
          final triple = '$pair${spokenTokens[i + 2]}';
          if (_matchesSingleWord(triple, targetWord)) return true;
          if (i + 3 < spokenTokens.length) {
            final quad = '$triple${spokenTokens[i + 3]}';
            if (_matchesSingleWord(quad, targetWord)) return true;
          }
        }
      }
      return false;
    }

    // Multi-word target phrase fallback
    if (checkIsMatch(cleanSpoken, cleanTarget, threshold: 0.65)) return true;
    int matchedCount = 0;
    for (final tw in targetTokens) {
      if (spokenTokens.any((sw) => _matchesSingleWord(sw, tw))) {
        matchedCount++;
      }
    }
    return matchedCount >= (targetTokens.length * 0.7).ceil();
  }

  String _normalizeForSpeech(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r"['’]"), '')
        .replaceAll(RegExp(r"[^\w\s]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _matchesSingleWord(String candidate, String target) {
    if (candidate == target) return true;
    if (candidate.isEmpty || target.isEmpty) return false;

    // 1. Curated English homophones & near-homophones (isolated-word STT ambiguities)
    final homophones = _homophoneLookup[target];
    if (homophones != null && homophones.contains(candidate)) {
      return true;
    }

    // 2. Common inflectional suffix tolerance (e.g. "accept" <-> "accepts"/"accepted")
    if (target.length >= 4 && candidate.startsWith(target)) {
      final suffix = candidate.substring(target.length);
      if (const {'s', 'es', 'd', 'ed', 'ing', 'ly', 'er', 'ers'}.contains(suffix)) {
        return true;
      }
    }
    if (candidate.length >= 4 && target.startsWith(candidate)) {
      final suffix = target.substring(candidate.length);
      if (const {'s', 'es', 'd', 'ed'}.contains(suffix)) {
        return true;
      }
    }

    // 3. Guard against matching very short unrelated words
    if (target.length <= 2) return false;

    // 4. English phonetic key comparison (handles site/sight/cite, phase/faze, etc.)
    final candPhonetic = _phoneticKey(candidate);
    final targetPhonetic = _phoneticKey(target);
    if (candPhonetic.isNotEmpty && candPhonetic == targetPhonetic) {
      return true;
    }

    if (target.length == 3) {
      return false;
    }

    // 5. Direct Levenshtein similarity for single-word STT typos/mishearings
    final lev = calculateLevenshteinSimilarity(candidate, target);
    final requiredLev = target.length <= 5 ? 0.75 : 0.72;
    if (lev >= requiredLev) {
      return true;
    }

    // 6. Phonetic Levenshtein similarity for longer words (e.g. "othentic" vs "authentic")
    if (target.length >= 6 && candPhonetic.isNotEmpty && targetPhonetic.isNotEmpty) {
      final phoneticLev = calculateLevenshteinSimilarity(candPhonetic, targetPhonetic);
      if (phoneticLev >= 0.78) {
        return true;
      }
    }

    return false;
  }

  String _phoneticKey(String raw) {
    var s = raw.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (s.length <= 1) return s;

    // Silent initial consonant clusters
    if (s.startsWith('kn') || s.startsWith('gn') || s.startsWith('pn')) {
      s = s.substring(1);
    } else if (s.startsWith('wr') || s.startsWith('ps')) {
      s = s.substring(1);
    } else if (s.startsWith('wh')) {
      s = 'w${s.substring(2)}';
    } else if (s.startsWith('x')) {
      s = 'z${s.substring(1)}';
    }

    // Multi-letter patterns -> uppercase phonetic markers where needed
    s = s.replaceAll(RegExp(r'(tion|sion|cion|tian)'), 'Xn');
    s = s.replaceAll('ture', 'Cr');
    s = s.replaceAll('eigh', 'a');
    s = s.replaceAll('aigh', 'a');
    s = s.replaceAll('igh', 'ai');
    s = s.replaceAll('ough', 'o');
    s = s.replaceAll('augh', 'a');
    if (s.length > 2) {
      s = s.replaceAll('gh', '');
    }
    s = s.replaceAll('dge', 'j');
    s = s.replaceAll('tch', 'C');
    s = s.replaceAll('ch', 'C');
    s = s.replaceAll('sh', 'X');
    s = s.replaceAll('th', 'T');
    s = s.replaceAll('ph', 'f');
    s = s.replaceAll('ck', 'k');
    s = s.replaceAll('qu', 'kw');
    s = s.replaceAllMapped(RegExp(r'sc([eiy])'), (m) => 's${m[1]}');
    s = s.replaceAllMapped(RegExp(r'c([eiy])'), (m) => 's${m[1]}');
    s = s.replaceAll('c', 'k');
    s = s.replaceAll('q', 'k');
    s = s.replaceAll('x', 'ks');
    s = s.replaceAll('z', 's');
    s = s.replaceAllMapped(RegExp(r'g([eiy])'), (m) => 'j${m[1]}');

    // Long-i magic-e (cite/site -> sait, matching sight -> sait)
    s = s.replaceAllMapped(
      RegExp(r'i([bcdfghjklmnpqrstvwxyz])e$'),
      (m) => 'ai${m[1]}',
    );
    // Drop silent trailing 'e' on words > 2 chars (unless ee/ie/ye)
    if (s.length > 2 &&
        s.endsWith('e') &&
        !s.endsWith('ee') &&
        !s.endsWith('ie') &&
        !s.endsWith('ye')) {
      s = s.substring(0, s.length - 1);
    }

    // Vowel digraph normalization
    s = s.replaceAll(RegExp(r'(ea|ee|ie|ei)'), 'i');
    s = s.replaceAll(RegExp(r'(ai|ay|ey)'), 'a');
    s = s.replaceAll(RegExp(r'(oa|ow|oe)'), 'o');
    s = s.replaceAll(RegExp(r'(ew|oo|ue|ui)'), 'u');
    s = s.replaceAll(RegExp(r'(ou|au|aw)'), 'o');

    // Collapse consecutive duplicate characters
    s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
    return s;
  }
}
