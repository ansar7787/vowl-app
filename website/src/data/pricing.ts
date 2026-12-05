export type CurrencyCode = 'INR' | 'USD' | 'EUR' | 'GBP';

export interface VipPlan {
  id: 'weekly' | 'monthly' | 'yearly';
  name: string;
  durationLabel: string;
  tag?: string;
  accentColor: string;
  featured?: boolean;
  prices: Record<CurrencyCode, { current: string; original: string; period: string }>;
  features: string[];
}

export interface CoinPack {
  id: 'starter_pack' | 'explorer_pack' | 'master_pack';
  name: string;
  coins: number;
  keys: number;
  inrPrice: string;
  globalSku: string;
  description: string;
}

/**
 * Synced directly with lib/features/premium/presentation/pages/premium_screen.dart,
 * functions/index.js, and the Vowl Pro / VIP feature inventory.
 */
export const VIP_PLANS: VipPlan[] = [
  {
    id: 'weekly',
    name: 'Weekly VIP',
    durationLabel: '7-Day One-Time Pass',
    accentColor: '#F43F5E',
    prices: {
      INR: { current: '₹49', original: '₹59', period: '/ 7 days' },
      USD: { current: '$0.99', original: '$1.49', period: '/ 7 days' },
      EUR: { current: '€0.99', original: '€1.49', period: '/ 7 days' },
      GBP: { current: '£0.89', original: '£1.29', period: '/ 7 days' },
    },
    features: [
      'Zero Ads & All 20,000 Levels unlocked',
      'Unlimited Offline Mode & Unlimited Daily Words',
      'Pro Voice Studio (0.5x–1.5x speed & 0.65x Slow Mode)',
      '100 Daily Bonus Coins, 2x Speed Progress & VIP Badges',
    ],
  },
  {
    id: 'monthly',
    name: 'Monthly VIP',
    durationLabel: '30-Day One-Time Pass',
    tag: 'MOST POPULAR',
    accentColor: '#4F46E5',
    featured: true,
    prices: {
      INR: { current: '₹129', original: '₹199', period: '/ 30 days' },
      USD: { current: '$2.49', original: '$3.99', period: '/ 30 days' },
      EUR: { current: '€2.49', original: '€3.99', period: '/ 30 days' },
      GBP: { current: '£1.99', original: '£3.49', period: '/ 30 days' },
    },
    features: [
      'Zero Ads & All 20,000 Levels (no toll-gate waits)',
      'Unlimited Offline Mode & Unlimited Daily Words',
      'Pro Voice Studio (0.5x–1.5x speed & 0.65x Slow Mode)',
      '100 Daily Bonus Coins, VIP Daily Gift & 2x Speed Progress',
      'Verified VIP Badges — one-time pass, zero auto-renewal',
    ],
  },
  {
    id: 'yearly',
    name: 'Yearly VIP',
    durationLabel: '365-Day One-Time Pass',
    tag: 'BEST VALUE',
    accentColor: '#059669',
    prices: {
      INR: { current: '₹999', original: '₹1,799', period: '/ year' },
      USD: { current: '$14.99', original: '$24.99', period: '/ year' },
      EUR: { current: '€14.99', original: '€24.99', period: '/ year' },
      GBP: { current: '£12.99', original: '£21.99', period: '/ year' },
    },
    features: [
      'All Monthly VIP benefits for 365 days',
      'Lowest effective monthly cost with zero subscription lock-in',
      '100 Daily Bonus Coins + all upcoming realms & arena updates',
      'Priority Pro Voice Studio & VIP Hall of Fame prestige',
    ],
  },
];

export const COIN_PACKS: CoinPack[] = [
  {
    id: 'starter_pack',
    name: 'Starter Pack',
    coins: 500,
    keys: 0,
    inrPrice: '₹9',
    globalSku: 'vowl_coins_100',
    description: 'Coins for 1v1 Arena stakes, Hint Packs, and Streak Shield protection.',
  },
  {
    id: 'explorer_pack',
    name: 'Explorer Pack',
    coins: 1200,
    keys: 2,
    inrPrice: '₹19',
    globalSku: 'vowl_coins_500',
    description: 'Coins plus 2 Golden Keys for Toll Gate Checkpoints and Buddy Boutique unlocks.',
  },
  {
    id: 'master_pack',
    name: 'Master Pack',
    coins: 4000,
    keys: 8,
    inrPrice: '₹29',
    globalSku: 'vowl_coins_1000',
    description: 'Maximum coin reserve plus 8 Golden Keys for Buddies, Accessories, and Arena runs.',
  },
];
