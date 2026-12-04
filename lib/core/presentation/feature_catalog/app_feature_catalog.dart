import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_router.dart';

/// Categories grouping the entire Vowl application ecosystem.
enum FeatureCategory {
  games('100+ Games', LucideIcons.gamepad2, AppColors.indigo500),
  aiTools('AI & Vision', LucideIcons.sparkles, AppColors.blue500),
  analytics('Reports & Errors', LucideIcons.barChart2, AppColors.emerald500),
  gaming('Boutique & Rank', LucideIcons.trophy, AppColors.amber500),
  voice('Accents & Speech', LucideIcons.mic, AppColors.violet500);

  final String label;
  final IconData icon;
  final Color color;

  const FeatureCategory(this.label, this.icon, this.color);
}

/// Metadata model describing a single discoverable feature in Vowl.
class AppFeatureItem {
  final String id;
  final String title;
  final String subtitle;
  final String? badge;
  final IconData icon;
  final Color accentColor;
  final FeatureCategory category;
  final String route;
  final bool isHighlight;
  final List<String> keywords;

  const AppFeatureItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.category,
    required this.route,
    this.badge,
    this.isHighlight = false,
    this.keywords = const [],
  });
}

/// Central registry indexing every feature, tool, and game across the entire app.
class AppFeatureCatalog {
  AppFeatureCatalog._();

