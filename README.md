<div align="center">

<img src="assets/images/appstore/app_store_light.png" alt="Vowl App Icon" width="104" height="104" />

# Vowl — Gamified English Learning, 1v1 PvP Arena & Offline AI Coach

**Master English speaking, listening, reading, writing, grammar, vocabulary, accents, and real-life roleplay through 100 interactive games and 20,000 curriculum levels.**

[![Flutter](https://img.shields.io/badge/Flutter-3.38%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10%2B-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-minSdk%2026%2B%20%7C%20v1.0.7-3DDC84?style=for-the-badge&logo=android&logoColor=black)](https://developer.android.com)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20Functions-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)

[Key Features](#-key-features) •
[100-Game Curriculum](#-100-game-curriculum-20000-levels) •
[Architecture](#-architecture--security) •
[Tech Stack](#-tech-stack) •
[Setup](#-getting-started) •
[Testing & CI](#-testing--ci)

<br />

<img src="assets/images/vowl_logo.webp" alt="Vowl Brand Wordmark" width="260" />

</div>

---

## ✨ Key Features

### 1. 100 Interactive Games Across 9 Skill Realms (`20,000` Levels)
- **9 Distinct Skill Categories** covering **Speaking (10)**, **Listening (10)**, **Reading (12)**, **Writing (11)**, **Grammar (19)**, **Vocabulary (12)**, **Accent & Phonology (12)**, **Real-Life Roleplay (10)**, and **Elite Mastery (4)**.
- **200 structured levels per game** (`100 × 200 = 20,000` total levels), progressing through **Learn → Practice → Mastery** phases with **3-Star level ratings**.
- **Adventure Progression:** S-curve illustrated realm maps featuring **Toll Gate Checkpoints**, **Star Vaults**, **Quest Library Filters**, and a **Quick Resume Hero Card**.

### 2. 14 In-Game Learning Tools & Mechanics
Built on a unified `GameScreenMixin<T>` and `GameBaseLayout` framework for consistent responsiveness and accessibility:
- **Speech & Shadowing:** Live Speech Recognition (`STT Auto-Pass` & `Speak-to-Confirm`) plus **Shadow Playback Compare** (voice recording, waveform visualizer, and native comparison).
- **Typing & Tactile Builders:** **Blind Dictation & Type-to-Confirm**, **Smart Typo Controller & Gibberish Detector**, **Custom In-App QWERTY Keyboard**, and **Dynamic Anagram & Jigsaw** sentence/word builders.
- **Comprehension & Guides:** **Evidence Highlighting & Reading Self-Evaluation**, **Quest Briefing Overlay & Pedagogical Rule Box**, and **Story Dialogue Box & Peeking Mascot Companion**.
- **Pacing & Mastery Feedback:** **Speed Challenge Timer**, **In-Game Hint System & 3-Question Snap Quiz Dialog**, **Mistake Vaults**, **Pause Menu & Victory Flight animations**, and **3-Star Checkpoints & Star Vaults**.

### 3. Real-Time 1v1 PvP Staking Arena
- **Live Online 1v1 Arena (`5,600+` Questions):** Matchmake with learners globally (with **Ghost Rival** smart fallback if queue times out) or invite friends directly via room code deep links (`/duel/:roomCode`).
- **7-Round Competitive Format & 10 Modes:** Features **Word Clash**, **Phrase Duel**, **Sentence Strike**, **Context Blitz**, plus **7 live duel mechanics** (`Word Snap`, `Type Duel`, `Rapid Fire Judge`, `Sentence Build`, `Spot the Error`, `MCQ Classic`, `Speed Spell`; `Voice Duel` planned).
- **Coin Stakes & 5 Arena Ranks:** `30` Coin entry stake (`50` Coins to winner, `10` Coins participation reward) across 5 ranks: **Recruit → Contender → Gladiator → Champion → Legend**.

### 4. Daily Words, Personal Word Bank & Discovery Deck
- **Daily Words (`750`-Day Corpus):** **5 free words/day (`10` words/day for Pro)** delivered via offline 3D flashcards with audio and Leitner spaced repetition (`0, 1, 3, 7, 14, 30`-day intervals) at zero server cost.
- **Personal Word Bank:** Save words directly from lessons and filter across **All**, **Today**, **Practice**, and **Mastered** states.
- **Discovery Deck (4 Specialized Workouts):** Switch between **Smart Focus**, **Daily Workout**, **Rapid Recall**, and **Sentence Lab**.

### 5. 58-Language Offline ML Kit Translator & Pro Voice Studio
- **On-Device Translation (`google_mlkit_translation`):** Downloadable language models for **58 languages** with a pack download manager, voice STT/TTS, and one-tap swap for instant offline lookup.
- **6 Free Voice Presets:** Switch freely between **Friendly Teacher**, **Clear Guide (US)**, **British Accent (UK / IELTS)**, **Australian Accent**, **Indian English**, and **Device Default** (`flutter_tts`).
- **Pro Voice Studio & `0.65x` Slow Practice:** Variable speech speed (`0.5x–1.5x`) and dedicated **`0.65x` Slow Practice Mode** for clear phonetic articulation.

### 6. Vowl Nest: 10 Collectible Buddies & Boutique
- **10 Collectible Mascot Buddies:** **Ollie** (Owl), **Sky** (Eagle), **Luna** (Swan), **Rio** (Parrot), **Bram** (Bat), **Bea** (Peacock), **Pip** (Penguin), **Ash** (Wolf), **Rex** (Dragon), and **Star** (Unicorn) — with companion egg hatching, custom nicknames, and **6 emotion states** (`neutral`, `happy`, `closed`, `sad`, `worried`, `thinking`).
- **Boutique Customization:** **14 accessories** across **4 equipment slots** (`head`, `neck`, `aura`, `charm`), unlockable via earned in-game coins.

### 7. Gamification, Weekly Leagues, Trophy Room & Ambassador Program
- **Daily Streaks & Rewards:** **Streak Calendar**, **Streak Shield (Freeze)**, **Streak Repair**, **Daily Mystery Chest**, **Double XP**, **3X Triple-Up Post-Game Rewards**, and push reminders (`sendStreakReminders`).
- **Weekly Skill Leagues:** Competitive podiums, overtake HUD, Last Week Winners Hall, Champion dialog, and hourly server-cached rankings (`updateLeaderboardCache`, `sendWeeklyRankings`).
- **Trophy Room & Learning Reports:** Milestone badges progression (**Bronze Wings → Galactic Grandmaster**) plus a **7-Day Weekly XP Chart**, cross-category mastery overview, and full **Coin Ledger** history.
- **Ambassador Program (`/invite/:code`):** Share invite links with smart clipboard detection and Monthly Cup tracking — both players earn **`+100 Coins` + `1-Day VIP`** once the invited friend completes **Adventure Level 1**.

### 8. Offline Play Gate, Hybrid Monetization & Anti-Tamper Security
- **Offline Play Gate:** Guaranteed offline quota (**3 free offline levels per 24 hours**, expandable by `+3` via cached rewarded ad, or unlimited with Pro) alongside ML Kit offline models.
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

## 🏗 Architecture & Security

Vowl follows **Feature-First Clean Architecture** with `flutter_bloc` state management, `get_it` dependency injection, `dartz` functional error handling, and **zero-trust Firebase enforcement**.

```mermaid
flowchart TB
  subgraph Client["Flutter Mobile Client (Android minSdk 26+)"]
    UI["lib/features/* (23 Feature Modules)"]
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

  subgraph Firebase["Firebase Backend"]
    Auth["Firebase Auth (Google Sign-In + Email/Password)"]
    FS["Cloud Firestore + firestore.rules + Indexes"]
    ST["Cloud Storage + storage.rules"]
    CF["Cloud Functions v2 (functions/index.js)"]
    Ext["firebase/delete-user-data@0.1.30"]
  end

  subgraph CloudOps["Payments & Scheduled Jobs"]
    Billing["createOrder / verifyPayment / verifyCoinPurchase / validateIAPReceipt"]
    Cron["checkPremiumExpiry / updateLeaderboardCache / sendWeeklyRankings / sendStreakReminders / cleanupStaleArenaData"]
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
│   └── flutter_ci.yml            # Flutter 3.38.7 analyze + modular unit/widget tests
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
│   │   ├── presentation/         # GameScreenMixin, mechanics, Realm maps, Nest, dialogs
│   │   ├── services/             # Audio, TTS, STT, ML Kit, Ads, Billing, Razorpay, Daily Words, FCM
│   │   ├── theme/                # Light, Dark & OLED Midnight ThemeData
│   │   ├── usecases/             # Shared domain use cases
│   │   └── utils/                # RTL helpers, formatters, validators
│   └── features/                 # 23 feature modules:
│       ├── accent/               # Accent & phonology realm
│       ├── arena/                # Real-time 1v1 PvP duels & matchmaking
│       ├── auth/                 # Auth gate, Google Sign-In, profile sync
│       ├── daily_words/          # Daily Words & Personal Word Bank
│       ├── elite_mastery/        # Elite Mastery challenges
│       ├── games/                # Game selector, curriculum hubs & level routing
│       ├── grammar/              # Grammar realm (19 games)
│       ├── home/                 # Dashboard, navigation & quick actions
│       ├── leaderboard/          # Weekly skill leagues & rankings
│       ├── listening/            # Listening realm (10 games)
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
├── firebase.json                 # Firestore, Storage, Functions & delete-user-data extension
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

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK** `3.38+` (Dart `3.10+`) & **Android Studio / SDK** (`minSdk 26`)
- **Node.js** `20+` & **npm** (for Cloud Functions)
- **Firebase CLI** (`npm i -g firebase-tools`)

### 1. Run the Flutter App
```bash
# Clone the portfolio repository
git clone https://github.com/ansar7787/vowl-app.git
cd vowl-app

# Configure local environment variables
cp .env.template .env
# Fill in your Razorpay public key, AdMob IDs, and Firebase options

# Install Flutter dependencies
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

---

## 🧪 Testing & CI

Automated static analysis and modular unit/widget test suites run on every push and pull request via [`.github/workflows/flutter_ci.yml`](.github/workflows/flutter_ci.yml):

```bash
flutter analyze
flutter test test/core/data/ test/core/domain/ test/core/services/ test/core/theme/ test/core/utils/
flutter test test/core/presentation/
flutter test test/features/auth/ test/features/games/ test/features/arena/ test/features/vocabulary/
```

---

<div align="center">

**Built with care in Kerala, India**  
*© 2026 Vowl (`com.vowl.portfolio` Showcase Build). All rights reserved.*

</div>
