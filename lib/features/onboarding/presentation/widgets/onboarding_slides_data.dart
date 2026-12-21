import 'package:flutter/material.dart';

/// Descriptor for one Clean-White Swiss Bento onboarding slide.
@immutable
class OnboardingSlideData {
  final String headlineKey;
  final String headline;
  final String subtitleKey;
  final String subtitle;
  final List<OnboardingCapabilityChip> capabilities;

  const OnboardingSlideData({
    required this.headlineKey,
    required this.headline,
    required this.subtitleKey,
    required this.subtitle,
    required this.capabilities,
  });
}

/// Crisp capability cell inside the 3-column Bento highlight strip.
@immutable
class OnboardingCapabilityChip {
  final IconData icon;
  final String labelKey;
  final String label;

  const OnboardingCapabilityChip({
    required this.icon,
    required this.labelKey,
    required this.label,
  });
}

const List<OnboardingSlideData> kOnboardingSlides = [
  OnboardingSlideData(
    headlineKey: 'onboarding.slide1_headline',
    headline: 'Speak & Play English',
    subtitleKey: 'onboarding.slide1_subtitle',
    subtitle:
        'Practice speaking, listening, and word puzzles across 100 guided games.',
    capabilities: [
      OnboardingCapabilityChip(
        icon: Icons.mic_rounded,
        labelKey: 'onboarding.slide1_f1',
        label: 'Voice\nPractice',
      ),
      OnboardingCapabilityChip(
        icon: Icons.extension_rounded,
        labelKey: 'onboarding.slide1_f2',
        label: 'Word\nPuzzles',
      ),
      OnboardingCapabilityChip(
        icon: Icons.public_rounded,
        labelKey: 'onboarding.slide1_f3',
        label: 'US & UK\nVoices',
      ),
    ],
  ),
  OnboardingSlideData(
    headlineKey: 'onboarding.slide2_headline',
    headline: 'Translate & Learn',
    subtitleKey: 'onboarding.slide2_subtitle',
    subtitle:
        'Translate 50+ languages offline and practice 10 new words every day.',
    capabilities: [
      OnboardingCapabilityChip(
        icon: Icons.translate_rounded,
        labelKey: 'onboarding.slide2_f1',
        label: 'Offline\nTranslate',
      ),
      OnboardingCapabilityChip(
        icon: Icons.auto_stories_rounded,
        labelKey: 'onboarding.slide2_f2',
        label: 'Daily 10\nWords',
      ),
      OnboardingCapabilityChip(
        icon: Icons.cloud_off_rounded,
        labelKey: 'onboarding.slide2_f3',
        label: 'Works\nOffline',
      ),
    ],
  ),
  OnboardingSlideData(
    headlineKey: 'onboarding.slide3_headline',
    headline: 'Build a Daily Habit',
    subtitleKey: 'onboarding.slide3_subtitle',
    subtitle:
        'Save your streak with shields, dress up your buddy, and review past words.',
    capabilities: [
      OnboardingCapabilityChip(
        icon: Icons.shield_rounded,
        labelKey: 'onboarding.slide3_f1',
        label: 'Streak\nShields',
      ),
      OnboardingCapabilityChip(
        icon: Icons.checkroom_rounded,
        labelKey: 'onboarding.slide3_f2',
        label: 'Outfits\n& Badges',
      ),
      OnboardingCapabilityChip(
        icon: Icons.autorenew_rounded,
        labelKey: 'onboarding.slide3_f3',
        label: 'Word\nReview',
      ),
    ],
  ),
  OnboardingSlideData(
    headlineKey: 'onboarding.slide4_headline',
    headline: 'Play 1v1 Duels',
    subtitleKey: 'onboarding.slide4_subtitle',
    subtitle:
        'Face real players in timed 1v1 word rounds to climb ranks and win coins.',
    capabilities: [
      OnboardingCapabilityChip(
        icon: Icons.sports_esports_rounded,
        labelKey: 'onboarding.slide4_f1',
        label: 'Live 1v1\nMatches',
      ),
      OnboardingCapabilityChip(
        icon: Icons.timer_rounded,
        labelKey: 'onboarding.slide4_f2',
        label: 'Timed\nRounds',
      ),
      OnboardingCapabilityChip(
        icon: Icons.emoji_events_rounded,
        labelKey: 'onboarding.slide4_f3',
        label: 'Ranks\n& Coins',
      ),
    ],
  ),
];
