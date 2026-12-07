import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';

/// Cached thematic category glyphs and sparkles rendered over a clean neutral
/// canvas (`MeshGradientBackground`) without any tinted background smudge.
class CategoryBackgroundPieces extends StatefulWidget {
  final GameCategory category;
  final Color accentColor;
  final bool isDark;
  final bool includeSparkles;

  const CategoryBackgroundPieces({
    super.key,
    required this.category,
    required this.accentColor,
    required this.isDark,
    this.includeSparkles = true,
  });

  @override
  State<CategoryBackgroundPieces> createState() =>
      _CategoryBackgroundPiecesState();
}

class _CategoryBackgroundPiecesState extends State<CategoryBackgroundPieces> {
  List<Widget>? _cachedPieces;
  GameCategory? _cachedCategory;
  Color? _cachedAccent;
  bool? _cachedDark;
  bool? _cachedSparkles;
  Size? _cachedSize;

  static List<IconData> _iconsForCategory(GameCategory category) {
    switch (category) {
      case GameCategory.reading:
        return const [
          Icons.menu_book_rounded,
          Icons.auto_stories_rounded,
          Icons.chrome_reader_mode_rounded,
          Icons.library_books_rounded,
          Icons.book_rounded,
        ];
      case GameCategory.writing:
        return const [
          Icons.edit_note_rounded,
          Icons.history_edu_rounded,
          Icons.draw_rounded,
          Icons.create_rounded,
          Icons.article_rounded,
        ];
      case GameCategory.speaking:
        return const [
          Icons.mic_external_on_rounded,
          Icons.record_voice_over_rounded,
          Icons.mic_rounded,
          Icons.campaign_rounded,
          Icons.interpreter_mode_rounded,
        ];
      case GameCategory.listening:
        return const [
          Icons.headset_rounded,
          Icons.graphic_eq_rounded,
          Icons.hearing_rounded,
          Icons.music_note_rounded,
          Icons.volume_up_rounded,
        ];
      case GameCategory.grammar:
        return const [
          Icons.architecture_rounded,
          Icons.account_tree_rounded,
          Icons.hub_rounded,
          Icons.schema_rounded,
          Icons.lan_rounded,
        ];
      case GameCategory.vocabulary:
        return const [
          Icons.bubble_chart_rounded,
          Icons.category_rounded,
          Icons.extension_rounded,
          Icons.widgets_rounded,
          Icons.apps_rounded,
        ];
      case GameCategory.accent:
        return const [
          Icons.waves_rounded,
          Icons.record_voice_over_rounded,
          Icons.graphic_eq_rounded,
          Icons.vibration_rounded,
          Icons.tune_rounded,
        ];
      case GameCategory.roleplay:
        return const [
          Icons.theater_comedy_rounded,
          Icons.forum_rounded,
          Icons.alt_route_rounded,
          Icons.groups_rounded,
          Icons.chat_bubble_outline_rounded,
        ];
      case GameCategory.eliteMastery:
        return const [
          Icons.workspace_premium_rounded,
          Icons.military_tech_rounded,
          Icons.diamond_rounded,
          Icons.emoji_events_rounded,
          Icons.star_rounded,
        ];
    }
  }

  List<Widget> _buildCachedPieces(Size viewportSize) {
    if (_cachedPieces != null &&
        _cachedCategory == widget.category &&
        _cachedAccent == widget.accentColor &&
        _cachedDark == widget.isDark &&
        _cachedSparkles == widget.includeSparkles &&
        _cachedSize == viewportSize) {
      return _cachedPieces!;
    }

    final rng = math.Random(widget.category.index * 1337 + 42);
    final categoryIcons = _iconsForCategory(widget.category);
    final pieces = <Widget>[];
    final iconAlpha = widget.isDark ? 0.14 : 0.08;

    for (int i = 0; i < categoryIcons.length; i++) {
      final leftFraction = 0.08 + rng.nextDouble() * 0.84;
      final topFraction = (0.08 + (i * 0.17) + rng.nextDouble() * 0.08).clamp(
        0.05,
        0.92,
      );
      final iconSize = (16.0 + rng.nextInt(12)).r;

      pieces.add(
        Positioned(
          left: leftFraction * 1.sw,
          top: topFraction * 1.sh,
          child: Icon(
            categoryIcons[i],
            size: iconSize,
            color: widget.accentColor.withValues(alpha: iconAlpha),
          ),
        ),
      );
    }

    if (widget.includeSparkles) {
      final starAlpha = widget.isDark ? 0.10 : 0.06;
      for (int j = 0; j < 4; j++) {
        final leftFraction = 0.05 + rng.nextDouble() * 0.9;
        final topFraction = (0.12 + j * 0.22 + rng.nextDouble() * 0.06)
            .clamp(0.05, 0.92);
        final starSize = (10.0 + rng.nextInt(6)).r;

        pieces.add(
          Positioned(
            left: leftFraction * 1.sw,
            top: topFraction * 1.sh,
            child: Icon(
              Icons.auto_awesome,
              size: starSize,
              color: widget.accentColor.withValues(alpha: starAlpha),
            ),
          ),
        );
      }
    }

    _cachedPieces = pieces;
    _cachedCategory = widget.category;
    _cachedAccent = widget.accentColor;
    _cachedDark = widget.isDark;
    _cachedSparkles = widget.includeSparkles;
    _cachedSize = viewportSize;
    return pieces;
  }

  @override
  Widget build(BuildContext context) {
    final viewportSize = MediaQuery.sizeOf(context);
    return RepaintBoundary(
      child: IgnorePointer(
        child: Stack(children: _buildCachedPieces(viewportSize)),
      ),
    );
  }
}
