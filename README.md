> **Retired 2026-12-02.** Not launched. The quiz plays songs from 30-second iTunes previews, which Apple's
> terms allow only for promoting song sales, not as game content; and football-game trademarks can't be used
> without permission. A compliant version would play songs through the player's own Apple Music
> subscription (MusicKit) and drop the trademarks. Kept as a portfolio piece; the repo is archived (read-only).

<div align="center">

```
  ██████╗ ██╗████████╗ ██████╗██╗  ██╗    ███████╗████████╗ █████╗ ██████╗
  ██╔══██╗██║╚══██╔══╝██╔════╝██║  ██║    ██╔════╝╚══██╔══╝██╔══██╗██╔══██╗
  ██████╔╝██║   ██║   ██║     ███████║    ███████╗   ██║   ███████║██████╔╝
  ██╔═══╝ ██║   ██║   ██║     ██╔══██║    ╚════██║   ██║   ██╔══██║██╔══██╗
  ██║     ██║   ██║   ╚██████╗██║  ██║    ███████║   ██║   ██║  ██║██║  ██║
  ╚═╝     ╚═╝   ╚═╝    ╚═════╝╚═╝  ╚═╝    ╚══════╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝
```

### *It's 2009. You're in the main menu. That song comes on.*

**Can you name which FIFA it was from?**

<br>

