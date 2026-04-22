# Phase 0 — Foundation Design Spec

**Status:** Approved  
**Date:** 2026-04-22  
**Author:** Yoav Sborovsky  
**Phase:** 0 (Weeks 1–2)

---

## Goal

Runnable Xcode project with real song data and audio playback working end-to-end.

**Exit criteria:** App plays a random song preview and prints the correct answer (song title + FIFA year) to the console.

---

## Approach

Build the Xcode project scaffold (via xcodegen) and the song data pipeline in parallel. By the end of Phase 0:

1. Run `python3 scripts/enrich_songs.py` → `songs.json` populated with preview URLs
2. Run `xcodegen generate` → `.xcodeproj` created
3. Open in Xcode, build, tap "Play Random Song" → audio plays, answer logged to console

---

## 1. Project Scaffold

**Tool:** xcodegen (`project.yml` checked into git)

| Setting | Value |
|---------|-------|
| Target name | `FIFASongsQuiz` |
| Bundle ID | `com.yoavsborovsky.pitchtunes` |
| iOS deployment target | 17.0 |
| Lifecycle | SwiftUI |
| Swift version | 5.9 |
| SPM dependencies | None (Phase 0) |
| Test target | `FIFASongsQuizTests` |
| Scheme | `FIFASongsQuiz` — build + test on iPhone 16 Simulator |

Working name "Pitch Tunes" (bundle ID) used from day one to avoid FIFA trademark issues in any App Store submission metadata.

**Directory layout:**

```
FIFASongsQuiz/
├── App/
│   ├── FIFASongsQuizApp.swift
│   └── AppEnvironment.swift
├── Features/
│   └── Home/
│       └── HomeView.swift
├── Services/
│   ├── Audio/
│   │   ├── AudioService.swift
│   │   └── AudioServiceProtocol.swift
│   └── SongDatabase/
│       └── SongRepository.swift
├── Models/
│   └── Song.swift
├── Resources/
│   └── songs.json
├── Utilities/
└── Tests/
    └── (empty, wired up for Phase 1)
scripts/
└── enrich_songs.py
project.yml
```

---

## 2. Data Model

### `Song.swift`

```swift
struct Song: Codable, Identifiable {
    let id: String
    let title: String
    let artist: String
    let fifaYears: [Int]
    let previewURL: String?
    let appleMusicID: String?
    let spotifyID: String?
    let era: Era

    enum Era: String, Codable {
        case early, golden, modern
    }
}
```

### Era Mapping

| Era | Editions | Count |
|-----|----------|-------|
| `early` | FIFA 98 – FIFA 05 | ~55 songs |
| `golden` | FIFA 06 – FIFA 16 | ~80 songs |
| `modern` | FIFA 17 – FC 25 | ~65 songs |

Free tier (Phase 3+) will restrict play to `golden` only. No enforcement in Phase 0.

### `songs.json` structure

```json
[
  {
    "id": "blur-song-2-1998",
    "title": "Song 2",
    "artist": "Blur",
    "fifaYears": [1998],
    "previewURL": null,
    "appleMusicID": null,
    "spotifyID": null,
    "era": "early"
  }
]
```

`previewURL` ships as `null` and is populated by `enrich_songs.py`. Songs that remain `null` after enrichment are excluded from the quiz pool at `SongRepository` query time.

Slug format for `id`: `{artist-slug}-{title-slug}-{year}`, lowercase, spaces replaced with hyphens, special characters stripped. On collision (same artist + year), append `-2`, `-3`, etc.

---

## 3. Swift Components

### `AppEnvironment.swift`

```swift
@Observable final class AppEnvironment {
    let songRepository: SongRepository
    let audioService: AudioService

    init() {
        songRepository = SongRepository()
        audioService = AudioService()
    }
}
```

Phase 0 only holds `SongRepository` and `AudioService`. `EntitlementService`, `StatsStore`, and `DailyChallengeService` are added in later phases.