  static const List<AppFeatureItem> allFeatures = [
    // ── 0. High-Priority Social & PvP Engines ──────────────────────────────
    AppFeatureItem(
      id: 'pvp_staking_arena',
      title: '1v1 PvP Arena',
      subtitle:
          'Live 5-round vocabulary duels with smart matching and friend invites',
      badge: 'Live Duel',
      icon: LucideIcons.swords,
      accentColor: AppColors.indigo500,
      category: FeatureCategory.gaming,
      route: AppRouter.gamesRoute,
      isHighlight: true,
      keywords: [
        'arena',
        'pvp',
        'duel',
        '1v1',
        'battle',
        'challenge',
        'rival',
        'quick match',
        'rematch',
        'clash',
        'vocabulary duel',
      ],
    ),
    AppFeatureItem(
      id: 'ambassador_referral_hub',
      title: 'Ambassador Program & Referral Hub',
      subtitle:
          'Invite friends to earn 100 Bonus Coins, 1-Day VIP trials & Monthly Cup prizes',
      badge: 'Free VIP & Coins',
      icon: LucideIcons.gift,
      accentColor: AppColors.indigo500,
      category: FeatureCategory.gaming,
      route: AppRouter.referralRoute,
      isHighlight: true,
      keywords: [
        'referral',
        'invite',
        'friends',
        'ambassador',
        'earn coins',
        'free vip',
        'code',
        'bonus',
        'monthly cup',
      ],
    ),
    // ── 1. 100+ Games across 9 Adult Pillars ────────────────────────────────
    AppFeatureItem(
      id: 'games_hub',
      title: '100+ Games Hub',
      subtitle: 'Over 100 learning games organized by skill and difficulty',
      badge: '100+ Games',
      icon: LucideIcons.layers,
      accentColor: AppColors.indigo500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      isHighlight: true,
      keywords: [
        'games',
        'play',
        'curriculum',
        'pillars',
        'levels',
        'hub',
        'practice',
        'quiz',
        'all',
      ],
    ),
    AppFeatureItem(
      id: 'speaking_pillar',
      title: 'Speaking & Speech Recognition',
      subtitle: '10 speaking games with live microphone scoring & karaoke',
      badge: 'Mic AI',
      icon: LucideIcons.mic,
      accentColor: AppColors.indigo500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'speak',
        'speaking',
        'speech',
        'microphone',
        'mic',
        'karaoke',
        'voice',
        'talk',
        'pronunciation',
      ],
    ),
    AppFeatureItem(
      id: 'listening_pillar',
      title: 'Listening Comprehension',
      subtitle: '10 auditory games: fast speech decoder & ambient recognition',
      badge: 'Ear Training',
      icon: LucideIcons.headphones,
      accentColor: AppColors.blue500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'listen',
        'listening',
        'ear',
        'audio',
        'sound',
        'comprehension',
        'decoder',
        'hear',
      ],
    ),
    AppFeatureItem(
      id: 'reading_pillar',
      title: 'Reading Mastery',
      subtitle: '12 reading challenges: speed check, cloze tests & inference',
      badge: 'Speed Reading',
      icon: LucideIcons.bookOpen,
      accentColor: AppColors.emerald500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'read',
        'reading',
        'speed',
        'cloze',
        'text',
        'comprehension',
        'inference',
        'articles',
        'story',
      ],
    ),
    AppFeatureItem(
      id: 'writing_pillar',
      title: 'Writing & Daily Journal',
      subtitle:
          '11 creative games: fix sentence, story summary & email drafting',
      badge: 'Composition',
      icon: LucideIcons.penTool,
      accentColor: AppColors.amber500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'write',
        'writing',
        'journal',
        'essay',
        'sentence',
        'composition',
        'grammar',
        'summary',
        'draft',
      ],
    ),
    AppFeatureItem(
      id: 'grammar_pillar',
      title: 'Grammar Precision',
      subtitle: '19 grammar quests: tenses, sentence correction & conditionals',
      badge: '19 Quests',
      icon: LucideIcons.checkSquare,
      accentColor: AppColors.violet500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'grammar',
        'tenses',
        'rules',
        'verbs',
        'clauses',
        'conditionals',
        'correction',
        'syntax',
      ],
    ),
    AppFeatureItem(
      id: 'vocabulary_pillar',
      title: 'Vocabulary & 3D Flashcards',
      subtitle:
          '12 vocab quests: affixes, idioms, collocations & word building',
      badge: 'Flashcards',
      icon: LucideIcons.bookmark,
      accentColor: AppColors.rose500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'vocab',
        'vocabulary',
        'words',
        'flashcards',
        'affixes',
        'idioms',
        'collocations',
        '3d',
      ],
    ),
    AppFeatureItem(
      id: 'accent_pillar',
      title: 'Accent & Intonation Training',
      subtitle:
          '12 phonology drills: minimal pairs, syllable stress & shadowing',
      badge: 'Phonics',
      icon: LucideIcons.volume2,
      accentColor: AppColors.indigo500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'accent',
        'accents',
        'pronunciation',
        'phonics',
        'stress',
        'intonation',
        'shadowing',
        'minimal pairs',
        'ipa',
      ],
    ),
    AppFeatureItem(
      id: 'roleplay_pillar',
      title: 'Real-Life Roleplay',
      subtitle: '10 conversational simulations: job interview, travel & dining',
      badge: 'Conversations',
      icon: LucideIcons.users,
      accentColor: AppColors.teal500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      isHighlight: true,
      keywords: [
        'roleplay',
        'conversation',
        'dialogue',
        'chat',
        'interview',
        'travel',
        'restaurant',
        'real-life',
        'scenario',
      ],
    ),
    AppFeatureItem(
      id: 'quest_library',
      title: 'Quest Library',
      subtitle: 'Explore the complete syllabus catalog and themed quests',
      badge: 'Full Catalog',
      icon: LucideIcons.compass,
      accentColor: AppColors.blue500,
      category: FeatureCategory.games,
      route: AppRouter.libraryRoute,
      keywords: [
        'library',
        'catalog',
        'syllabus',
        'curriculum',
        'topics',
        'quests',
        'courses',
      ],
    ),
    AppFeatureItem(
      id: 'elite_mastery',
      title: 'Elite Mastery (Advanced Quests)',
      subtitle: 'Accent shadowing, idiom match, speed spelling & story builder',
      badge: 'Elite Tier',
      icon: LucideIcons.crown,
      accentColor: AppColors.amber500,
      category: FeatureCategory.games,
      route: AppRouter.gamesRoute,
      keywords: [
        'elite',
        'mastery',
        'hard',
        'advanced',
        'prestige',
        'expert',
        'shadowing',
        'spelling',
      ],
    ),

    // ── 2. Global Tools ─────────────────────────────────────────────────────
    AppFeatureItem(
      id: 'offline_translate',
      title: '50+ Languages Offline Translator',
      subtitle:
          'Translate words and sentences across 50+ languages without internet',
      badge: '50+ Offline',
      icon: LucideIcons.languages,
      accentColor: AppColors.emerald500,
      category: FeatureCategory.aiTools,
      route: AppRouter.translateRoute,
      isHighlight: true,
      keywords: [
        'translate',
        'translator',
        'translation',
        'languages',
        'offline',
        'dictionary',
        'multilingual',
      ],
    ),
    AppFeatureItem(
      id: 'daily_words',
      title: 'Daily Words',
      subtitle:
          'Curated vocabulary of the day with audio pronunciation & examples',
      badge: 'Curated Daily',
      icon: LucideIcons.calendar,
      accentColor: AppColors.amber500,
      category: FeatureCategory.aiTools,
      route: AppRouter.dailyWordsRoute,
      keywords: [
        'daily',
        'words',
        'word of the day',
        'curated',
        'today',
        'vocabulary',
        'audio',
      ],
    ),
    AppFeatureItem(
      id: 'word_bank',
      title: 'Word Bank & Saved Vocab',
      subtitle:
          'Your personal vocabulary notebook with saved words and mastery review',
      badge: 'Notebook',
      icon: LucideIcons.bookmark,
      accentColor: AppColors.teal500,
      category: FeatureCategory.aiTools,
      route: AppRouter.wordBankRoute,
      keywords: [
        'word',
        'bank',
        'vocab',
        'notebook',
        'saved',
        'review',
        'flashcards',
        'definitions',
        'dictionary',
      ],
    ),

    // ── 3. Growth, Reports & Analytics ──────────────────────────────────────
    AppFeatureItem(
      id: 'learning_report',
      title: 'Learning Report & Analytics',
      subtitle: 'Track your daily accuracy, study time, and skill milestones',
      badge: 'Analytics',
      icon: LucideIcons.barChart2,
      accentColor: AppColors.emerald500,
      category: FeatureCategory.analytics,
      route: AppRouter.progressDashboardRoute,
      isHighlight: true,
      keywords: [
        'report',
        'analytics',
        'stats',
        'accuracy',
        'time',
        'progress',
        'dashboard',
        'charts',
      ],
    ),
    AppFeatureItem(
      id: 'levels_roadmap',
      title: 'Level Progression & XP Map',
      subtitle:
          'Track your path across 200+ difficulty levels and rank promotions',
      badge: 'Roadmap',
      icon: LucideIcons.map,
      accentColor: AppColors.emerald500,
      category: FeatureCategory.analytics,
      route: AppRouter.levelsRoute,
      keywords: [
        'level',
        'levels',
        'xp',
        'roadmap',
        'progress',
        'progression',
        'stages',
        'map',
      ],
    ),
    AppFeatureItem(
      id: 'streak_hub',
      title: 'Daily Streak & Motivation',
      subtitle: 'Daily streak tracker, weekly motivation audio & streak freeze',
      badge: 'Streak Shield',
      icon: LucideIcons.flame,
      accentColor: AppColors.rose500,
      category: FeatureCategory.analytics,
      route: AppRouter.streakRoute,
      keywords: [
        'streak',
        'flame',
        'daily',
        'freeze',
        'shield',
        'motivation',
        'habit',
        'fire',
      ],
    ),

    // ── 4. Mascot, Boutique & Leaderboards ──────────────────────────────────
    AppFeatureItem(
      id: 'buddy_boutique',
      title: 'Buddy Boutique & Mascot Hub',
      subtitle:
          'Customize your mascot companion with outfits, hats, glasses & skins',
      badge: 'Outfits & Pet',
      icon: LucideIcons.sparkles,
      accentColor: AppColors.amber500,
      category: FeatureCategory.gaming,
      route: AppRouter.vowlMascotRoute,
      isHighlight: true,
      keywords: [
        'boutique',
        'shop',
        'mascot',
        'pet',
        'outfits',
        'clothes',
        'hats',
        'glasses',
        'customization',
      ],
    ),
    AppFeatureItem(
      id: 'trophy_room',
      title: '3D Trophy Showcase',
      subtitle:
          'Interactive 3D trophy room highlighting tournament trophies and milestones',
      badge: '3D Trophies',
      icon: LucideIcons.trophy,
      accentColor: AppColors.amber500,
      category: FeatureCategory.gaming,
      route: AppRouter.trophyRoomRoute,
      keywords: [
        'trophy',
        'room',
        'showcase',
        'medals',
        'awards',
        '3d',
        'milestones',
      ],
    ),
    AppFeatureItem(
      id: 'leaderboard',
      title: 'Global & League Leaderboard',
      subtitle:
          'Weekly competitive tiers with global player rankings and rewards',
      badge: 'Leagues',
      icon: LucideIcons.trophy,
      accentColor: AppColors.goldSolid,
      category: FeatureCategory.gaming,
      route: AppRouter.leaderboardRoute,
      keywords: [
        'leaderboard',
        'rank',
        'leagues',
        'weekly',
        'global',
        'competition',
        'trophy',
        'top',
      ],
    ),
    AppFeatureItem(
      id: 'hall_of_fame',
      title: 'Hall of Fame & Badges',
      subtitle:
          'Showcase of earned achievement badges, medals, and mastery milestones',
      badge: 'Trophy Room',
      icon: LucideIcons.award,
      accentColor: AppColors.violet500,
      category: FeatureCategory.gaming,
      route: AppRouter.profileRoute,
      keywords: [
        'hall of fame',
        'badges',
        'medals',
        'achievements',
        'milestones',
        'profile',
      ],
    ),

    // ── 5. Accents & Speech Settings ────────────────────────────────────────
    AppFeatureItem(
      id: 'voice_accents',
      title: '6 World Accent Presets',
      subtitle:
          'Practice with British (IELTS), American, Australian, and Indian voices',
      badge: '6 Accents',
      icon: LucideIcons.globe,
      accentColor: AppColors.violet500,
      category: FeatureCategory.voice,
      route: AppRouter.settingsRoute,
      isHighlight: true,
      keywords: [
        'voice',
        'accent',
        'accents',
        'speech',
        'british',
        'american',
        'australian',
        'indian',
        'ielts',
        'audio',
      ],
    ),
  ];

  /// Statically precomputed category counts for instantaneous O(1) tab header rendering.
  static final Map<FeatureCategory, int> categoryCounts = {
    for (final cat in FeatureCategory.values)
      cat: allFeatures.where((f) => f.category == cat).length,
  };
}
