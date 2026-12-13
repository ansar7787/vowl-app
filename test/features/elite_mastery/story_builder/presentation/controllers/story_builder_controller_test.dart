import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/story_builder/presentation/controllers/story_builder_controller.dart';

void main() {
  group('StoryBuilderController — Learn helpers', () {
    final item = LearnStoryItem.fromJson({
      'id': 'L1_Q1',
      'level': 1,
      'cefr': 'A2',
      'storyTitle': 'Making Tea',
      'realWorldUse': 'Explaining a routine',
      'lines': [
        'Priya filled the kettle.',
        'The water began to boil.',
        'She poured it into a mug.',
        'The tea was warm to sip.',
      ],
      'links': [
        {
          'fromPhrase': 'the kettle',
          'toPhrase': 'The water',
          'ruleTag': 'Setup',
          'whyItWorks': 'Water fills the kettle first.',
          'ifSwappedWarning': 'Kettle cannot boil empty!',
        },
        {
          'fromPhrase': 'to boil',
          'toPhrase': 'poured it',
          'ruleTag': 'Pronoun',
          'whyItWorks': 'It refers to boiling water.',
          'ifSwappedWarning': 'Cannot pour cold water.',
        },
        {
          'fromPhrase': 'a mug',
          'toPhrase': 'The tea',
          'ruleTag': 'Result',
          'whyItWorks': 'Tea steeps in the mug.',
          'ifSwappedWarning': 'Cannot sip before pouring.',
        },
      ],
      'takeaway': 'Follow nouns and pronouns.',
    }, 1);

    test('swapAdjacent swaps valid pairs and ignores out-of-range', () {
      expect(StoryBuilderController.swapAdjacent([0, 1, 2, 3], 0), [
        1,
        0,
        2,
        3,
      ]);
      expect(StoryBuilderController.swapAdjacent([0, 1, 2, 3], 3), [
        0,
        1,
        2,
        3,
      ]);
      expect(StoryBuilderController.swapAdjacent([0, 1, 2, 3], -1), [
        0,
        1,
        2,
        3,
      ]);
    });

    test(
      'swapWarningFor returns null for natural order and warning when swapped',
      () {
        expect(
          StoryBuilderController.swapWarningFor(item, [0, 1, 2, 3]),
          isNull,
        );
        expect(
          StoryBuilderController.swapWarningFor(item, [1, 0, 2, 3]),
          'Kettle cannot boil empty!',
        );
        expect(
          StoryBuilderController.swapWarningFor(item, [0, 2, 1, 3]),
          'Cannot pour cold water.',
        );
      },
    );

    test('splitHighlightSpan splits case-insensitively', () {
      final span = StoryBuilderController.splitHighlightSpan(
        'Minutes later, the water inside boiled.',
        'THE WATER',
      );
      expect(span.before, 'Minutes later, ');
      expect(span.match, 'the water');
      expect(span.after, ' inside boiled.');
    });
  });

  group('StoryBuilderController — Practice Story Doctor', () {
    final practice = PracticeStoryItem.fromJson({
      'id': 'P1',
      'storyTitle': 'Catching the Bus',
      'brokenStory': ['Line 1', 'Line 3', 'Line 2', 'Line 4'],
      'glitchedIndex': 1,
      'targetGapIndex': 2,
      'lineFeedback': ['fb0', 'fb1', 'fb2', 'fb3'],
      'healExplanation': 'Line 3 belongs after Line 2.',
      'hint': 'Check timing.',
    }, 5);

    test('falls back to level CEFR when omitted and clamps safely', () {
      expect(practice.cefr, 'A2');
      expect(StoryBuilderController.remainingLinesForDoctor(practice), [
        'Line 1',
        'Line 2',
        'Line 4',
      ]);
    });

    test('applyDoctorGap heals only on targetGapIndex', () {
      final wrong = StoryBuilderController.applyDoctorGap(practice, 0);
      expect(wrong.isHealed, isFalse);

      final right = StoryBuilderController.applyDoctorGap(practice, 2);
      expect(right.isHealed, isTrue);
      expect(right.resultLines, ['Line 1', 'Line 2', 'Line 3', 'Line 4']);
    });
  });

  group('StoryBuilderController — Mastery helpers', () {
    const quest = EliteMasteryQuest(
      id: 'M1',
      instruction: 'Stitch the story.',
      difficulty: 1,
      subtype: GameSubtype.storyBuilder,
      sentences: ['D', 'B', 'A', 'C'],
      correctOrder: [2, 1, 3, 0],
      plotStructure: 'Start, Middle, Turn, End',
      shadowingFocus: 'A • B • C • D',
      speedMultiplier: 1.25,
    );

    test('timerDurationSeconds clamps and scales', () {
      expect(StoryBuilderController.timerDurationSeconds(1.0), 40);
      expect(StoryBuilderController.timerDurationSeconds(1.25), 32);
      expect(StoryBuilderController.timerDurationSeconds(5.0), 22);
      expect(StoryBuilderController.timerDurationSeconds(0.1), 45);
    });

    test('parsePlotRoles and parseLinkCues parse cleanly', () {
      expect(StoryBuilderController.parsePlotRoles(quest.plotStructure, 4), [
        'Start',
        'Middle',
        'Turn',
        'End',
      ]);
      expect(StoryBuilderController.parseLinkCues(quest.shadowingFocus), [
        'A',
        'B',
        'C',
        'D',
      ]);
    });

    test('isValidMasteryQuest, isStitchCorrect, findFirstBrokenSeam', () {
      expect(StoryBuilderController.isValidMasteryQuest(quest), isTrue);
      expect(
        StoryBuilderController.isStitchCorrect([
          2,
          1,
          3,
          0,
        ], quest.correctOrder),
        isTrue,
      );
      expect(
        StoryBuilderController.findFirstBrokenSeam([
          2,
          1,
          3,
          0,
        ], quest.correctOrder),
        -1,
      );
      expect(
        StoryBuilderController.findFirstBrokenSeam([
          2,
          3,
          1,
          0,
        ], quest.correctOrder),
        1,
      );
      expect(
        StoryBuilderController.buildStitchedParagraph([
          2,
          1,
          3,
          0,
        ], quest.sentences!),
        'A B C D',
      );
      expect(StoryBuilderController.removeAtPosition([2, 1, 3, 0], 1), [
        2,
        3,
        0,
      ]);
      expect(StoryBuilderController.shouldShowRoleHints(40, false), isTrue);
      expect(StoryBuilderController.shouldShowRoleHints(41, false), isFalse);
      expect(StoryBuilderController.shouldShowRoleHints(41, true), isTrue);

      final spans = StoryBuilderController.splitMultiHighlightSpans(
        'Priya filled the cold kettle and poured it cleanly.',
        ['cold kettle', 'poured it'],
      );
      expect(spans.where((s) => s.isHighlight).map((s) => s.text).toList(), [
        'cold kettle',
        'poured it',
      ]);
    });
  });

  group('Curriculum _1_10.json integrity', () {
    test('all 3 real _1_10 JSON files have 30 valid CEFR-tagged quests', () {
      for (final phase in ['learn', 'practice', 'mastery']) {
        final file = File(
          'assets/curriculum/elite_mastery/storyBuilder_${phase}_1_10.json',
        );
        expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
        final decoded =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        expect(decoded['cefr'], 'A2');
        final quests = decoded['quests'] as List<dynamic>;
        expect(quests.length, 30);
        for (final q in quests.cast<Map<String, dynamic>>()) {
          expect(q['cefr'], 'A2');
        }
      }
    });
  });
}
