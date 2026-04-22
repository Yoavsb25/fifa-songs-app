# Phase 1 — MVP Quiz Loop Design Spec

**Status:** Approved  
**Date:** 2026-04-22  
**Author:** Yoav Sborovsky  
**Phase:** 1 (Weeks 3–5)

---

## Goal

A fully playable quiz on device. Core loop: hear a 30-second song preview → tap the correct FIFA year tile → see score + streak update → repeat for 10 questions → see round summary.

**Exit criteria:** A full 10-question round plays, scores correctly, streak resets on wrong answer.

---

## Decisions Made

| Decision | Choice | Source |
|----------|--------|--------|
| Navigation into quiz | `fullScreenCover` from HomeView | Brainstorm session |
| Quiz mechanic | Hear song → tap correct FIFA year | PRD + brainstorm |
| Year tile label format | "FIFA 07" (not "2007") | Brainstorm session |
| Distractor algorithm | Year proximity — 3 years with smallest `abs(candidate - correctYear)` | ARCHITECTURE.md §5 |
| QuizEngine design | Pre-generated `QuizSession` (all 10 questions upfront) | ARCHITECTURE.md |
| WaveformView | Fake animated bars (10–12 bars, repeating SwiftUI animation) | Brainstorm session; resolves ARCHITECTURE.md open question |
| Album art | Pitch-green gradient placeholder (no art URL in data model for Phase 1) | Data model |
| ResultView presentation | Overlay over QuizView, not a push | DESIGN.md |
| Song info reveal | Title + artist + FIFA year shown in ResultView after answer | PRD §Quiz Mode |
| Artist name during question | Hidden — not shown until after answer | DESIGN.md Do/Don't |

---

## Out of Scope (Phase 1)

- `EntitlementService` — stubbed as always-allowed; free-tier gating is Phase 3
- `StatsStore` — round recording deferred to Phase 2
- Daily Challenge — Phase 2
- Album art fetching — placeholder used throughout Phase 1
- Share card — Phase 2
- Animated streak badge break — Phase 2 polish

---

## New Files

### Models

| File | Description |
|------|-------------|
| `FIFASongsQuiz/Models/QuizQuestion.swift` | One question: correct song, 4 shuffled year options, correct year |
| `FIFASongsQuiz/Models/QuizSession.swift` | 10 pre-generated questions + start timestamp |
| `FIFASongsQuiz/Models/AnswerResult.swift` | Per-question record: question + selected year + isCorrect computed |

### Services

| File | Description |
|------|-------------|
| `FIFASongsQuiz/Services/Quiz/QuizEngine.swift` | Pure struct — `generateSession(from:count:)`, `distractorYears(for:in:)` |
| `FIFASongsQuiz/Services/Quiz/SessionStore.swift` | `@Observable` — current index, answers, score, streak, `submitAnswer(_:)` |

### Features

| File | Description |
|------|-------------|
| `FIFASongsQuiz/Features/Quiz/QuizView.swift` | Main quiz screen (immersive, no nav bar) |
| `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift` | Owns `SessionStore`, coordinates engine + audio |
| `FIFASongsQuiz/Features/Quiz/Components/AnswerTileView.swift` | Tile state machine + haptics |
| `FIFASongsQuiz/Features/Quiz/Components/AudioPlayerControlView.swift` | Player card: art placeholder + waveform + progress + pill |
| `FIFASongsQuiz/Features/Quiz/Components/WaveformView.swift` | 10–12 fake animated bars |
| `FIFASongsQuiz/Features/Result/ResultView.swift` | Post-answer overlay: song reveal + Next button |
| `FIFASongsQuiz/Features/EndOfRound/EndOfRoundView.swift` | Score summary + Play Again / Home |

### Modified Files

| File | Change |
|------|--------|
| `FIFASongsQuiz/Features/Home/HomeView.swift` | Add Play button + `fullScreenCover` presenting `QuizView` |
| `FIFASongsQuiz/App/AppEnvironment.swift` | No change — `QuizEngine` is a stateless struct, not injected |

### Tests

| File | Description |
|------|-------------|
| `FIFASongsQuizTests/QuizEngineTests.swift` | Session generation, distractor correctness, year proximity |
| `FIFASongsQuizTests/SessionStoreTests.swift` | Scoring, streak, `isComplete`, max score cap |

---

## Architecture

### Navigation Flow

