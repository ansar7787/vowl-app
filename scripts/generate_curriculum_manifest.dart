// ignore_for_file: avoid_print
/// Build-time script: Scans `assets/curriculum/` and generates a const Dart
/// map of level counts per game type.
///
/// Usage:
///   dart run scripts/generate_curriculum_manifest.dart
///
/// Run this after adding/removing curriculum JSON files.
///
/// Supports naming convention:
/// `gameType_startLevel_endLevel.json` (e.g., `repeatSentence_1_10.json`).
import 'dart:io';

void main() {
  final curriculumDir = Directory('assets/curriculum');
  if (!curriculumDir.existsSync()) {
    print('ERROR: assets/curriculum/ directory not found.');
    print('Run this script from the project root.');
    exit(1);
  }

  // Pattern (main games): gameType_startLevel_endLevel.json
  final mainPattern = RegExp(r'^(.+?)_(\d+)_(\d+)\.json$');

  // Map<gameType, maxLevel>
  final Map<String, int> levelCounts = {};

  for (final dir in curriculumDir.listSync(recursive: true)) {
    if (dir is! File) continue;
    final name = dir.uri.pathSegments.last;

    // --- Main game pattern ---
    final mainMatch = mainPattern.firstMatch(name);
    if (mainMatch != null) {
      final gameType = mainMatch.group(1)!;

      // Skip daily_words, as it's a special feature not a standard game
      if (gameType == 'daily_words') continue;

      final endLevel = int.parse(mainMatch.group(3)!);

      final current = levelCounts[gameType] ?? 0;
      if (endLevel > current) {
        levelCounts[gameType] = endLevel;
      }
      continue;
    }
  }

  // Sort alphabetically for stable diffs
  final sortedEntries = levelCounts.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));

  // Generate the Dart file
  final buffer = StringBuffer();
  buffer.writeln('// GENERATED FILE — DO NOT EDIT');
  buffer.writeln('// Run: dart run scripts/generate_curriculum_manifest.dart');
  buffer.writeln('//');
  buffer.writeln('// Generated: ${DateTime.now().toIso8601String()}');
  buffer.writeln('// Total game types: ${sortedEntries.length}');
  buffer.writeln();
  buffer.writeln("import 'package:flutter/foundation.dart';");
  buffer.writeln();
  buffer.writeln(
    '/// Build-time generated manifest of curriculum level counts.',
  );
  buffer.writeln('///');
  buffer.writeln(
    '/// Each entry maps a game type to its total number of available levels,',
  );
  buffer.writeln(
    '/// derived from the highest batch file found in `assets/curriculum/`.',
  );
  buffer.writeln('///');
  buffer.writeln(
    '/// This eliminates runtime asset manifest scanning entirely.',
  );
  buffer.writeln('@immutable');
  buffer.writeln('abstract class CurriculumManifest {');
  buffer.writeln('  const CurriculumManifest._();');
  buffer.writeln();
  buffer.writeln(
    '  /// Default level count when a game type is not in the manifest.',
  );
  buffer.writeln(
    '  /// New games added after the last code-gen run will fall back to this.',
  );
  buffer.writeln('  static const int defaultLevelCount = 10;');
  buffer.writeln();

  // --- Main games map ---
  buffer.writeln('  /// Total number of levels for each registered game type.');
  buffer.writeln('  static const Map<String, int> levelCounts = {');
  for (final entry in sortedEntries) {
    buffer.writeln("    '${entry.key}': ${entry.value},");
  }
  buffer.writeln('  };');
  buffer.writeln();

  buffer.writeln(
    '  /// Returns the level count for [gameType], or [defaultLevelCount]',
  );
  buffer.writeln('  /// if the game type was not present at build time.');
  buffer.writeln('  static int getLevels(String gameType) =>');
  buffer.writeln('      levelCounts[gameType] ?? defaultLevelCount;');
  buffer.writeln('}');

  // Write the output
  final outputPath = 'lib/core/data/constants/curriculum_manifest.dart';
  File(outputPath).writeAsStringSync(buffer.toString());
  print('✅ Generated $outputPath');
  print('   ${sortedEntries.length} total entries');
}