### `SongRepository.swift`

- Decodes `songs.json` at init on a background thread (`Task.detached`)
- Exposes `allSongs: [Song]` (published via `@Observable`)
- `availableSongs(for era: Song.Era) -> [Song]` — returns filtered list (Phase 0: returns all songs regardless of era)
- `randomSong() -> Song?` — returns a random song with a non-nil `previewURL`

### `AudioServiceProtocol.swift`

```swift
protocol AudioServiceProtocol: AnyObject {
    var playbackState: AudioPlaybackState { get }
    func play(url: URL) async
    func pause()
    func stop()
}

enum AudioPlaybackState {
    case idle
    case loading
    case playing
    case paused
    case completed
    case error(AudioError)
}

enum AudioError: Error {
    case noNetwork
    case urlMissing
    case playbackFailed
    case stallTimeout
}
```

### `AudioService.swift`

Full implementation (not a stub) because audio reliability is a core UX risk validated in Phase 0.

- Single shared `AVPlayer` instance, reused across calls by replacing `currentItem`
- Audio session category: `.playback`
- State transitions: `idle → loading → playing → paused → completed → error`
- Stall timeout: 5 seconds via `DispatchWorkItem` → `.error(.stallTimeout)`
- Handles `AVAudioSession.interruptionNotification` (phone calls)
- `@Observable` so `HomeView` can bind to `playbackState` directly

### `HomeView.swift`

Minimal — exists only to prove the pipeline works.

- App name label ("Pitch Tunes") at top
- "Play Random Song" primary button (green `#00C853`)
- Playback state label: Idle / Loading… / Playing / Error
- Current song title + artist shown once playback starts
- On tap: `SongRepository.randomSong()` → `AudioService.play(url:)` → `print("Answer: \(song.title) — FIFA \(song.fifaYears.first!)")`

No answer tiles, scoring, or streak logic — all Phase 1.

---

## 4. Python Enrichment Script (`scripts/enrich_songs.py`)

**Runtime:** Python 3, stdlib only (`urllib`, `json`, `time`). No pip installs.

**Run:** `python3 scripts/enrich_songs.py`

**Behaviour:**

1. Reads `FIFASongsQuiz/Resources/songs.json`
2. For each song where `previewURL` is `null`:
   - Queries iTunes Search API: `https://itunes.apple.com/search?term={artist}+{title}&entity=song&limit=5&media=music`
   - Picks best match: result where lowercased artist name contains the song's artist (or vice versa)
   - Writes `previewURL` and `appleMusicID` back to the entry
   - Sleeps 0.4s between requests (iTunes rate limit safety)
3. Saves enriched `songs.json` in place
4. Prints coverage report: `✓ 142/195 songs have preview URLs (72.8%)`
5. Logs unmatched songs to stdout for manual review

Songs with no match remain `previewURL: null` and are automatically excluded from the quiz pool.

---

## 5. Phase 0 Deliverables Checklist

- [ ] `project.yml` — xcodegen config
- [ ] `FIFASongsQuiz/Resources/songs.json` — 195 songs, metadata complete, `previewURL: null`
- [ ] `scripts/enrich_songs.py` — iTunes lookup + coverage report
- [ ] `Song.swift` — data model
- [ ] `AppEnvironment.swift` — Phase 0 DI container
- [ ] `SongRepository.swift` — JSON decode + `randomSong()`
- [ ] `AudioServiceProtocol.swift` — protocol + state enums
- [ ] `AudioService.swift` — full AVPlayer state machine
- [ ] `HomeView.swift` — play button + state label
- [ ] `FIFASongsQuizApp.swift` — `@main` entry

---

## Out of Scope for Phase 0

Everything not listed above. Specifically: `QuizEngine`, `SessionStore`, `EntitlementService`, `StatsStore`, `DailyChallengeService`, `QuizView`, `ResultView`, `EndOfRoundView`, `PaywallView`, Firebase, StoreKit 2.
