export interface FaqItem {
  question: string;
  answer: string;
}

export const FAQS: FaqItem[] = [
  {
    question: 'Is Vowl free to play across all 100 games?',
    answer:
      'Yes. All 100 games across the 9 skill pillars (20,000 levels), Daily Words, Personal Word Bank, 6 free World Accent TTS presets, 58-language offline translator, and 1v1 Arena duels are accessible free. Toll Gates can be unlocked using earned Stars, Golden Keys, or Rewarded Ads — or bypassed instantly with an optional one-time VIP Pass.',
  },
  {
    question: 'Do VIP Passes auto-renew?',
    answer:
      'No. Weekly, Monthly, and Yearly VIP Passes are strictly one-time time-limited passes with zero auto-renewal. Payments are processed server-verified via Razorpay in India and Google Play Billing internationally.',
  },
  {
    question: 'How do 1v1 Arena Duels and Offline Mastery Duels work?',
    answer:
      'In the live 1v1 PvP Staking Arena, players stake 30 coins to compete across 10 content modes (such as Word Clash, Type Duel, Rapid Judge, Sentence Build, Spot Error, Speed Spell, and Voice Duel), climbing 5 ranks from Recruit to Legend — with Ghost Rival fallback and /duel/:roomCode friend invites. You can also play Offline 1v1 Mastery Duels (3-Lives Knockout + Speed Score AI Duels) per category.',
  },
  {
    question: 'What languages and offline tools are included?',
    answer:
      'Vowl includes an 18-language app interface with full RTL support (including Arabic, Hindi, Malayalam, Tamil, Telugu, Spanish, French, Japanese, and more) plus a 58-language on-device Google ML Kit offline translator with a downloadable pack manager. You get 3 free offline levels every 24 hours (unlockable via ad or unlimited with VIP), with automatic Offline Reward Sync.',
  },
  {
    question: 'How do I verify my email or permanently delete my account?',
    answer:
      'Email verification, password reset, and email recovery links open directly on vowl.in/auth-action. You can permanently delete your account and personal data inside the app (Profile → Settings → Danger Zone → Delete Account) or directly on the web at vowl.in/delete-account.',
  },
];
