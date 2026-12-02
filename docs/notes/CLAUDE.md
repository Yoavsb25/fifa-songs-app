# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Status

Early-stage iOS app. Phase 1 (quiz loop) implemented. Docs in `/docs/`:
- `PRD.md` — product spec, features, data model
- `ARCHITECTURE.md` — C4 diagrams, component design, phase build order
- `ROADMAP.md` — 5-phase 16-week delivery plan
- `DESIGN.md` — color system, component specs, do/don't rules

## Reference Docs & Specs

Before implementing ANY feature, read the relevant doc(s):
- `docs/ARCHITECTURE.md` — component responsibilities, DI pattern, phase build order
- `docs/DESIGN.md` — color tokens, component states, do/don't rules
- `docs/PRD.md` — feature scope and data model
- `docs/ROADMAP.md` — phase sequence and exit criteria

Approved per-phase design specs live in `docs/superpowers/specs/`. Check for an existing spec before designing or implementing. Current specs:
- `2026-04-22-phase-1-quiz-loop-design.md` — Phase 1 decisions (navigation, distractor algo, tile states)

## Tech Stack

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI (iOS 17+) |
| Language | Swift 5.9+ |
| Architecture | MVVM + `@Observable` |
| Audio | AVFoundation / AVPlayer |
| Local Persistence | SwiftData + UserDefaults |
| Song Data | Bundled `songs.json` (build-time, ~2,000 songs) |
| Subscriptions | StoreKit 2 |
| Backend | Firebase Firestore (read-only daily challenge) |
| Crash Reporting | Firebase Crashlytics |

iOS 17+ is a hard requirement — the architecture relies on `@Observable` (Swift 5.9, iOS 17+) and SwiftData.

## Build & Test

Once the Xcode project exists:
- Build: `xcodebuild build -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17'`
- Test: `xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17'`

## Architecture

### Dependency Injection

`AppEnvironment` is the root DI container created at app startup and injected into all views via SwiftUI `.environment()`. Never pass services as constructor parameters — retrieve from environment.

### Service Layer (Protocols + Implementations)

| Service | Responsibility |
|---------|---------------|
| `SongRepository` | Loads/filters `songs.json`; respects entitlement tier |
| `QuizEngine` | Generates 10-question sessions; distractor selection |
| `AudioService` | Single shared `AVPlayer` state machine; handles stalls/interruptions |
| `EntitlementService` | StoreKit 2 wrapper; enforces free (3 rounds/day) vs premium |
| `DailyChallengeService` | Reads Firestore `dailyChallenges/YYYY-MM-DD` (read-only) |
| `StatsStore` | SwiftData; tracks round count, scores, streaks |

### Entitlement Enforcement

Entitlements are enforced at the **service layer**, not just UI. Free users are blocked in `EntitlementService` regardless of which view calls the service.

Free tier: 3 rounds/day, FIFA 06–16 catalogue only.
Premium ($2.99/mo or $19.99/yr): unlimited rounds, full catalogue.

### Audio Strategy

Preview URLs are embedded in `songs.json` at **build time** (not resolved at runtime). The `AudioService` state machine: `idle → loading → playing → paused → completed/error`. Stall timeout is 5 seconds; all audio errors surface a Skip button (no score/streak penalty).

### Daily Challenge

Firestore document per day keyed by ISO date (`dailyChallenges/2026-04-22`). Client is read-only. If no network and no cache, daily challenge is locked.

### Scoring

100 × min(streak, 5) per correct answer → max 500 points/question.

### Phase 1 Decisions

- `QuizEngine` is a **pure struct** — NOT in `AppEnvironment`. Instantiated by `QuizViewModel` directly.
- `SessionStore` is **local** — owned by `QuizViewModel` as `@State`, discarded on quiz dismiss.
- `WaveformView` uses fake animated bars — no real audio tap.
- Artist name hidden during question — revealed only in `ResultView` after the answer.
- `ResultView` is an overlay over `QuizView`, not a navigation push.
- Answer tile reveal has a 400ms delay before flooding correct/wrong colour.
- Year tile label format: `"FIFA 07"` (two-digit) — never `"2007"`.

### Key Design Tokens

| Role | Hex |
|------|-----|
| Primary (pitch-green) | `#00C853` |
| Background | `#0A0A0A` |
| Surface | `#1C1C1E` |
| Surface elevated | `#2C2C2E` |
| Border | `#3A3A3C` |
| Accent (streak/amber) | `#FFB800` |
| Correct | `#30D158` |
| Wrong | `#FF453A` |
| Text secondary | `#8E8E93` |

## Planned Directory Structure

```
FIFASongsQuiz/
├── App/                    # @main entry + AppEnvironment DI container
├── Features/               # Screen modules (Home, Quiz, Result, DailyChallenge, Catalog, Stats, Paywall)
├── Services/               # Audio, Entitlement, Quiz, DailyChallenge, SongDatabase, Backend
├── Models/                 # Data models
├── Resources/              # songs.json, Assets
├── Utilities/              # Extensions, Constants
└── Tests/
```

## Critical Constraints

- **Trademark:** Do NOT use "FIFA" in the App Store title or app name. App name: Pitch Star.
- **Apple Music coverage:** Preview URL coverage must exceed 70% before launch. Validate early.
- **No server-side song storage:** All songs are bundled at build time in `songs.json`.