```
HomeView
  ├── "Play" button → sets showQuiz = true
  └── .fullScreenCover(isPresented: $showQuiz)
        └── QuizView (manages questions 1–10)
              ├── [after each answer] ResultView overlay animates in
              │     └── "Next →" or 4s auto-advance → dismisses overlay
              └── [after question 10] EndOfRoundView
                    ├── "Play Again" → new QuizSession, stay in sheet
                    └── "Home" → dismiss sheet → back to HomeView
```

### Service Interaction

```
HomeView.playTapped()
  └── QuizViewModel.startSession()
        ├── QuizEngine.generateSession(songs: repo.allPlayableSongs(), count: 10)
        │     └── for each question: pick song, distractorYears(), shuffle → QuizQuestion
        └── SessionStore.load(session)

QuizView renders SessionStore.currentQuestion
  └── AudioService.play(url: question.song.previewURL!)

AnswerTileView.tapped(year)
  ├── 400ms delay
  ├── tile floods green (#30D158) or red (#FF453A)
  ├── haptic feedback
  ├── SessionStore.submitAnswer(year) → updates score, streak
  └── ResultView overlay animates in
        └── "Next →" or 4s auto-advance
              ├── SessionStore.advance()
              └── if isComplete → show EndOfRoundView
                  else → AudioService.play(url: nextQuestion.previewURL!)
```

---

## Models

### `QuizQuestion`

```swift
struct QuizQuestion {
    let song: Song
    let yearOptions: [Int]   // 4 years, shuffled
    let correctYear: Int     // == song.fifaYears[0]
}
```

### `QuizSession`

```swift
struct QuizSession {
    let questions: [QuizQuestion]  // count == 10
    let startedAt: Date
}
```

### `AnswerResult`

```swift
struct AnswerResult {
    let question: QuizQuestion
    let selectedYear: Int
    var isCorrect: Bool { selectedYear == question.correctYear }
}
```

---

## Service Layer

### `QuizEngine` (pure struct)

```swift
struct QuizEngine {
    func generateSession(from songs: [Song], count: Int = 10) -> QuizSession
    func distractorYears(for correctYear: Int, in pool: [Int]) -> [Int]
}
```

**Distractor algorithm:** collect all distinct years from the song pool, remove `correctYear`, sort by `abs(candidate - correctYear)`, take first 3. Shuffle `[correctYear] + distractors` → `yearOptions`. With 27 distinct years (1998–2025), always yields exactly 3 distractors.

**Degenerate case:** if fewer than 3 distinct distractor years exist (impossible with current catalogue, but guarded), pad with the nearest years outside the pool.

`QuizEngine` is **not** added to `AppEnvironment` — it is a value type with no persistent state, instantiated directly by `QuizViewModel`.

### `SessionStore` (`@Observable`)

```swift
@Observable final class SessionStore {
    private(set) var questions: [QuizQuestion] = []
    private(set) var currentIndex: Int = 0
    private(set) var answers: [AnswerResult] = []
    private(set) var score: Int = 0
    private(set) var streak: Int = 0

    var currentQuestion: QuizQuestion? { questions[safe: currentIndex] }
    var isComplete: Bool { currentIndex >= questions.count }

    func load(_ session: QuizSession)
    func submitAnswer(_ year: Int) -> Bool   // returns isCorrect; updates score + streak
    func advance()                           // currentIndex += 1
    func reset()                             // clears all state; called before load()
}
```

**Scoring:** `score += 100 * min(streak, 5)` applied after streak is incremented. Streak resets to 0 on wrong answer. Max per question: 500 (streak ≥ 5). Streak badge hidden in UI when `streak == 0`.

`SessionStore` is owned by `QuizViewModel` as a local `@State` value, discarded when the quiz sheet is dismissed.

---

## View Layer

### `HomeView` (updated)

Adds `@State private var showQuiz = false`. "Play" primary button sets `showQuiz = true`. `.fullScreenCover(isPresented: $showQuiz) { QuizView() }`. No entitlement check in Phase 1. Before setting `showQuiz = true`, guard that `env.songRepository.allPlayableSongs().count > 0` — if the pool is empty, show a "Not enough songs — run enrich_songs.py" alert instead.

### `QuizView`

- No navigation bar (`.navigationBarHidden(true)`) — fully immersive.
- `@StateObject private var viewModel = QuizViewModel()`
- Layout (top → bottom, 16pt horizontal padding):
  1. **Score/streak strip**: score left (Display weight, white). Streak right (amber `#FFB800`, flame SF symbol + count). Streak hidden when `streak == 0`.
  2. **`AudioPlayerControlView`**: occupies top ~40% of screen.
  3. **2×2 `AnswerTileView` grid**: 8pt gap, full width minus padding.
  4. **"Skip" ghost button**: below grid. Calls `viewModel.skip()` — no score/streak change.
