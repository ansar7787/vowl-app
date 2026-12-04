import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/utils/text_similarity_helper.dart';

void main() {
  group('TextSimilarityHelper.isSpokenWordMatch', () {
    test('matches exact, case-insensitive, punctuated, and filler utterances', () {
      expect(TextSimilarityHelper.isSpokenWordMatch('authentic', 'AUTHENTIC'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('Authentic!', 'AUTHENTIC'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('um authentic please', 'AUTHENTIC'), isTrue);
    });

    test('matches split-syllable and spaced STT outputs', () {
      expect(TextSimilarityHelper.isSpokenWordMatch('a void', 'AVOID'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('pro tect', 'PROTECT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('au then tic', 'AUTHENTIC'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('say a void', 'AVOID'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('say re vo lu tion now', 'REVOLUTION'), isTrue);
    });

    test('matches common inflections and single-word fuzzy STT variants', () {
      expect(TextSimilarityHelper.isSpokenWordMatch('accepts', 'ACCEPT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('accepted', 'ACCEPT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('protech', 'PROTECT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('persistant', 'PERSISTENT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('rezilient', 'RESILIENT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('othentic', 'AUTHENTIC'), isTrue);
    });

    test('matches English homophones, British variants, and phonetic equivalents', () {
      expect(TextSimilarityHelper.isSpokenWordMatch('except', 'ACCEPT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('compliment', 'COMPLEMENT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('sight', 'CITE'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('site', 'CITE'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('course', 'COARSE'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('piece', 'PEACE'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('brake', 'BREAK'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('night', 'KNIGHT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('strait', 'STRAIGHT'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('analyse', 'ANALYZE'), isTrue);
      expect(TextSimilarityHelper.isSpokenWordMatch('colour', 'COLOR'), isTrue);
    });

    test('rejects genuinely wrong or unrelated words without false positives', () {
      expect(TextSimilarityHelper.isSpokenWordMatch('', 'AUTHENTIC'), isFalse);
      expect(TextSimilarityHelper.isSpokenWordMatch('banana', 'AUTHENTIC'), isFalse);
      expect(TextSimilarityHelper.isSpokenWordMatch('bad', 'BED'), isFalse);
      expect(TextSimilarityHelper.isSpokenWordMatch('cat', 'CUT'), isFalse);
      expect(TextSimilarityHelper.isSpokenWordMatch('cat', 'DOG'), isFalse);
      expect(TextSimilarityHelper.isSpokenWordMatch('he', 'HELLO'), isFalse);
    });
  });
}
