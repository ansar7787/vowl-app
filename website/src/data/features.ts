export interface FeatureGroup {
  id: string;
  tag: string;
  title: string;
  summary: string;
  accent: 'primary' | 'secondary' | 'amber';
  items: string[];
}

export const IN_GAME_MECHANICS = [
  'Live Speech Recognition (Mic AI / STT Auto-Pass & Speak-to-Confirm)',
  'Shadow Playback Compare (record voice, waveform visualizer, compare with native audio)',
  'Blind Dictation Mode & Type-to-Confirm Overlay',
  'Smart Typo Controller & Gibberish Detector',
  'Custom In-App QWERTY Keyboard',
  'Dynamic Anagram & Jigsaw Sentence/Word Builders',
  'Evidence Highlighting & Reading Self-Evaluation Cards',
  'Speed Challenge Timer',
  'Quest Briefing Overlay & Pedagogical Rule Box',
  'Story Dialogue Box & Peeking Mascot Companion',
  'In-Game Pause Menu & Victory Flight (Coin/Star) Animations',
  'In-Game Hint System & Snap Quiz Dialog (3-question active recall)',
  'Mistake Vaults (Collocation & Word Formation mistake tracking)',
  '3-Star Level Rating, Toll Gate Checkpoints & Star Vault Reward Chests',
];

export const ARENA_RANKS = ['Recruit', 'Contender', 'Gladiator', 'Champion', 'Legend'];

export const ARENA_MODES = [
  'Word Clash',
  'Phrase Duel',
  'Sentence Strike',
  'Context Blitz',
  'Word Snap',
  'Type Duel',
  'Rapid Judge',
  'Sentence Build',
  'Spot Error',
  'Speed Spell',
];

export const MASCOT_BUDDIES = [
  { name: 'Ollie', species: 'Owl' },
  { name: 'Sky', species: 'Eagle' },
  { name: 'Luna', species: 'Swan' },
  { name: 'Rio', species: 'Parrot' },
  { name: 'Bram', species: 'Bat' },
  { name: 'Bea', species: 'Peacock' },
  { name: 'Pip', species: 'Penguin' },
  { name: 'Ash', species: 'Wolf' },
  { name: 'Rex', species: 'Dragon' },
  { name: 'Star', species: 'Unicorn' },
];

