<div align="center">

```
  ██████╗ ██╗████████╗ ██████╗██╗  ██╗    ████████╗██╗   ██╗███╗   ██╗███████╗███████╗
  ██╔══██╗██║╚══██╔══╝██╔════╝██║  ██║       ██╔══╝██║   ██║████╗  ██║██╔════╝██╔════╝
  ██████╔╝██║   ██║   ██║     ███████║       ██║   ██║   ██║██╔██╗ ██║█████╗  ███████╗
  ██╔═══╝ ██║   ██║   ██║     ██╔══██║       ██║   ██║   ██║██║╚██╗██║██╔══╝  ╚════██║
  ██║     ██║   ██║   ╚██████╗██║  ██║       ██║   ╚██████╔╝██║ ╚████║███████╗███████║
  ╚═╝     ╚═╝   ╚═╝    ╚═════╝╚═╝  ╚═╝       ╚═╝    ╚═════╝ ╚═╝  ╚═══╝╚══════╝╚══════╝
```

### *It's 2009. You're in the main menu. That song comes on.*

**Can you name which FIFA it was from?**

<br>

![Swift](https://img.shields.io/badge/Swift-5.9+-F05138?style=flat-square&logo=swift&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-17%2B-000000?style=flat-square&logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0063CD?style=flat-square)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20%40Observable-8A2BE2?style=flat-square)
![Status](https://img.shields.io/badge/Status-Phase%204%20%2F%205-00C853?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-3A3A3C?style=flat-square)

</div>

---

## The Premise

From FIFA 98 through FIFA 24, EA Sports quietly built one of the most beloved music libraries in gaming history. Basement Jaxx. Franz Ferdinand. The Streets. Kasabian. Athletes performing in sold-out stadiums heard those songs first in a bedroom, on a 32-inch CRT, controller in hand.

**Pitch Tunes** is a quiz app that lives inside that nostalgia. Hear a 30-second clip. Pick the FIFA year it came from. Get scored. Come back tomorrow.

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
| Song Pool | FIFA 06–FIFA 16 ("the golden era") |
| Scoring | 100 × min(streak, 5) per correct answer |
| Share Card | Shareable result image for the Daily Challenge |

### Premium — Full Kit ($2.99/mo · $19.99/yr)
| Feature | Detail |
|---------|--------|
| Unlimited Rounds | No daily cap |
| Full Catalog | FIFA 98 → FIFA 24 (1,000+ songs) |
| Decade Mode | Filter rounds by era — "2000s only", "early 2010s" |
| Catalog Browser | Browse every song ever included, by year |
| Stats Dashboard | Accuracy by era, longest streak, total songs heard |

---

## Tech Stack

| Layer | Choice | Why |
|-------|--------|-----|
| **UI** | SwiftUI (iOS 17+) | `@Observable` + SwiftData are first-class in iOS 17; no UIKit bridge needed |
| **Architecture** | MVVM + `@Observable` | Eliminates `ObservableObject` boilerplate; clean dependency graph |
| **Audio** | AVFoundation / AVPlayer | 30s Apple Music preview URLs; state machine handles stalls, interruptions |
| **Persistence** | SwiftData + UserDefaults | SwiftData for structured stats; UserDefaults for lightweight preferences |
| **Song Data** | Bundled `songs.json` (~2,000 songs) | Fully offline-capable; no song-serving backend required |
| **Subscriptions** | StoreKit 2 | Native Apple receipt validation, no third-party dependency |
| **Daily Challenge** | Firebase Firestore (read-only) | One document per day, keyed by ISO date; client never writes |
| **Crash Reporting** | Firebase Crashlytics | Lightweight, battle-tested |

> **iOS 17 is a hard requirement.** The architecture uses `@Observable` (Swift 5.9) and SwiftData — both require iOS 17. There is no iOS 16 fallback and there won't be one.

---

## Architecture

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
│   ├── FIFASongsQuizApp.swift      # @main entry point
│   └── AppEnvironment.swift        # Root DI container
│
├── Features/
│   ├── Home/                       # Daily Challenge CTA, streak, play button
│   ├── Quiz/                       # Song player + answer tiles + score strip
│   ├── Result/                     # Between-question overlay (song reveal)
│   ├── EndOfRound/                 # Score summary + share card
│   ├── Catalog/                    # Premium: browse songs by FIFA year
│   ├── Stats/                      # Premium: personal performance dashboard
│   ├── Paywall/                    # Subscription offer sheet
│   └── Onboarding/                 # First-launch walkthrough
│
├── Services/
│   ├── Audio/                      # AVPlayer state machine
│   ├── SongDatabase/               # songs.json loader + filtering
│   ├── Quiz/                       # QuizEngine (pure struct)
│   ├── Entitlement/                # StoreKit 2 wrapper
│   ├── DailyChallenge/             # Firestore read + caching
│   ├── Stats/                      # SwiftData models + store
│   └── Backend/                    # Firebase init
│
├── Models/                         # Song, QuizSession, RoundResult, DailyChallenge
├── Resources/
│   └── songs.json                  # ~2,000 songs bundled at build time
└── Utilities/                      # Extensions, Constants, Haptics
```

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
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### Run Tests

```bash
xcodebuild test \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### Song Data

Songs are bundled as `FIFASongsQuiz/Resources/songs.json`. To enrich or update the dataset:

```bash
# Enrich preview URLs via Apple Music Search API (no auth required)
python3 FIFASongsQuiz/enrich_songs.py
```

The enrichment script hits the Apple Music Search API, matches songs by title + artist, and backfills `preview_url` and `apple_music_id`. Preview URL coverage must exceed **70%** before a production build is valid.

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

## Roadmap

```
Phase 0 — Foundation          ████████████████████  ✅ done
Phase 1 — MVP Quiz Loop       ████████████████████  ✅ done
Phase 2 — Daily Challenge     ████████████████████  ✅ done
Phase 3 — Freemium            ████████████████████  ✅ done
Phase 4 — Premium Features    ████████████░░░░░░░░  ⚠️  in progress
Phase 5 — App Store Launch    ░░░░░░░░░░░░░░░░░░░░  🔜 upcoming
```

**Phase 4 remaining:** Expanding the song database from 200 → 1,000+ entries. Everything else in Phase 4 (Decade Mode, Stats, Catalog browser, full FIFA 98–24 catalog) is shipped.

**Post-launch backlog** (unscheduled, prioritized against user feedback): global leaderboard · difficulty tiers · Spotify integration for premium full playback · "Decade" daily challenges · push notifications for daily challenge.

---

## A Note on Naming

The app cannot be called "FIFA Songs Quiz" on the App Store. FIFA is an EA / FIFA trademark. The working app store name candidates are **Pitch Tunes**, **Goalside FM**, and **Kickoff Sounds**. "FIFA" may appear in descriptive body text only — not in the title, subtitle, or keyword fields.

Similarly, music previews use Apple Music's Search API (30-second clips), which are explicitly licensed for third-party use. No audio is bundled or served from our own servers.

---

## Contributing

This is a solo project in active development. If you spot a data error in `songs.json` — wrong year, missing track, incorrect artist — open an issue with a source link. Wikipedia's FIFA soundtrack pages and the FIFA wiki are the canonical references.

For code contributions: read `CLAUDE.md` before touching anything. The architecture decisions there are intentional and documented.

---

<div align="center">

Built by [Yoav Sborovsky](https://github.com/yoavsborovsky) · iOS 17 · Swift 5.9 · SwiftUI

*For everyone who learned about CSS, The Chemical Brothers, and Division Kent from a video game.*

</div>