![Swift](https://img.shields.io/badge/Swift-5.9+-F05138?style=flat-square&logo=swift&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-17%2B-000000?style=flat-square&logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0063CD?style=flat-square)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20%40Observable-8A2BE2?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-3A3A3C?style=flat-square)

</div>

---

## The Premise

From FIFA 98 through FIFA 24, EA Sports quietly built one of the most beloved music libraries in gaming history. Basement Jaxx. Franz Ferdinand. The Streets. Kasabian. Athletes performing in sold-out stadiums heard those songs first in a bedroom, on a 32-inch CRT, controller in hand.

**Pitch Star** is a quiz app that lives inside that nostalgia. Hear a 30-second clip. Pick the FIFA year it came from. Get scored. Come back tomorrow.

It's a simple idea. But the emotion it taps into is not simple at all.

---

## How It Works

```
┌─────────────────────────────────┐
│          QUIZ SCREEN            │
│                                 │
│  Q 3/10          🔥 4   1,200   │
│  ─────────────────────────────  │
│                                 │
│         ┌──────────┐            │
│         │  🎵 art  │            │
│         └──────────┘            │
│    ▁▃▅█▇▃▁▄▆█▅▂▁▃▇▅▂▁▃         │
│    ════════════════░░░░  0:14   │
│                                 │
│  ┌──────────┐  ┌──────────┐     │
│  │ FIFA 04  │  │ FIFA 07  │ ←── guess
│  └──────────┘  └──────────┘     │
│  ┌──────────┐  ┌──────────┐     │
│  │ FIFA 11  │  │ FIFA 15  │     │
│  └──────────┘  └──────────┘     │
│                                 │
│         [ Skip ]                │
└─────────────────────────────────┘
           ↓ tap a tile
┌─────────────────────────────────┐
│         RESULT OVERLAY          │
│                                 │
│  ✓  CORRECT                     │
│                                 │
│         ┌──────────┐            │
│         │  🎵 art  │  ← reveals  │
│         └──────────┘            │
│  Franz Ferdinand                │
│  "Do You Want To"               │
│          FIFA 06         +200   │
│                                 │
│         [ Next → ]              │
└─────────────────────────────────┘
```

Ten questions. One score. Streak multiplier up to 5×. Every correct answer reveals the full song, artist, and FIFA year — the educational payoff hidden behind the game.

---

## Features

### Free Tier — The Warm-Up
| Feature | Detail |
|---------|--------|
| Daily Challenge | One curated 10-song round per day, free for all users |
| Quiz Mode | 3 rounds per day |
| Song pool | Golden era only (FIFA 06–16), tracks with a bundled preview URL |
| Scoring | 100 × min(streak, 5) per correct answer |
| Share card | Shareable image of your score after a round (e.g. daily challenge) |

### Premium — Full Kit ($2.99/mo · $19.99/yr)
| Feature | Detail |
|---------|--------|
| Unlimited Rounds | No daily cap |
| Full catalog | All eras with previews: early (98–05), golden (06–16), modern (17–24) — the full bundled set |
| Decade mode | 10-question rounds scoped to one catalogue era (`Song.Era`: early 98–05, golden 06–16, modern 17–24) |
| Catalog Browser | Browse every song ever included, by year |
| Stats Dashboard | Accuracy by era, longest streak, total songs heard |

---

## Tech Stack

| Layer | Choice | Why |
|-------|--------|-----|
| **UI** | SwiftUI (iOS 17+) | `@Observable` + SwiftData are first-class in iOS 17; no UIKit bridge needed |
| **Architecture** | MVVM + `@Observable` | Eliminates `ObservableObject` boilerplate; clean dependency graph |
| **Audio** | AVFoundation / `AVPlayer` | 30s preview streams from URLs in `songs.json` (iTunes/Apple Music catalog); stall handling, interruptions |
| **Persistence** | SwiftData + UserDefaults | SwiftData for structured stats; UserDefaults for lightweight preferences |
| **Song data** | Bundled `songs.json` (800+ tracks) | Quizzes use only entries with a `preview_url`; metadata covers FIFA 98–24-style eras |
| **Subscriptions** | StoreKit 2 | Native Apple receipt validation, no third-party dependency |
| **Daily Challenge** | Firebase Firestore (read-only) | One document per day, keyed by ISO date; client never writes |
| **Crash Reporting** | Firebase Crashlytics | Lightweight, battle-tested |

> **iOS 17 is a hard requirement.** The architecture uses `@Observable` (Swift 5.9) and SwiftData — both require iOS 17. There is no iOS 16 fallback and there won't be one.

---

## Architecture

### App shell

The root scene is a three-tab `TabView` in `MainTabView`: **Home** (daily challenge, random quiz, decade modes, streak summary), **Stats**, and **Catalog** — the last two show a premium gate for free users and the full UI for subscribers. `AppRouter` drives full-screen quiz flow and the paywall sheet. First launch shows `OnboardingView` until dismissed (persisted with `@AppStorage`). `AppDelegate` configures **Firebase** when `GoogleService-Info.plist` is present in the bundle (e.g. Crashlytics).

### The Service Layer

```
AppEnvironment (DI root — injected via .environment())
├── SongRepository      → loads/filters songs.json; respects entitlement tier
├── AudioService        → single shared AVPlayer; state machine (idle→loading→playing→paused→done/error)
├── EntitlementService  → StoreKit 2 wrapper; enforces free vs. premium at SERVICE layer, not UI
├── DailyChallengeService → reads Firestore dailyChallenges/YYYY-MM-DD (read-only)
└── StatsStore          → SwiftData; tracks round count, scores, streaks
```

`QuizEngine` is a **pure struct** — not in `AppEnvironment`. It lives inside `QuizViewModel` and gets discarded when the quiz dismisses. No quiz state bleeds between sessions.

### Entitlement Enforcement

Free tier limits are enforced in `EntitlementService` — **not** in the UI. A view can never bypass the gate by calling a service directly. The paywall is a consequence of hitting the service limit, not a UI trick.

### Audio State Machine

```
idle → loading → playing → paused → completed
                         ↘ error (5s stall timeout → surfaces Skip button, no score penalty)
```

Preview URLs are embedded in `songs.json` at **build time**. Nothing is resolved at runtime — the quiz works fully offline except for the Daily Challenge.

### Scoring Formula

```
points = 100 × min(current_streak, 5)
```

Max 500 points per correct answer. Streak resets to 0 on a wrong answer. Streak badge hides entirely at 0 — a badge of "0 streak" is not a badge worth showing.

---

## Project Structure

```
FIFASongsQuiz/
├── App/
│   ├── FIFASongsQuizApp.swift      # @main, scene, onboarding gate
│   ├── AppEnvironment.swift        # DI root — services injected into the environment
│   ├── AppDelegate.swift            # UIKit bridge — Firebase
│   ├── AppRouter.swift              # Quiz + paywall presentation state
│   └── MainTabView.swift            # Tab bar: Home / Stats / Catalog
│
├── Features/
│   ├── Home/                        # Header, daily challenge, random, decade rows, summary strip
│   ├── Quiz/                        # Player, waveform, answer grid (`QuizViewModel` + `QuizEngine`)
│   ├── Result/                      # Per-question reveal overlay
│   ├── EndOfRound/                  # Final score, share card (`ShareCardView`, `ShareCardRenderer`)
│   ├── Catalog/                     # Year-grouped list (premium)
│   ├── Stats/                        # Streak, accuracy, history (premium)
│   ├── Paywall/                     # StoreKit 2 — products defined in `PitchStar.storekit` for local testing
│   └── Onboarding/                 # First-run copy + permissions tone
│
├── Services/
│   ├── Audio/
│   ├── SongDatabase/              # `SongRepository` — era + entitlement filtering
│   ├── Quiz/                        # `QuizEngine`, `SessionStore`
│   ├── Entitlement/               # `EntitlementService` — rounds/day, StoreKit 2
│   ├── DailyChallenge/            # Firestore read + local cache
│   ├── Stats/                     # SwiftData-backed `StatsStore`
│   └── Backend/                   # Firebase bootstrap
│
├── Models/                         # Song, QuizMode, sessions, `DailyChallenge`, `ShareCardModel`, …
├── Resources/
│   ├── songs.json
│   └── PitchStar.storekit
└── Utilities/                      # `AppColors`, `Constants`, `DateUtils`, `ShareSheet`, haptics

FIFASongsQuizTests/                 # Unit tests (StoreKit, quiz engine, repositories, services)
```

The repo root also has `project.yml` (XcodeGen source for the project), plus `scripts/` for `enrich_songs.py`, `format_songs.py`, and daily-challenge seeding utilities.

---

## Getting Started

### Prerequisites

- Xcode 15.2+
- iOS 17+ simulator or device
- A `GoogleService-Info.plist` in `FIFASongsQuiz/` (Firebase — ask the project owner; not committed to the repo)

### Build

```bash
git clone https://github.com/yoavsborovsky/fifa-songs-app.git
cd fifa-songs-app

# Open in Xcode
open FIFASongsQuiz.xcodeproj

# Or build from terminal
xcodebuild build \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

### Run tests

`FIFASongsQuizTests` runs service and engine unit tests (StoreKit, quiz logic, song loading, entitlements, and related behavior).

```bash
xcodebuild test \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

### Song data

Songs are bundled as `FIFASongsQuiz/Resources/songs.json` (hundreds of tracks with `preview_url`; counts drift as the dataset is edited). To backfill or refresh iTunes preview URLs from title/artist:

```bash
python3 scripts/enrich_songs.py
```

The script uses the **iTunes Search API** (Apple’s catalog) with conservative rate limiting. The project keeps preview coverage high enough for a good quiz experience; treat **~70%** of rows with a `preview_url` as a minimum bar before a release you care about.

---

## Design Language

The app is intentionally dark-first. No light mode. The design brief: *"It should feel like loading up a FIFA menu at midnight in 2009."*

| Role | Hex | Where |
|------|-----|-------|
| Primary — pitch green | `#00C853` | CTA buttons, waveform, correct state |
| Background | `#0A0A0A` | Near-black; heavier than iOS default dark |
| Surface | `#1C1C1E` | Cards, answer tiles |
| Surface elevated | `#2C2C2E` | Modals, selected states |
| Accent — streak amber | `#FFB800` | Streak counter, score reveals, trophy moments |
| Correct | `#30D158` | Answer tile flood (slightly lighter than primary, intentionally distinct) |
| Wrong | `#FF453A` | iOS system red — unmistakable |
| Text secondary | `#8E8E93` | Metadata, captions |

**Answer tile timing:** 400ms pause before flooding correct/wrong color. Never instant. The brief tension is intentional — it's the moment before the referee's whistle.

---

## A Note on Naming

The app cannot be called "FIFA Songs Quiz" on the App Store. FIFA is an EA / FIFA trademark. The App Store name is **Pitch Star**. "FIFA" may appear in descriptive body text only — not in the title, subtitle, or keyword fields.

In-app playback uses 30-second preview URLs from Apple’s catalog (sourced via the iTunes Search API when building the dataset). No full tracks are bundled; streams are not served from a custom backend.

---

## Contributing

This is a solo project. If you spot a data error in `songs.json` — wrong year, missing track, incorrect artist — open an issue with a source link. Wikipedia's FIFA soundtrack pages and the FIFA wiki are common references.

For code changes, read `CLAUDE.md` first so service boundaries, design tokens, and dependency injection stay consistent.

---

<div align="center">

Built by [Yoav Sborovsky](https://github.com/yoavsborovsky) · iOS 17 · Swift 5.9 · SwiftUI

*For everyone who learned about CSS, The Chemical Brothers, and Division Kent from a video game.*

</div>