export const PLATFORM_CAPABILITIES: FeatureGroup[] = [
  {
    id: 'curriculum-engine',
    tag: 'Curriculum & Study Tools',
    title: '100 Games, 20,000 Levels & 14 In-Game Mechanics',
    summary:
      'Every game features 200 levels along an XP Roadmap with S-curve overworld maps, glass map headers, Quest Library filters, Quick Resume Hero Card, and Toll Gate Checkpoints.',
    accent: 'primary',
    items: [
      '3-Phase Vocabulary Loop (Learn → Practice → Mastery) & 3-Star level ratings',
      'Shadow Playback Compare with voice recording & waveform visualizer',
      'Blind Dictation, Custom QWERTY Keyboard, Anagram & Jigsaw builders',
      'Smart Typo Controller, Gibberish Detector, Evidence Highlighting & Mistake Vaults',
      'Quest Briefing Overlay, Pedagogical Rule Box, Snap Quiz Dialog, In-Game Pause Menu & Star Vault Chests',
    ],
  },
  {
    id: 'arena-duels',
    tag: '1v1 Arena & Offline Mastery',
    title: 'Live PvP Coin Duels & Offline 3-Lives AI Duels',
    summary:
      'Compete globally in live 1v1 PvP matches with 30-coin entry stakes and 50-coin + XP winner pots, or sharpen skills offline per category.',
    accent: 'amber',
    items: [
      '5 Competitive Ranks: Recruit → Contender → Gladiator → Champion → Legend',
      '10 Arena Content Modes: Word Clash, Phrase Duel, Sentence Strike, Context Blitz, Word Snap, Type Duel, Rapid Judge, Sentence Build, Spot Error, Speed Spell',
      '7 Live Duel Mechanics: Word Snap, Type Duel, Rapid Fire Judge, Sentence Build, Spot the Error, MCQ Classic, Speed Spell (+ Voice Duel)',
      'Quick Matchmaking, Ghost Rival Smart Fallback, Friend Room Invites (/duel/:roomCode), Rematch, Match History & Arena Stats',
      'Offline 1v1 Mastery Duel (3-Lives Knockout + Speed Score AI Duels per category with crowns & daily bonus coins)',
    ],
  },
  {
    id: 'voice-translator',
    tag: 'Translation & Voice Engine',
    title: '58-Language Offline Translator & 6 World Accents',
    summary:
      'Google ML Kit offline translation runs directly on your device alongside 6 free world accent TTS presets, Voice Discovery Card, and Pro Voice Studio.',
    accent: 'secondary',
    items: [
      '58-Language On-Device Offline Translator with pack download manager, Voice STT/TTS & one-tap swap',
      '6 Free World Accents: Friendly Teacher, Clear Guide (US), British (IELTS), Australian, Indian English, Device Default',
      'Pro Voice Studio (VIP): Custom Speech Speed (0.5x–1.5x) & Slow Practice Mode (0.65x)',
      'Daily Words (10/day 3D flip cards with TTS & translations) & Personal Word Bank (All/Today/Practice/Mastered with spaced repetition)',
      'Discovery Deck (Smart Focus tutor, Daily Workout, Rapid Recall, Sentence Lab) & Inline Smart Notification Cards',
    ],
  },
  {
    id: 'mascot-rewards',
    tag: 'Mascots, Streaks & Social',
    title: 'Egg Hatching, 10 Buddies, Trophies & Weekly Leagues',
    summary:
      'Hatch your companion egg after signup, style buddies in the Boutique, protect daily streaks, and climb Weekly League podiums.',
    accent: 'amber',
    items: [
      '10 Buddies: Ollie (Owl), Sky (Eagle), Luna (Swan), Rio (Parrot), Bram (Bat), Bea (Peacock), Pip (Penguin), Ash (Wolf), Rex (Dragon), Star (Unicorn)',
      '14 Equipable Accessories across 4 slots (Head, Neck, Aura, Charm) & 6 Emotions (Neutral, Happy, Closed, Sad, Worried, Thinking)',
      'Daily Streak Hub: Calendar, Milestones, Streak Shield (Freeze), Streak Repair (Coins / Ad / Free), Double XP & Permanent XP Boost',
      'Daily Mystery Chest, Daily Gift / VIP Daily Gift, 3X Triple-Up Post-Game Rewards & Player Passport Share Cards',
      'Weekly League & All-Time Leaderboards (Podium, Overtake HUD, Last Week Winners Hall, Champion Dialog, Rival Challenge & Prestige Trophy Sheet) + Trophy Room (Bronze Wings → Galactic Grandmaster) + Ambassador Hub (/invite/:code: clipboard detector, Monthly Cup, +100 Coins & 1-Day VIP)',
    ],
  },
  {
    id: 'analytics-economy',
    tag: 'Analytics & Economy',
    title: 'Learning Reports, Coin Ledger & Transparent Store',
    summary:
      'Track 7-day XP progress and cross-category mastery alongside a transparent Coin Wallet, Store, and dual payment gateways.',
    accent: 'primary',
    items: [
      'Learning Report & Progress Dashboard: 7-Day Weekly XP Chart, Cross-Category Mastery Overview & Adventure Level/XP/Coins breakdown',
      'Coin Wallet & full Coin Ledger transaction history, Coin Packs, Hint Packs & Golden Key Shop',
      'Optional AdMob Rewarded, Interstitial & Banner ads with GDPR UMP Privacy Consent',
      'Dual Payment Gateways: Razorpay (India) & Google Play Billing (International)',
      'In-App Feature Directory (searchable catalog) & Daily Linguistic Calendar Tips / Motivation Card',
    ],
  },
  {
    id: 'localization-security',
    tag: 'Offline & Account Security',
    title: '18 UI Languages + RTL, 3 Themes & Protected Accounts',
    summary:
      'Built for global learners, smooth offline use, and protected accounts.',
    accent: 'secondary',
    items: [
      '18 App Interface Languages (EN, HI, ES, PT, AR, FR, RU, ZH, KO, JA, DE, ML, KN, TA, TE, MR, BN, GU) with full RTL support',
      '3-Way Theme Matrix (Light, Dark, OLED Midnight + System Sync), In-Game Settings Quick Modal, Low Animation, Reduce Gestures, Sound/Haptics & Live Cache Clear',
      'Offline Play Gate (3 free offline levels per 24h + ad unlock / VIP unlimited), Offline Reward Sync & Audio Pool Asset Preloading',
      'Dynamic Notifications (FCM + Streak Risk, Re-engagement, Daily Words, Sunday League Reset & Milestones) + In-App Review & Deferred Updates',
      'Email/Password & Google Sign-In, Root/Emulator Guard, Play Integrity / App Check, Crashlytics, Remote Config, Atomic Cloud Functions & GDPR Data Export / Deletion',
    ],
  },
];

export const UI_LANGUAGES = [
  'English',
  'Hindi',
  'Spanish',
  'Portuguese',
  'Arabic (RTL)',
  'French',
  'Russian',
  'Chinese',
  'Korean',
  'Japanese',
  'German',
  'Malayalam',
  'Kannada',
  'Tamil',
  'Telugu',
  'Marathi',
  'Bengali',
  'Gujarati',
];
