<div align="center">

<img src="website/src/assets/brand/app-icon.webp" alt="Vowl App Icon" width="104" height="104" />

# Vowl — Gamified English Learning, 1v1 PvP Arena & Offline AI Coach

**Master English speaking, listening, reading, writing, grammar, vocabulary, accents, and real-life roleplay through 100 interactive games and 20,000 curriculum levels.**

[![Google Play](https://img.shields.io/badge/Google%20Play-Live%20(5.0%20%E2%98%85)-01875F?style=for-the-badge&logo=google-play&logoColor=white)](https://play.google.com/store/apps/details?id=com.vowl.app)
[![Website](https://img.shields.io/badge/Website-vowl.in-6366F1?style=for-the-badge&logo=google-chrome&logoColor=white)](https://vowl.in)
[![Android](https://img.shields.io/badge/Android-minSdk%2026%2B%20%7C%20v1.0.7-3DDC84?style=for-the-badge&logo=android&logoColor=black)](https://play.google.com/store/apps/details?id=com.vowl.app)
[![Flutter](https://img.shields.io/badge/Flutter-3.38%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10%2B-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20Functions-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)

[App Screenshots](#-app-screenshots) •
[Key Features](#-key-features) •
[100-Game Curriculum](#-100-game-curriculum-20000-levels) •
[Architecture](#-architecture--security) •
[Web Platform](#-companion-website-vowlin) •
[Setup](#-getting-started) •
[Testing & CI](#-testing--ci)

<br />

<img src="website/public/og/vowl-og.png" alt="Vowl — Speak English with Confidence" width="100%" />

</div>

---

## 📱 App Screenshots

> All screenshots below are captured directly from production builds of **Vowl (`com.vowl.app`)**.

### Core Learning, Realm Progression & Live 1v1 Arena

<div align="center">
<table>
  <tr>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/home-dashboard.webp" alt="Vowl Home Dashboard" width="200" /><br />
      <strong>Home Dashboard</strong><br />
      <sub>Daily streak, coin vault & quick realm jump</sub>
    </td>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/realm-map.webp" alt="Realm Adventure Map" width="200" /><br />
      <strong>20,000-Level Realm Map</strong><br />
      <sub>Curated paths, Star Vaults & Toll Gates</sub>
    </td>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/arena-duel.webp" alt="1v1 PvP Arena Duel" width="200" /><br />
      <strong>Real-Time 1v1 Arena</strong><br />
      <sub>7-round competitive PvP duels & live mechanics</sub>
    </td>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/weekly-leaderboard.webp" alt="Weekly Skill Leaderboard" width="200" /><br />
      <strong>Weekly Skill Leagues</strong><br />
      <sub>Real-time division rankings & hourly cache</sub>
    </td>
  </tr>
</table>
</div>

### Speaking Studio, Vocabulary Lab & Offline 58-Language Translation

<div align="center">
<table>
  <tr>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/pronunciation-voices.webp" alt="Pronunciation and Global Accents" width="200" /><br />
      <strong>Pro Voice Studio</strong><br />
      <sub>6 free voice presets & 0.5x–1.5x playback speed</sub>
    </td>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/phrasal-gym-speak.webp" alt="Speaking and Phrasal Gym" width="200" /><br />
      <strong>Speaking & Phrasal Gym</strong><br />
      <sub>Speech recognition & shadow comparison</sub>
    </td>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/word-formation.webp" alt="Word Formation Mechanic" width="200" /><br />
      <strong>Interactive Mechanics</strong><br />
      <sub>14 in-game learning tools & smart hints</sub>
    </td>
    <td align="center" width="25%">
      <img src="website/src/assets/screenshots/lesson-translate.webp" alt="Offline ML Kit Lesson Translation" width="200" /><br />
      <strong>58-Language Translation</strong><br />
      <sub>On-device ML Kit instant lesson lookup</sub>
    </td>
  </tr>
</table>
</div>

### Collectible Buddies, Trophy Room & Global Multilingual UI

<div align="center">
<table>
  <tr>
    <td align="center" width="33%">
      <img src="website/src/assets/screenshots/vowl-nest-buddies.webp" alt="Vowl Nest Collectible Buddies" width="200" /><br />
      <strong>Vowl Nest & Boutique</strong><br />
      <sub>10 mascot buddies & 14 equippable accessories</sub>
    </td>
    <td align="center" width="33%">
      <img src="website/src/assets/screenshots/trophy-room.webp" alt="Trophy Room Achievements" width="200" /><br />
      <strong>Trophy Room</strong><br />
      <sub>Milestone badges, titles & realm mastery</sub>
    </td>
    <td align="center" width="33%">
      <img src="website/src/assets/screenshots/languages-picker.webp" alt="18 UI Languages Picker" width="200" /><br />
      <strong>18 UI Languages (+ RTL)</strong><br />
      <sub>Full localization including RTL Arabic</sub>
    </td>
  </tr>
</table>
</div>

---

## ✨ Key Features

### 1. 100 Interactive Games Across 9 Skill Realms (`20,000` Levels)
- **9 Distinct Skill Categories** covering **Speaking (10)**, **Listening (10)**, **Reading (12)**, **Writing (11)**, **Grammar (19)**, **Vocabulary (12)**, **Accent & Phonology (12)**, **Real-Life Roleplay (10)**, and **Elite Mastery (4)**.
- **200 structured levels per game** (`100 × 200 = 20,000` total levels), progressing cleanly through **Learn → Practice → Mastery** phases with **3-Star level ratings**.
- **Adventure Progression:** S-curve illustrated realm maps featuring **Toll Gate Checkpoints**, **Star Vaults**, **Quest Library Filters**, and a **Quick Resume Hero Card**.

### 2. 14 In-Game Learning Tools & Mechanics
Built on a unified `GameScreenMixin<T>` and `GameBaseLayout` framework for consistent responsiveness and accessibility:
- **Speech & Shadowing:** Live Speech Recognition (`STT Auto-Pass` & `Speak-to-Confirm`) plus **Shadow Playback Compare** (voice recording, waveform visualizer, and native comparison).
- **Typing & Tactile Builders:** **Blind Dictation & Type-to-Confirm**, **Smart Typo Controller & Gibberish Detector**, **Custom In-App QWERTY Keyboard**, and **Dynamic Anagram & Jigsaw** sentence/word builders.
- **Comprehension & Guides:** **Evidence Highlighting & Reading Self-Evaluation**, **Quest Briefing Overlay & Pedagogical Rule Box**, and **Story Dialogue Box & Peeking Mascot Companion**.
- **Pacing & Mastery Feedback:** **Speed Challenge Timer**, **In-Game Hint System & 3-Question Snap Quiz Dialog**, **Mistake Vaults**, **Pause Menu & Victory Flight animations**, and **3-Star Checkpoints & Star Vaults**.

### 3. Real-Time 1v1 PvP Arena & Offline AI Mastery Duels
- **Live Online 1v1 Arena (`5,600+` Questions):** Matchmake with learners globally (with **Ghost Rival** smart fallback if queue times out) or invite friends directly via deep links (`https://vowl.in/duel/:roomCode`).
- **7-Round Competitive Format & 10 Modes:** Features **Word Clash**, **Phrase Duel**, **Sentence Strike**, **Context Blitz**, plus **7 live duel mechanics** (`Word Snap`, `Type Duel`, `Rapid Fire Judge`, `Sentence Build`, `Spot the Error`, `MCQ Classic`, `Speed Spell`; `Voice Duel` planned).
- **Coin Stakes & 5 Arena Ranks:** `30` Coin entry stake (`50` Coins to winner, `10` Coins participation reward) across 5 ranks: **Recruit → Contender → Gladiator → Champion → Legend**.
- **Offline 1v1 Mastery Duels:** **3-Lives Knockout** and **Speed Score AI Duels** per category against adaptive computer opponents (`MasteryDuelBotProfile`) scaled to your level and win streak (`lib/features/mastery_duel/`).

### 4. Daily Words, Personal Word Bank & Discovery Deck
- **Daily Words (`750`-Day Corpus):** **5 free words/day (`10` words/day for Pro)** delivered via offline 3D flashcards with audio and Leitner spaced repetition (`0, 1, 3, 7, 14, 30`-day intervals) at zero server cost.
- **Personal Word Bank:** Save words directly from lessons and filter across **All**, **Today**, **Practice**, and **Mastered** states.
- **Discovery Deck (4 Specialized Workouts):** Switch between **Smart Focus**, **Daily Workout**, **Rapid Recall**, and **Sentence Lab**.

### 5. 58-Language Offline ML Kit Translator & Pro Voice Studio
- **On-Device Translation (`google_mlkit_translation`):** Downloadable language models for **58 languages** with a pack download manager, voice STT/TTS, and one-tap swap for instant offline lookup.
- **6 Free Voice Presets:** Switch freely between **Friendly Teacher**, **Clear Guide (US)**, **British Accent (UK / IELTS)**, **Australian Accent**, **Indian English**, and **Device Default** (`flutter_tts`).
- **Pro Voice Studio & `0.65x` Slow Practice:** Variable speech speed (`0.5x–1.5x`) and dedicated **`0.65x` Slow Practice Mode** for clear phonetic articulation.

### 6. Vowl Nest: 10 Collectible Buddies & Boutique
<div align="center">
  <img src="website/src/assets/mascot/ollie-happy.svg" alt="Ollie" width="72" />
  &nbsp;&nbsp;&nbsp;
  <img src="website/src/assets/mascot/rio-happy.svg" alt="Rio" width="72" />
  &nbsp;&nbsp;&nbsp;
  <img src="website/src/assets/mascot/rex-happy.svg" alt="Rex" width="72" />
  &nbsp;&nbsp;&nbsp;
  <img src="website/src/assets/mascot/pip-happy.svg" alt="Pip" width="72" />
</div>

- **10 Collectible Mascot Buddies:** **Ollie** (Owl), **Sky** (Eagle), **Luna** (Swan), **Rio** (Parrot), **Bram** (Bat), **Bea** (Peacock), **Pip** (Penguin), **Ash** (Wolf), **Rex** (Dragon), and **Star** (Unicorn) — with companion egg hatching, custom nicknames, and **6 emotion states** (`neutral`, `happy`, `closed`, `sad`, `worried`, `thinking`).
- **Boutique Customization:** **14 accessories** across **4 equipment slots** (`head`, `neck`, `aura`, `charm`), unlockable via earned in-game coins.

### 7. Gamification, Weekly Leagues, Trophy Room & Ambassador Program
- **Daily Streaks & Rewards:** **Streak Calendar**, **Streak Shield (Freeze)**, **Streak Repair**, **Daily Mystery Chest**, **Double XP**, **3X Triple-Up Post-Game Rewards**, and push reminders (`sendStreakReminders`).
- **Weekly Skill Leagues:** Competitive podiums, overtake HUD, Last Week Winners Hall, Champion dialog, and hourly server-cached rankings (`updateLeaderboardCache`, `sendWeeklyRankings`).
- **Trophy Room & Learning Reports:** Milestone badges progression (**Bronze Wings → Galactic Grandmaster**) plus a **7-Day Weekly XP Chart**, cross-category mastery overview, and full **Coin Ledger** history.
- **Ambassador Program (`https://vowl.in/invite/:code`):** Share invite links with smart clipboard detection and Monthly Cup tracking — both players earn **`+100 Coins` + `1-Day VIP`** once the invited friend completes **Adventure Level 1**.

### 8. Offline Play Gate, Hybrid Monetization & Anti-Tamper Security
- **Offline Play Gate:** Guaranteed offline quota (**3 free offline levels per 24 hours**, expandable by `+3` via cached rewarded ad, or unlimited with Pro) alongside full Offline Mastery Duels and ML Kit offline models.
- **Hybrid Billing Architecture:**
  - **India (Razorpay):** Server-verified Pro passes — Weekly (`₹49`), Monthly (`₹129`), Yearly (`₹999`) — and Coin Packs: **Starter (`500` Coins, `₹9`)**, **Explorer (`1,200` Coins + `2` Keys, `₹19`)**, and **Master (`4,000` Coins + `8` Keys, `₹29`)**.
  - **Global (Google Play Billing):** Native Play Store subscriptions (`vowl_premium_weekly`, `vowl_premium_monthly`, `vowl_premium_yearly`) and consumable coin SKUs (`vowl_coins_100`, `vowl_coins_500`, `vowl_coins_1000`).
  - **AdMob + UMP:** GDPR UMP consent-compliant rewarded, interstitial, and banner ads.
- **Zero-Trust Security Posture:** **Firebase App Check + Play Integrity**, `safe_device` root/emulator protection, least-privilege `firestore.rules` & `storage.rules`, atomic Cloud Function payment/HMAC verification, and scheduled expiry checks (`checkPremiumExpiry`).

### 9. 18 UI Languages (+ RTL) & 3 Visual Themes
- **18 Localized App Interfaces:** `EN`, `HI`, `ES`, `PT`, `AR (RTL)`, `FR`, `RU`, `ZH`, `KO`, `JA`, `DE`, `ML`, `KN`, `TA`, `TE`, `MR`, `BN`, `GU` with **full RTL layout mirroring for Arabic**.
- **3 Carefully Tuned Themes & Accessibility:** **Light**, **Dark**, and **OLED Midnight** modes (with System sync), responsive scaling (`flutter_screenutil`), plus **Low Animation**, **Reduce Gestures**, sound/haptics toggles, and live cache management.

---

## 🎮 100-Game Curriculum (`20,000` Levels)

Click any skill realm below to view all **100 individual games** (`200` levels each):

<details>
<summary><strong>1. Speaking (10 Games • 2,000 Levels)</strong> — Pronunciation, Dialogue & Spontaneous Speech</summary>

1. Repeat Sentence
2. Speak Missing Word
3. Situation Speaking
4. Scene Description Speaking
5. Yes/No Speaking
6. Speak Synonym
7. Dialogue Roleplay
8. Pronunciation Focus
9. Speak Opposite
10. Daily Expression

</details>

<details>
<summary><strong>2. Listening (10 Games • 2,000 Levels)</strong> — Fast Speech, Tone & Audio Inference</summary>

1. Audio Fill Blanks
2. Audio Multiple Choice
3. Audio Sentence Order
4. Audio True/False
5. Sound Image Match
6. Fast Speech Decoder
7. Emotion Recognition
8. Detail Spotlight
9. Listening Inference
10. Ambient ID

</details>

<details>
<summary><strong>3. Reading (12 Games • 2,400 Levels)</strong> — Comprehension, Skimming & Cloze Mastery</summary>

1. Read & Answer
2. Find Word Meaning
3. True/False Reading
4. Sentence Order Reading
5. Reading Speed Check
6. Guess Title
7. Read & Match
8. Paragraph Summary
9. Reading Inference
10. Reading Conclusion
11. Cloze Test
12. Skimming & Scanning

</details>

<details>
<summary><strong>4. Writing (11 Games • 2,200 Levels)</strong> — Sentence Craft, Emails & Essay Structure</summary>

1. Sentence Builder
2. Complete Sentence
3. Describe Situation Writing
4. Fix the Sentence
5. Short Answer Writing
6. Opinion Writing
7. Daily Journal
8. Summarize Story Writing
9. Writing Email
10. Correction Writing
11. Essay Drafting

</details>

<details>
<summary><strong>5. Grammar (19 Games • 3,800 Levels)</strong> — Syntax, Tenses, Conditionals & Speech</summary>

1. Grammar Quest
2. Sentence Correction
3. Word Reorder
4. Tense Mastery
5. Parts of Speech
6. Subject-Verb Agreement
7. Clause Connector
8. Voice Swap
9. Question Formatter
10. Article Insertion
11. Modifier Placement
12. Modals Selection
13. Preposition Choice
14. Pronoun Resolution
15. Punctuation Mastery
16. Relative Clauses
17. Conditionals
18. Conjunctions
19. Direct/Indirect Speech

</details>

<details>
<summary><strong>6. Vocabulary (12 Games • 2,400 Levels)</strong> — Idioms, Phrasal Verbs & Word Morphology</summary>

1. 3D Flashcards
2. Synonym Search
3. Antonym Search
4. Context Clues
5. Phrasal Verbs
6. Idioms
7. Academic Word
8. Topic Vocab
9. Word Formation
10. Prefix & Suffix
11. Collocations
12. Contextual Usage

</details>

<details>
<summary><strong>7. Accent & Phonology (12 Games • 2,400 Levels)</strong> — Minimal Pairs, Stress & Intonation</summary>

1. Minimal Pairs
2. Intonation Mimic
3. Syllable Stress
4. Word Linking
5. Shadowing Challenge
6. Vowel Distinction
7. Consonant Clarity
8. Pitch Pattern Match
9. Speed Variance
10. Dialect Drill
11. Connected Speech
12. Pitch Modulation

</details>

<details>
<summary><strong>8. Real-Life Roleplay (10 Games • 2,000 Levels)</strong> — Work, Travel, Healthcare & Negotiation</summary>

1. Branching Dialogue
2. Situational Response
3. Job Interview
4. Medical Consult
5. Gourmet Order
6. Travel Desk
7. Conflict Resolver
8. Elevator Pitch
9. Social Spark
10. Emergency Hub

</details>

<details>
<summary><strong>9. Elite Mastery (4 Games • 800 Levels)</strong> — High-Speed Integrative Challenges</summary>

1. Story Builder
2. Idiom Match
3. Speed Spelling
4. Accent Shadowing

</details>

---

## 🌐 Companion Website ([`vowl.in`](https://vowl.in))

The repository includes the production **Astro 5** web platform in [`website/`](website/), hosted on **Firebase Hosting** ([`firebase.json`](firebase.json)) with strict security headers, `cleanUrls: true`, sitemap generation, and Android deep-link routing:

- **Product Landing & Showcase:** Interactive screenshots gallery, 100-game curriculum breakdown, transparent Pro pricing, FAQ, and Google Play links.
- **English Learning Guides ([`/learn`](https://vowl.in/learn)):** Curated study guides aligned with Vowl's speaking, pronunciation, and vocabulary tracks — complete with live reading progress, topic filtering, interactive TOC, and Light/Dark themes.
- **Deep-Link & Auth Web Handlers:** Handles shared Arena room invites (`/duel/:roomCode`), Ambassador referrals (`/invite/:code`), branded password reset/email verification (`/auth-action`), and user support (`/contact`).
- **Legal, SEO & Compliance:** Clean URLs at [`/privacy`](https://vowl.in/privacy), [`/terms`](https://vowl.in/terms), [`/refund`](https://vowl.in/refund), and [`/delete-account`](https://vowl.in/delete-account), backed by Schema.org JSON-LD structured data and `@astrojs/sitemap`.

---

## 🏗 Architecture & Security

Vowl follows **Feature-First Clean Architecture** with `flutter_bloc` state management, `get_it` dependency injection, `dartz` functional error handling, and **zero-trust Firebase enforcement**.

```mermaid
flowchart TB
  subgraph Client["Flutter Mobile Client (Android minSdk 26+)"]
    UI["lib/features/* (24 Feature Modules)"]
    CoreUI["lib/core/presentation (GameScreenMixin, 14 Mechanics, Maps)"]
    BLoC["flutter_bloc + get_it DI"]
    Local["SharedPrefs + Secure Storage + ML Kit Offline Models"]
    UI --> CoreUI --> BLoC --> Local
  end

  subgraph Security["App Integrity & Transport"]
    AppCheck["Firebase App Check (Play Integrity)"]
    SafeDev["safe_device Root/Tamper Check"]
    Client --> SafeDev
    Client --> AppCheck
  end

  subgraph Firebase["Firebase Backend (vowl-acbc5)"]
    Auth["Firebase Auth (Google Sign-In + Email/Password)"]
    FS["Cloud Firestore + firestore.rules + Indexes"]
    ST["Cloud Storage + storage.rules"]
    CF["Cloud Functions v2 (functions/index.js)"]
    Ext["firebase/delete-user-data@0.1.30"]
  end

  subgraph WebAndOps["Payments, Cron & Web Hosting"]
    Billing["createOrder / verifyPayment / verifyCoinPurchase / validateIAPReceipt"]
    Cron["checkPremiumExpiry / updateLeaderboardCache / sendWeeklyRankings / sendStreakReminders / cleanupStaleArenaData"]
    Hosting["Firebase Hosting -> website/dist (vowl.in)"]
  end

  AppCheck --> Auth
  AppCheck --> FS
  AppCheck --> CF
  CF --> Billing
  CF --> Cron
  FS --> Ext
```

### Repository Structure

```text
vowl/
├── .github/workflows/
│   ├── flutter_ci.yml            # Flutter 3.38.7 analyze + modular unit/widget tests
│   └── website_ci.yml            # Astro type-check, build & SEO/bundle checks
├── assets/
│   ├── curriculum/               # Curriculum packs for all 9 skill categories & arena/daily words
│   ├── fonts/                    # Bundled typography
│   ├── icons/ & illustrations/   # Vector & app icons
│   ├── images/                   # Brand assets & splash/store media
│   ├── legal/                    # Canonical offline legal templates
│   ├── sounds/                   # Audio feedback & UI sound effects
│   └── translations/             # 18 UI localization bundles (+ RTL Arabic)
├── functions/
│   └── index.js                  # Cloud Functions v2 (Razorpay, IAP validation, crons, arena cleanup)
├── integration_test/             # End-to-end Flutter integration tests
├── lib/
│   ├── core/
│   │   ├── constants/            # SKUs, theme tokens, remote flags
│   │   ├── data/                 # Repositories, datasources, offline sync & cache
│   │   ├── domain/               # Entities, repository contracts & failures
│   │   ├── error/                # Typed exceptions & failures
│   │   ├── network/              # Connectivity & network guards
│   │   ├── presentation/         # GameScreenMixin, 14 mechanics, Realm maps, Nest, dialogs
│   │   ├── services/             # Audio, TTS, STT, ML Kit, Ads, Billing, Razorpay, Daily Words, FCM
│   │   ├── theme/                # Light, Dark & OLED Midnight ThemeData
│   │   ├── usecases/             # Shared domain use cases
│   │   └── utils/                # RTL helpers, formatters, validators
│   └── features/                 # 24 feature modules:
│       ├── accent/               # Accent & phonology realm
│       ├── arena/                # Real-time 1v1 PvP duels & matchmaking
│       ├── auth/                 # Auth gate, Google Sign-In, guest migration
│       ├── daily_words/          # Daily 10 Words & Word Bank
│       ├── elite_mastery/        # Elite Mastery challenges
│       ├── games/                # Game selector, curriculum hubs & level routing
│       ├── grammar/              # Grammar realm (19 games)
│       ├── home/                 # Dashboard, navigation & quick actions
│       ├── leaderboard/          # Weekly skill leagues & rankings
│       ├── listening/            # Listening realm (10 games)
│       ├── mastery_duel/         # Offline 1v1 Mastery Duels
│       ├── onboarding/           # First-run flow, skill placement & language setup
│       ├── premium/              # Pro Store (Razorpay India + Play Billing) & coin packs
│       ├── profile/              # Stats, Trophy Room & Vowl Nest
│       ├── reading/              # Reading realm (12 games)
│       ├── referral/             # Ambassador invite links (/invite/:code)
│       ├── roleplay/             # Real-Life Roleplay realm (10 games)
│       ├── settings/             # Accents, theme, language (18 UI langs), account deletion
│       ├── social_share/         # Result cards & invite sharing
│       ├── speaking/             # Speaking realm (10 games)
│       ├── splash/               # Animated launch & Remote Config bootstrap
│       ├── translation/          # 58-language offline ML Kit translator
│       ├── vocabulary/           # Vocabulary realm & Discovery Deck
│       └── writing/              # Writing realm (11 games)
├── test/                         # Core, presentation & feature test suites
├── website/                      # Astro 5 + TypeScript web platform (vowl.in)
├── firebase.json                 # Hosting, Firestore, Storage, Functions & delete-user-data extension
├── firestore.rules               # Least-privilege Firestore access control
├── firestore.indexes.json        # Composite query indexes
└── storage.rules                 # Authenticated storage rules
```

---

## 🛠 Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Mobile Framework** | Flutter `3.38+`, Dart `^3.10.7`, `go_router`, `flutter_screenutil`, `flutter_animate` |
| **State & Architecture** | `flutter_bloc`, `equatable`, `dartz`, `get_it` (Feature-First Clean Architecture) |
| **Audio, Speech & ML** | `flutter_tts`, `speech_to_text`, `audioplayers`, `record`, `google_mlkit_translation` (58 offline languages) |
| **Backend & Security** | Firebase Auth, Cloud Firestore, Cloud Functions v2 (Node.js), Storage, App Check, Crashlytics, Analytics, Remote Config, FCM, `safe_device` |
| **Monetization** | `razorpay_flutter` (India passes & coin packs), `in_app_purchase` (Google Play Billing), `google_mobile_ads` + UMP |
| **Companion Website** | Astro `5.7`, TypeScript `5.8`, `@astrojs/sitemap`, Firebase Hosting |

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK** `3.38+` (Dart `3.10+`) & **Android Studio / SDK** (`minSdk 26`)
- **Node.js** `20+` & **npm** (for Cloud Functions and the Astro website)
- **Firebase CLI** (`npm i -g firebase-tools`)

### 1. Run the Flutter App
```bash
# Clone the repository
git clone https://github.com/ansar7787/vowl-app.git
cd vowl-app

# Configure local environment variables
cp .env.template .env
# Fill in your Razorpay public key, AdMob IDs, and Firebase options

# Install Flutter dependencies and verify codegen/assets
flutter pub get

# Run static analysis
flutter analyze

# Launch on a connected Android device or emulator
flutter run
```

> **Note:** Provide `lib/firebase_options.dart`, `android/app/google-services.json`, and release keystore credentials locally (all sensitive secrets are excluded via `.gitignore`).

### 2. Deploy Cloud Functions & Firebase Rules
```bash
cd functions
npm install
cd ..

# Deploy Firestore/Storage rules, indexes, and all Cloud Functions v2
firebase deploy --only firestore,storage,functions
```

Cloud Functions in [`functions/index.js`](functions/index.js) expose:
- **HTTPS Callables:** `createOrder`, `verifyPayment`, `verifyCoinPurchase`, `validateIAPReceipt`
- **Scheduled Jobs:** `checkPremiumExpiry`, `sendWeeklyRankings`, `sendStreakReminders`, `updateLeaderboardCache`, `cleanupStaleArenaData`

### 3. Run the Companion Website (`vowl.in`)
```bash
cd website
npm install
npm run dev      # Local Astro dev server (http://localhost:4321)
npm run build    # Runs tsc --noEmit && astro build -> website/dist
```

---

## 🧪 Testing & CI

Two GitHub Actions workflows run automatically on pushes and pull requests:

| Workflow | File | Checks Executed |
| :--- | :--- | :--- |
| **Flutter CI** | [`.github/workflows/flutter_ci.yml`](.github/workflows/flutter_ci.yml) | `flutter analyze`, Core Data/Domain/Services/Theme/Utils tests, Core Presentation tests, Auth, Games, Arena, and Vocabulary test suites |
| **Website CI** | [`.github/workflows/website_ci.yml`](.github/workflows/website_ci.yml) | Node 22 `npm ci`, TypeScript type checking (`tsc --noEmit`), and production `astro build` |

Run the Flutter suites locally:
```bash
flutter analyze
flutter test test/core/data/ test/core/domain/ test/core/services/ test/core/theme/ test/core/utils/
flutter test test/core/presentation/
flutter test test/features/auth/ test/features/games/ test/features/arena/ test/features/vocabulary/
```

---

## 📜 Legal, Privacy & Support

- **Privacy Policy:** [vowl.in/privacy](https://vowl.in/privacy)
- **Terms of Service:** [vowl.in/terms](https://vowl.in/terms)
- **Refund Policy:** [vowl.in/refund](https://vowl.in/refund)
- **Account Deletion:** [vowl.in/delete-account](https://vowl.in/delete-account) (powered by `firebase/delete-user-data@0.1.30`)
- **Support:** [support.vowl.app@gmail.com](mailto:support.vowl.app@gmail.com)
- **Community:** [YouTube (@VowlEnglishApp)](https://www.youtube.com/@VowlEnglishApp) · [Instagram (@vowl.app)](https://www.instagram.com/vowl.app/) · [Google Play](https://play.google.com/store/apps/details?id=com.vowl.app)

---

<div align="center">

**Built with care in Kerala, India**  
*© 2026 Vowl (com.vowl.app). All rights reserved.*

</div>
