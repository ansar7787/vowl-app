import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Single bullet highlight for a showcase slide.
class ShowcaseHighlight {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;

  const ShowcaseHighlight({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
  });
}

/// Slide configuration for onboarding and feature discovery tours.
class ShowcaseSlide {
  final String title;
  final String subtitle;
  final IconData heroIcon;
  final String heroTag;
  final List<Color> gradientColors;
  final Color accentColor;
  final List<ShowcaseHighlight> highlights;

  const ShowcaseSlide({
    required this.title,
    required this.subtitle,
    required this.heroIcon,
    required this.heroTag,
    required this.gradientColors,
    required this.accentColor,
    required this.highlights,
  });
}

/// Central catalog of showcase slides for the in-app Feature Directory bottom sheet tour.
///
/// NOTE: This showcase catalog is intentionally independent from the main
/// onboarding slides (`lib/features/onboarding/onboarding_screen.dart`).
/// The main onboarding uses SVG illustrations; this showcase uses icon-based
/// feature cards in a bottom sheet.
abstract final class VowlShowcaseCatalog {
  VowlShowcaseCatalog._();

  static const List<ShowcaseSlide> slides = [
    // ── Slide 1: Speech & Games ─────────────────────────────────────────────
    ShowcaseSlide(
      title: '100+ Games Across 9 Pillars',
      subtitle:
          'Practice speaking, master daily grammar, and build real-world conversation confidence.',
      heroIcon: LucideIcons.gamepad2,
      heroTag: '9 LEARNING PILLARS',
      gradientColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      accentColor: AppColors.indigo500,
      highlights: [
        ShowcaseHighlight(
          icon: LucideIcons.mic,
          title: 'Live Speech Practice',
          subtitle:
              'Instant pronunciation guidance to help you speak clearly and naturally',
          tint: Color(0xFF6366F1),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.sparkles,
          title: '19 Grammar Practice Games',
          subtitle: 'Master verb tenses, sentence puzzles, and vocabulary',
          tint: Color(0xFF8B5CF6),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.messageSquare,
          title: 'Everyday Conversations',
          subtitle:
              'Interactive dialogues for travel, dining, and daily situations',
          tint: Color(0xFFA855F7),
        ),
      ],
    ),

    // ── Slide 2: Offline Tools & 1v1 Duels ──────────────────────────────────
    ShowcaseSlide(
      title: 'Offline Translator & 1v1 Duels',
      subtitle:
          'Translate across 58 languages offline, save words to your Word Bank, and compete in 1v1 duels.',
      heroIcon: LucideIcons.languages,
      heroTag: 'OFFLINE TOOLS & DUELS',
      gradientColors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
      accentColor: AppColors.blue500,
      highlights: [
        ShowcaseHighlight(
          icon: LucideIcons.languages,
          title: '58+ Languages Offline',
          subtitle:
              'Translate words and full sentences without needing internet',
          tint: Color(0xFF06B6D4),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.bookmark,
          title: 'Daily Words & Word Bank',
          subtitle:
              'Build lasting vocabulary with curated daily flashcards and audio',
          tint: Color(0xFF0EA5E9),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.swords,
          title: '1v1 PvP & Mastery Duels',
          subtitle:
              'Challenge players live or sharpen speed in offline AI duels',
          tint: Color(0xFF2563EB),
        ),
      ],
    ),

    // ── Slide 3: Buddy & Rewards ───────────────────────────────────────────
    ShowcaseSlide(
      title: 'Buddy Boutique & Rewards',
      subtitle:
          'Dress up your companion mascot, earn achievements, and build daily learning streaks.',
      heroIcon: LucideIcons.sparkles,
      heroTag: 'MASCOT & REWARDS',
      gradientColors: [Color(0xFFF43F5E), Color(0xFFFB923C)],
      accentColor: AppColors.rose500,
      highlights: [
        ShowcaseHighlight(
          icon: LucideIcons.shirt,
          title: 'Buddy Boutique',
          subtitle:
              'Unlock stylish outfits, hats, glasses, and accessories for your buddy',
          tint: Color(0xFFF43F5E),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.medal,
          title: 'Badges & Achievements',
          subtitle: 'Complete learning quests and collect milestone badges',
          tint: Color(0xFFF59E0B),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.trophy,
          title: 'Streaks & Progression',
          subtitle:
              'Build consistent daily habits, level up, and unlock rewards',
          tint: Color(0xFFFB923C),
        ),
      ],
    ),

    // ── Slide 4: Progress & Accents ─────────────────────────────────────────
    ShowcaseSlide(
      title: 'Reports, Accents & Roadmaps',
      subtitle:
          'Track your weekly progress, climb 200-level XP maps, and tune your ear to global accents.',
      heroIcon: LucideIcons.barChart2,
      heroTag: 'PROGRESS & ACCENTS',
      gradientColors: [Color(0xFF10B981), Color(0xFF0D9488)],
      accentColor: AppColors.emerald500,
      highlights: [
        ShowcaseHighlight(
          icon: LucideIcons.barChart2,
          title: 'Weekly Learning Reports',
          subtitle:
              'Clear charts showing your daily accuracy, streak, and study time',
          tint: Color(0xFF10B981),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.map,
          title: '200-Level XP Roadmap',
          subtitle:
              'Unlock 3-star milestones and track mastery across all 9 pillars',
          tint: Color(0xFF14B8A6),
        ),
        ShowcaseHighlight(
          icon: LucideIcons.globe,
          title: '6 World Accents — All Free',
          subtitle:
              'Practice listening to American, British, Australian, Indian, Teacher, and System voices — all included',
          tint: Color(0xFF059669),
        ),
      ],
    ),
  ];
}