- `.overlay` of `ResultView` when `viewModel.showingResult == true`.
- Audio error state: waveform hidden, "Skip" button made prominent.

### `AudioPlayerControlView`

- 140×140pt placeholder: linear gradient from `#00C853` to `#007A32` (top-left → bottom-right), music note SF Symbol centred in white at 36pt. No album art in Phase 1. Artist name **not shown**.
- `WaveformView` (48pt tall) below placeholder — animating only when `audioService.playbackState == .playing`.
- 3pt progress bar (`#3A3A3C` background, `#00C853` fill). Progress derived from `AVPlayer.currentTime / duration`.
- "30s preview" Small pill label in secondary text.
- 64pt play/pause circle button (`#2C2C2E` bg, SF Symbol `play.fill`/`pause.fill`, primary green tint).

### `WaveformView`

10–12 bars, each `4pt` wide, `#00C853`, randomised heights driven by a repeating SwiftUI animation with staggered phase offsets. Animates when `isPlaying == true`; freezes (uniform mid-height) when paused or idle. Wraps all animations in `UIAccessibility.isReduceMotionEnabled` check — falls back to a static bar at mid-height.

### `AnswerTileView`

States: `default → pressed → revealing → correct | wrong | locked`

- **Default**: `#1C1C1E` bg, `1.5pt #3A3A3C` border, `16pt` radius, min `72pt` height. Label: H3 Semibold "FIFA 07".
- **Pressed**: scale `0.97`, 80% opacity, spring `0.15s`.
- **Revealing** (0–400ms after tap): no change — 400ms hold before flood.
- **Correct**: bg floods to `#30D158`, white text, SF Symbol `checkmark` trailing, `0.2s ease-out`.
- **Wrong**: bg floods to `#FF453A`, white text, SF Symbol `xmark` trailing.
- **Locked** (other tiles after any answer): 50% opacity, `allowsHitTesting(false)`.
- **Haptics**: `UIImpactFeedbackGenerator(.medium)` on tap. `UINotificationFeedbackGenerator(.success)` on correct reveal, `(.error)` on wrong reveal.
- **Accessibility**: `accessibilityLabel = "FIFA \(twoDigitYear), option \(index + 1) of 4"`.

### `ResultView` (overlay)

Animates in over `QuizView` with a slide-up + fade. Shows:
- Correct/wrong banner (green/red).
- Enlarged art placeholder (same gradient, larger).
- Song title: H2.
- Artist: Body — revealed here for the first time.
- FIFA year: Display weight, amber `#FFB800`.
- "Next →" primary button.
- Auto-advances after 4s from the moment the overlay appears, if not tapped. Timer cancelled immediately on tap.

### `EndOfRoundView`

- Score count-up animation: 0 → final score over 1.2s (`withAnimation(.easeOut(duration: 1.2))`).
- "out of 10" secondary label below score.
- "Play Again" primary button → `viewModel.restartSession()`.
- "Home" secondary ghost button → `dismiss()`.
- Stubbed upgrade ghost card at bottom (always visible in Phase 1; will gate on entitlement in Phase 3).

---

## Error Handling

| Scenario | Behaviour |
|----------|-----------|
| `AudioService` → `.error(_)` during question | Waveform hidden. "Skip" button made prominent. Tapping Skip: `advance()` called, no score/streak change. |
| `previewURL` is nil on a question | `QuizEngine` excludes songs with `previewURL == nil` at session generation time — never reaches `QuizView`. |
| Fewer than 10 playable songs | `generateSession` returns available count. `QuizViewModel` disables Play button with "Not enough songs" if count == 0. |
| Tap during 400ms reveal delay | Ignored — tiles locked immediately on first tap. |

---

## Testing

### `QuizEngineTests`

- `generateSession` returns exactly 10 questions.
- No duplicate songs across questions in one session.
- Every `yearOptions` has exactly 4 entries.
- Correct year is always present in `yearOptions`.
- Distractors are the 3 closest years by `abs(candidate - correctYear)`.
- Year options are shuffled (not always in ascending order).

### `SessionStoreTests`

- Initial state: `score == 0`, `streak == 0`, `currentIndex == 0`.
- Correct answer: score increases by `100 * min(streak + 1, 5)`, streak increments.
- Wrong answer: streak resets to 0, score unchanged.
- After 5 consecutive correct answers, each correct answer adds 500 (streak capped at 5).
- `isComplete` is false until 10 `advance()` calls, then true.
- `reset()` clears all state.
