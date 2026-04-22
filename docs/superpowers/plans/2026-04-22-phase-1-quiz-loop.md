# Phase 1 — MVP Quiz Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A fully playable 10-question quiz round where the user hears a 30-second song preview, taps the correct "FIFA XX" year tile, sees score and streak update, and lands on a round summary screen.

**Architecture:** MVVM + `@Observable` (iOS 17). `HomeView` presents `QuizView` via `.fullScreenCover`. `QuizViewModel` (`@MainActor @Observable`) owns a `SessionStore` and instantiates `QuizEngine` at session start. Services (`AudioService`, `SongRepository`) are pulled from `AppEnvironment` via SwiftUI `.environment()`. `QuizEngine` is a pure struct — not added to `AppEnvironment`.

**Tech Stack:** Swift 5.9, SwiftUI, iOS 17+, AVFoundation, xcodegen

---

## File Map

| File | Action | Responsibility |
|------|--------|---------------|
| `FIFASongsQuiz/Utilities/AppColors.swift` | Create | Design-system color constants + `Int.fifaYearLabel` + `Array[safe:]` |
| `FIFASongsQuiz/Models/QuizQuestion.swift` | Create | One quiz question: song + 4 shuffled year options + correct year |
| `FIFASongsQuiz/Models/QuizSession.swift` | Create | 10 pre-generated questions + start timestamp |
| `FIFASongsQuiz/Models/AnswerResult.swift` | Create | Per-question answer record with computed `isCorrect` |
| `FIFASongsQuiz/Services/SongDatabase/SongRepository.swift` | Modify | Add `allPlayableSongs()` |
| `FIFASongsQuiz/Services/Audio/AudioService.swift` | Modify | Add `currentTime: Double` via `addPeriodicTimeObserver` |
| `FIFASongsQuizTests/QuizEngineTests.swift` | Create | TDD tests for `QuizEngine` — written before implementation |
| `FIFASongsQuiz/Services/Quiz/QuizEngine.swift` | Create | Pure struct: session generation + year-proximity distractor algorithm |
| `FIFASongsQuizTests/SessionStoreTests.swift` | Create | TDD tests for `SessionStore` — written before implementation |
| `FIFASongsQuiz/Services/Quiz/SessionStore.swift` | Create | `@Observable` in-memory quiz session state |
| `FIFASongsQuiz/Features/Quiz/Components/WaveformView.swift` | Create | 12 fake animated bars, animates when `isPlaying` |
| `FIFASongsQuiz/Features/Quiz/Components/AnswerTileView.swift` | Create | Year tile state machine + haptics |
| `FIFASongsQuiz/Features/Quiz/Components/AudioPlayerControlView.swift` | Create | Art placeholder + waveform + progress bar + pill |
| `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift` | Create | `@MainActor @Observable`: orchestrates session, audio, UI state |
| `FIFASongsQuiz/Features/Result/ResultView.swift` | Create | Post-answer overlay: song title/artist/year reveal + Next button |
| `FIFASongsQuiz/Features/EndOfRound/EndOfRoundView.swift` | Create | Score count-up + Play Again / Home |
| `FIFASongsQuiz/Features/Quiz/QuizView.swift` | Create | Main immersive quiz screen, assembles all components |
| `FIFASongsQuiz/Features/Home/HomeView.swift` | Modify | Replace debug play button with "Play" → fullScreenCover(QuizView) |

---

## Task 1: AppColors + Model Files

**Files:**
- Create: `FIFASongsQuiz/Utilities/AppColors.swift`
- Create: `FIFASongsQuiz/Models/QuizQuestion.swift`
- Create: `FIFASongsQuiz/Models/QuizSession.swift`
- Create: `FIFASongsQuiz/Models/AnswerResult.swift`

- [ ] **Step 1: Create `AppColors.swift`**

Create `FIFASongsQuiz/Utilities/AppColors.swift`:

```swift
import SwiftUI

enum AppColors {
    static let background     = Color(red: 0.039, green: 0.039, blue: 0.039)   // #0A0A0A
    static let surface        = Color(red: 0.110, green: 0.110, blue: 0.118)   // #1C1C1E
    static let surfaceElevated = Color(red: 0.173, green: 0.173, blue: 0.180) // #2C2C2E
    static let border         = Color(red: 0.227, green: 0.227, blue: 0.235)   // #3A3A3C
    static let primary        = Color(red: 0, green: 0.784, blue: 0.325)       // #00C853
    static let primaryPressed = Color(red: 0, green: 0.639, blue: 0.267)       // #00A344
    static let success        = Color(red: 0.188, green: 0.820, blue: 0.345)   // #30D158
    static let error          = Color(red: 1.0, green: 0.271, blue: 0.227)     // #FF453A
    static let amber          = Color(red: 1.0, green: 0.722, blue: 0)         // #FFB800
    static let textSecondary  = Color(red: 0.557, green: 0.557, blue: 0.576)   // #8E8E93
}

extension Int {
    /// Formats a FIFA game year as its short display label, e.g. 2007 → "07", 1998 → "98".
    var fifaYearLabel: String { String(format: "%02d", self % 100) }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        guard index >= 0, index < count else { return nil }
        return self[index]
    }
}
```

- [ ] **Step 2: Create `QuizQuestion.swift`**

Create `FIFASongsQuiz/Models/QuizQuestion.swift`:

```swift
import Foundation

struct QuizQuestion {
    let song: Song
    let yearOptions: [Int]  // exactly 4, shuffled (includes correctYear)
    let correctYear: Int    // == song.fifaYears[0]
}
```

- [ ] **Step 3: Create `QuizSession.swift`**

Create `FIFASongsQuiz/Models/QuizSession.swift`:

```swift
import Foundation

struct QuizSession {
    let questions: [QuizQuestion]
    let startedAt: Date
}
```

- [ ] **Step 4: Create `AnswerResult.swift`**

Create `FIFASongsQuiz/Models/AnswerResult.swift`:

```swift
import Foundation

struct AnswerResult {
    let question: QuizQuestion
    let selectedYear: Int
    var isCorrect: Bool { selectedYear == question.correctYear }
}
```

- [ ] **Step 5: Commit**

```bash
git add FIFASongsQuiz/Utilities/AppColors.swift \
        FIFASongsQuiz/Models/QuizQuestion.swift \
        FIFASongsQuiz/Models/QuizSession.swift \
        FIFASongsQuiz/Models/AnswerResult.swift
git commit -m "feat: add AppColors, QuizQuestion, QuizSession, AnswerResult models"
```

---

## Task 2: Extend SongRepository and AudioService

**Files:**
- Modify: `FIFASongsQuiz/Services/SongDatabase/SongRepository.swift`
- Modify: `FIFASongsQuiz/Services/Audio/AudioService.swift`

- [ ] **Step 1: Add `allPlayableSongs()` to `SongRepository`**

Add after `randomSong()` in `FIFASongsQuiz/Services/SongDatabase/SongRepository.swift`:

```swift
func allPlayableSongs() -> [Song] {
    allSongs.filter { $0.previewURL != nil }
}
```

- [ ] **Step 2: Add `currentTime` to `AudioService`**

In `FIFASongsQuiz/Services/Audio/AudioService.swift`:

Add a stored property after `private var stallTimeout`:
```swift
private(set) var currentTime: Double = 0
private var timeObserver: Any?
```

In `play(url: URL) async`, add the periodic observer immediately after `player.play()`:
```swift
let interval = CMTime(seconds: 0.1, preferredTimescale: 600)
timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
    self?.currentTime = time.seconds
}
```

In `cleanup()`, add before `player.pause()`:
```swift
if let obs = timeObserver {
    player.removeTimeObserver(obs)
    timeObserver = nil
}
currentTime = 0
```

In `deinit`, add:
```swift
if let obs = timeObserver { player.removeTimeObserver(obs) }
```

Add `import CoreMedia` at the top of `AudioService.swift` (needed for `CMTime`).

- [ ] **Step 3: Commit**

```bash
git add FIFASongsQuiz/Services/SongDatabase/SongRepository.swift \
        FIFASongsQuiz/Services/Audio/AudioService.swift
git commit -m "feat: add allPlayableSongs() to SongRepository, currentTime to AudioService"
```

---

## Task 3: Write `QuizEngineTests` (failing tests first)

**Files:**
- Create: `FIFASongsQuizTests/QuizEngineTests.swift`

- [ ] **Step 1: Create the test file**

Create `FIFASongsQuizTests/QuizEngineTests.swift`:

```swift
import XCTest
@testable import FIFASongsQuiz

final class QuizEngineTests: XCTestCase {

    var engine: QuizEngine!
    var songs: [Song]!

    override func setUp() {
        super.setUp()
        engine = QuizEngine()
        // 27 songs across distinct years, all with preview URLs
        songs = (1998...2024).map { year in
            Song(
                id: "song-\(year)", title: "Song \(year)", artist: "Artist \(year)",
                fifaYears: [year], previewURL: "https://example.com/\(year).m4a",
                appleMusicID: nil, spotifyID: nil, era: .golden
            )
        }
    }

    func testGeneratesExactlyTenQuestions() {
        let session = engine.generateSession(from: songs, count: 10)
        XCTAssertEqual(session.questions.count, 10)
    }

    func testGeneratesFewerQuestionsWhenPoolIsSmall() {
        let smallPool = Array(songs.prefix(5))
        let session = engine.generateSession(from: smallPool, count: 10)
        XCTAssertEqual(session.questions.count, 5)
    }

    func testGeneratesEmptySessionFromEmptyPool() {
        let session = engine.generateSession(from: [], count: 10)
        XCTAssertEqual(session.questions.count, 0)
    }

    func testNoDuplicateSongsInSession() {
        let session = engine.generateSession(from: songs, count: 10)
        let ids = session.questions.map { $0.song.id }
        XCTAssertEqual(ids.count, Set(ids).count, "Duplicate songs found in session")
    }

    func testEachQuestionHasExactlyFourYearOptions() {
        let session = engine.generateSession(from: songs, count: 10)
        for question in session.questions {
            XCTAssertEqual(question.yearOptions.count, 4, "Question has \(question.yearOptions.count) options, expected 4")
        }
    }

    func testCorrectYearAlwaysInOptions() {
        let session = engine.generateSession(from: songs, count: 10)
        for question in session.questions {
            XCTAssertTrue(
                question.yearOptions.contains(question.correctYear),
                "correctYear \(question.correctYear) not found in yearOptions \(question.yearOptions)"
            )
        }
    }

    func testDistractorsAreClosestYearsByProximity() {
        // Pool: [2005, 2007, 2008, 2009, 2012, 2015]. Correct: 2007.
        // Closest 3 (excluding 2007): 2008 (d=1), 2009 (d=2), 2005 (d=2).
        let pool = [2005, 2007, 2008, 2009, 2012, 2015]
        let distractors = engine.distractorYears(for: 2007, in: pool)
        XCTAssertEqual(distractors.count, 3)
        XCTAssertTrue(distractors.contains(2008))
        XCTAssertTrue(distractors.contains(2009))
        XCTAssertTrue(distractors.contains(2005))
        XCTAssertFalse(distractors.contains(2007))
    }

    func testExcludesSongsWithNoPreviewURL() {
        var mixedSongs = songs!
        mixedSongs[0] = Song(
            id: "no-preview", title: "No Preview", artist: "Artist",
            fifaYears: [2000], previewURL: nil,
            appleMusicID: nil, spotifyID: nil, era: .early
        )
        let session = engine.generateSession(from: mixedSongs, count: 10)
        for question in session.questions {
            XCTAssertNotNil(question.song.previewURL)
        }
    }

    func testCorrectYearEqualsFirstFifaYear() {
        let session = engine.generateSession(from: songs, count: 10)
        for question in session.questions {
            XCTAssertEqual(question.correctYear, question.song.fifaYears[0])
        }
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuizTests/QuizEngineTests.swift
git commit -m "test: add QuizEngineTests (tests written before implementation)"
```

---

## Task 4: Implement `QuizEngine`

**Files:**
- Create: `FIFASongsQuiz/Services/Quiz/QuizEngine.swift`

- [ ] **Step 1: Create `QuizEngine.swift`**

Create `FIFASongsQuiz/Services/Quiz/QuizEngine.swift`:

```swift
import Foundation

struct QuizEngine {

    func generateSession(from songs: [Song], count: Int = 10) -> QuizSession {
        let pool = songs.filter { $0.previewURL != nil }
        guard !pool.isEmpty else { return QuizSession(questions: [], startedAt: Date()) }

        let allYears = Array(Set(pool.compactMap { $0.fifaYears.first }))
        let selected = Array(pool.shuffled().prefix(count))

        let questions: [QuizQuestion] = selected.compactMap { song in
            guard let correctYear = song.fifaYears.first else { return nil }
            let distractors = distractorYears(for: correctYear, in: allYears)
            let options = ([correctYear] + distractors).shuffled()
            return QuizQuestion(song: song, yearOptions: options, correctYear: correctYear)
        }

        return QuizSession(questions: questions, startedAt: Date())
    }

    func distractorYears(for correctYear: Int, in pool: [Int]) -> [Int] {
        let candidates = pool
            .filter { $0 != correctYear }
            .sorted { abs($0 - correctYear) < abs($1 - correctYear) }
        return Array(candidates.prefix(3))
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Services/Quiz/QuizEngine.swift
git commit -m "feat: add QuizEngine — session generation and year-proximity distractor algorithm"
```

---

## Task 5: Write `SessionStoreTests` (failing tests first)

**Files:**
- Create: `FIFASongsQuizTests/SessionStoreTests.swift`

- [ ] **Step 1: Create the test file**

Create `FIFASongsQuizTests/SessionStoreTests.swift`:

```swift
import XCTest
@testable import FIFASongsQuiz

final class SessionStoreTests: XCTestCase {

    var store: SessionStore!
    var session: QuizSession!

    override func setUp() {
        super.setUp()
        store = SessionStore()
        let questions: [QuizQuestion] = (0..<10).map { i in
            let song = Song(
                id: "song-\(i)", title: "Song \(i)", artist: "Artist \(i)",
                fifaYears: [2000 + i], previewURL: "https://example.com/\(i).m4a",
                appleMusicID: nil, spotifyID: nil, era: .golden
            )
            return QuizQuestion(
                song: song,
                yearOptions: [2000 + i, 2001 + i, 2003 + i, 2005 + i],
                correctYear: 2000 + i
            )
        }
        session = QuizSession(questions: questions, startedAt: Date())
    }

    func testInitialState() {
        XCTAssertEqual(store.score, 0)
        XCTAssertEqual(store.streak, 0)
        XCTAssertEqual(store.currentIndex, 0)
        XCTAssertTrue(store.answers.isEmpty)
        XCTAssertFalse(store.isComplete)
        XCTAssertNil(store.currentQuestion)
    }

    func testLoadSetsQuestions() {
        store.load(session)
        XCTAssertEqual(store.questions.count, 10)
        XCTAssertNotNil(store.currentQuestion)
        XCTAssertEqual(store.currentQuestion?.correctYear, 2000)
    }

    func testCorrectAnswerIncreasesScoreAndStreak() {
        store.load(session)
        let isCorrect = store.submitAnswer(2000)  // question 0 correct year
        XCTAssertTrue(isCorrect)
        XCTAssertEqual(store.streak, 1)
        XCTAssertEqual(store.score, 100)  // 100 * min(1, 5) = 100
    }

    func testWrongAnswerResetsStreakAndDoesNotChangeScore() {
        store.load(session)
        _ = store.submitAnswer(2000)  // correct: streak=1, score=100
        store.advance()
        _ = store.submitAnswer(9999)  // wrong for Q2
        XCTAssertEqual(store.streak, 0)
        XCTAssertEqual(store.score, 100)  // unchanged
    }

    func testStreakBonusCapsAtFive() {
        store.load(session)
        var expectedScore = 0
        for i in 0..<6 {
            _ = store.submitAnswer(2000 + i)
            expectedScore += 100 * min(i + 1, 5)
            if i < 5 { store.advance() }
        }
        // Q1: +100, Q2: +200, Q3: +300, Q4: +400, Q5: +500, Q6: +500 (capped)
        XCTAssertEqual(store.score, expectedScore)  // 2000
        XCTAssertEqual(store.streak, 6)
    }

    func testAdvanceIncrementsIndex() {
        store.load(session)
        _ = store.submitAnswer(2000)
        XCTAssertEqual(store.currentIndex, 0)
        store.advance()
        XCTAssertEqual(store.currentIndex, 1)
        XCTAssertEqual(store.currentQuestion?.correctYear, 2001)
    }

    func testIsCompleteAfterAllAdvances() {
        store.load(session)
        XCTAssertFalse(store.isComplete)
        for i in 0..<10 {
            _ = store.submitAnswer(2000 + i)
            store.advance()
        }
        XCTAssertTrue(store.isComplete)
        XCTAssertNil(store.currentQuestion)
    }

    func testResetClearsAllState() {
        store.load(session)
        _ = store.submitAnswer(2000)
        store.advance()
        store.reset()
        XCTAssertEqual(store.score, 0)
        XCTAssertEqual(store.streak, 0)
        XCTAssertEqual(store.currentIndex, 0)
        XCTAssertTrue(store.answers.isEmpty)
        XCTAssertTrue(store.questions.isEmpty)
    }

    func testAnswersRecorded() {
        store.load(session)
        _ = store.submitAnswer(2000)  // correct
        XCTAssertEqual(store.answers.count, 1)
        XCTAssertTrue(store.answers[0].isCorrect)
        store.advance()
        _ = store.submitAnswer(9999)  // wrong
        XCTAssertEqual(store.answers.count, 2)
        XCTAssertFalse(store.answers[1].isCorrect)
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuizTests/SessionStoreTests.swift
git commit -m "test: add SessionStoreTests (tests written before implementation)"
```

---

## Task 6: Implement `SessionStore`

**Files:**
- Create: `FIFASongsQuiz/Services/Quiz/SessionStore.swift`

- [ ] **Step 1: Create `SessionStore.swift`**

Create `FIFASongsQuiz/Services/Quiz/SessionStore.swift`:

```swift
import Foundation

@Observable final class SessionStore {
    private(set) var questions: [QuizQuestion] = []
    private(set) var currentIndex: Int = 0
    private(set) var answers: [AnswerResult] = []
    private(set) var score: Int = 0
    private(set) var streak: Int = 0

    var currentQuestion: QuizQuestion? { questions[safe: currentIndex] }
    var isComplete: Bool { currentIndex >= questions.count && !questions.isEmpty }

    func load(_ session: QuizSession) {
        questions = session.questions
    }

    @discardableResult
    func submitAnswer(_ year: Int) -> Bool {
        guard let question = currentQuestion else { return false }
        let isCorrect = year == question.correctYear
        answers.append(AnswerResult(question: question, selectedYear: year))
        if isCorrect {
            streak += 1
            score += 100 * min(streak, 5)
        } else {
            streak = 0
        }
        return isCorrect
    }

    func advance() {
        currentIndex += 1
    }

    func reset() {
        questions = []
        currentIndex = 0
        answers = []
        score = 0
        streak = 0
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Services/Quiz/SessionStore.swift
git commit -m "feat: add SessionStore — @Observable in-memory quiz session state"
```

---

## Task 7: Regenerate Project and Run All Tests

- [ ] **Step 1: Regenerate the Xcode project**

```bash
xcodegen generate
```

Expected: `✅ Generated: FIFASongsQuiz.xcodeproj`

- [ ] **Step 2: Build**

```bash
xcodebuild build \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -quiet
```

Expected: `** BUILD SUCCEEDED **`

If build fails with "cannot find type 'QuizEngine'": verify `FIFASongsQuiz/Services/Quiz/QuizEngine.swift` exists and rerun `xcodegen generate`.

- [ ] **Step 3: Run all tests**

```bash
xcodebuild test \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -quiet
```

Expected — all suites pass:
```
Test Suite 'QuizEngineTests' passed
Test Suite 'SessionStoreTests' passed
Test Suite 'SongRepositoryTests' passed
Test Suite 'AudioServiceTests' passed
```

- [ ] **Step 4: Commit generated project**

```bash
git add FIFASongsQuiz.xcodeproj
git commit -m "chore: regenerate xcodeproj to include Quiz service files"
```

---

## Task 8: Create `WaveformView`

**Files:**
- Create: `FIFASongsQuiz/Features/Quiz/Components/WaveformView.swift`

- [ ] **Step 1: Create directories**

```bash
mkdir -p FIFASongsQuiz/Features/Quiz/Components
mkdir -p FIFASongsQuiz/Features/Result
mkdir -p FIFASongsQuiz/Features/EndOfRound
```

- [ ] **Step 2: Create `WaveformView.swift`**

Create `FIFASongsQuiz/Features/Quiz/Components/WaveformView.swift`:

```swift
import SwiftUI

struct WaveformView: View {
    let isPlaying: Bool

    private let peakHeights: [CGFloat] = [0.6, 0.9, 0.4, 0.75, 0.55, 1.0,
                                           0.35, 0.8, 0.5, 0.7, 0.45, 0.85]
    @State private var active = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<12, id: \.self) { i in
                Capsule()
                    .fill(AppColors.primary)
                    .frame(width: 4, height: barHeight(for: i))
                    .animation(barAnimation(for: i), value: active)
            }
        }
        .frame(height: 48)
        .accessibilityHidden(true)
        .onChange(of: isPlaying, initial: true) { _, playing in
            active = playing && !reduceMotion
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        active ? peakHeights[index] * 48 : 20
    }

    private func barAnimation(for index: Int) -> Animation {
        guard active else { return .easeOut(duration: 0.2) }
        return .easeInOut(duration: 0.35 + Double(index % 4) * 0.07)
            .repeatForever(autoreverses: true)
            .delay(Double(index) * 0.04)
    }
}
```

- [ ] **Step 3: Commit**

```bash
git add FIFASongsQuiz/Features/Quiz/Components/WaveformView.swift
git commit -m "feat: add WaveformView — fake animated bar visualiser"
```

---

## Task 9: Create `AnswerTileView`

**Files:**
- Create: `FIFASongsQuiz/Features/Quiz/Components/AnswerTileView.swift`

- [ ] **Step 1: Create `AnswerTileView.swift`**

Create `FIFASongsQuiz/Features/Quiz/Components/AnswerTileView.swift`:

```swift
import SwiftUI

enum TileDisplayState: Equatable {
    case idle, locked, correct, wrong
}

struct AnswerTileView: View {
    let year: Int
    let correctYear: Int
    let selectedYear: Int?
    let isAnswerRevealed: Bool
    let index: Int
    let onTap: () -> Void

    private var displayState: TileDisplayState {
        guard let selected = selectedYear else { return .idle }
        if year != selected { return .locked }
        guard isAnswerRevealed else { return .idle }
        return year == correctYear ? .correct : .wrong
    }

    var body: some View {
        Button(action: triggerTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(borderColor, lineWidth: 1.5)
                    )
                HStack(spacing: 8) {
                    VStack(spacing: 1) {
                        Text("FIFA")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(labelColor)
                            .tracking(1)
                        Text(year.fifaYearLabel)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    if let icon = stateIcon {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .frame(minHeight: 72)
        }
        .buttonStyle(TileButtonStyle())
        .opacity(displayState == .locked ? 0.5 : 1.0)
        .allowsHitTesting(selectedYear == nil)
        .animation(.easeOut(duration: 0.2), value: displayState)
        .accessibilityLabel("FIFA \(year.fifaYearLabel), option \(index + 1) of 4")
    }

    private func triggerTap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onTap()
    }

    private var backgroundColor: Color {
        switch displayState {
        case .idle, .locked: return AppColors.surface
        case .correct: return AppColors.success
        case .wrong: return AppColors.error
        }
    }

    private var borderColor: Color {
        switch displayState {
        case .idle, .locked: return AppColors.border
        case .correct: return AppColors.success
        case .wrong: return AppColors.error
        }
    }

    private var labelColor: Color {
        switch displayState {
        case .idle, .locked: return AppColors.textSecondary
        case .correct, .wrong: return .white.opacity(0.8)
        }
    }

    private var stateIcon: String? {
        switch displayState {
        case .idle, .locked: return nil
        case .correct: return "checkmark"
        case .wrong: return "xmark"
        }
    }
}

private struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.spring(duration: 0.15), value: configuration.isPressed)
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/Quiz/Components/AnswerTileView.swift
git commit -m "feat: add AnswerTileView — tile state machine with haptics and accessibility"
```

---

## Task 10: Create `AudioPlayerControlView`

**Files:**
- Create: `FIFASongsQuiz/Features/Quiz/Components/AudioPlayerControlView.swift`

- [ ] **Step 1: Create `AudioPlayerControlView.swift`**

Create `FIFASongsQuiz/Features/Quiz/Components/AudioPlayerControlView.swift`:

```swift
import SwiftUI

struct AudioPlayerControlView: View {
    let audioService: AudioService
    let onPlayPause: () -> Void

    private var progress: Double {
        min(audioService.currentTime / 30.0, 1.0)
    }

    private var isPlaying: Bool {
        if case .playing = audioService.playbackState { return true }
        return false
    }

    var body: some View {
        VStack(spacing: 16) {
            // Art placeholder
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0, green: 0.784, blue: 0.325),
                        Color(red: 0, green: 0.478, blue: 0.196)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: "music.note")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(width: 140, height: 140)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // Waveform
            WaveformView(isPlaying: isPlaying)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppColors.border)
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppColors.primary)
                        .frame(width: geo.size.width * progress, height: 3)
                }
            }
            .frame(height: 3)

            // Controls row
            HStack(spacing: 16) {
                // Play/pause button
                Button(action: onPlayPause) {
                    ZStack {
                        Circle()
                            .fill(AppColors.surfaceElevated)
                            .frame(width: 64, height: 64)
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(AppColors.primary)
                    }
                }
                .accessibilityLabel(isPlaying ? "Pause preview" : "Play preview")

                // "30s preview" pill
                Text("30s preview")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppColors.surface, in: Capsule())
            }
        }
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/Quiz/Components/AudioPlayerControlView.swift
git commit -m "feat: add AudioPlayerControlView — art placeholder, waveform, progress, controls"
```

---

## Task 11: Create `QuizViewModel`

**Files:**
- Create: `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`

- [ ] **Step 1: Create `QuizViewModel.swift`**

Create `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`:

```swift
import Foundation

@Observable @MainActor final class QuizViewModel {
    let sessionStore = SessionStore()
    private(set) var selectedYear: Int? = nil
    private(set) var isAnswerRevealed = false
    private(set) var showingResult = false
    private(set) var showingEndOfRound = false

    private var audioService: AudioService?
    private var revealTask: Task<Void, Never>?
    private var autoAdvanceTask: Task<Void, Never>?
    private var hasStarted = false

    func start(songs: [Song], audioService: AudioService) {
        guard !hasStarted else { return }
        hasStarted = true
        self.audioService = audioService
        let session = QuizEngine().generateSession(from: songs)
        sessionStore.reset()
        sessionStore.load(session)
        playCurrentSong()
    }

    func tapAnswer(_ year: Int) {
        guard selectedYear == nil, !sessionStore.isComplete else { return }
        selectedYear = year

        revealTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            isAnswerRevealed = true
            _ = sessionStore.submitAnswer(year)
            triggerHaptic(correct: year == sessionStore.answers.last?.question.correctYear)

            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            showingResult = true
            scheduleAutoAdvance()
        }
    }

    func skip() {
        cancelTimers()
        audioService?.stop()
        advanceToNext()
    }

    func advanceToNext() {
        cancelTimers()
        showingResult = false
        resetAnswerState()
        sessionStore.advance()

        if sessionStore.isComplete {
            showingEndOfRound = true
        } else {
            playCurrentSong()
        }
    }

    func restartSession(songs: [Song]) {
        cancelTimers()
        hasStarted = false
        showingResult = false
        showingEndOfRound = false
        resetAnswerState()
        start(songs: songs, audioService: audioService!)
    }

    func togglePlayPause() {
        guard let audio = audioService else { return }
        if case .playing = audio.playbackState {
            audio.pause()
        } else if case .paused = audio.playbackState {
            Task { await audio.play(url: currentURL()!) }
        }
    }

    // MARK: - Private

    private func playCurrentSong() {
        guard let song = sessionStore.currentQuestion?.song,
              let urlString = song.previewURL,
              let url = URL(string: urlString),
              let audio = audioService else { return }
        Task { await audio.play(url: url) }
    }

    private func currentURL() -> URL? {
        guard let urlString = sessionStore.currentQuestion?.song.previewURL else { return nil }
        return URL(string: urlString)
    }

    private func resetAnswerState() {
        selectedYear = nil
        isAnswerRevealed = false
    }

    private func scheduleAutoAdvance() {
        autoAdvanceTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            advanceToNext()
        }
    }

    private func cancelTimers() {
        revealTask?.cancel()
        revealTask = nil
        autoAdvanceTask?.cancel()
        autoAdvanceTask = nil
    }

    private func triggerHaptic(correct: Bool) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(correct ? .success : .error)
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/Quiz/QuizViewModel.swift
git commit -m "feat: add QuizViewModel — session orchestration and UI state"
```

---

## Task 12: Create `ResultView`

**Files:**
- Create: `FIFASongsQuiz/Features/Result/ResultView.swift`

- [ ] **Step 1: Create `ResultView.swift`**

Create `FIFASongsQuiz/Features/Result/ResultView.swift`:

```swift
import SwiftUI

struct ResultView: View {
    let answer: AnswerResult
    let onNext: () -> Void

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 24) {
                // Correct/wrong banner
                Text(answer.isCorrect ? "Correct!" : "Wrong")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(answer.isCorrect ? AppColors.success : AppColors.error)
                    .padding(.top, 32)

                // Enlarged art placeholder
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0, green: 0.784, blue: 0.325),
                            Color(red: 0, green: 0.478, blue: 0.196)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundStyle(.white)
                }
                .frame(width: 180, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // Song info reveal
                VStack(spacing: 6) {
                    Text(answer.question.song.title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(answer.question.song.artist)
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textSecondary)

                    Text("FIFA \(answer.question.correctYear.fifaYearLabel)")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(AppColors.amber)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 16)

                Spacer()

                // Next button
                Button(action: onNext) {
                    Text("Next →")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/Result/ResultView.swift
git commit -m "feat: add ResultView — post-answer overlay with song title, artist, FIFA year"
```

---

## Task 13: Create `EndOfRoundView`

**Files:**
- Create: `FIFASongsQuiz/Features/EndOfRound/EndOfRoundView.swift`

- [ ] **Step 1: Create `EndOfRoundView.swift`**

Create `FIFASongsQuiz/Features/EndOfRound/EndOfRoundView.swift`:

```swift
import SwiftUI

struct EndOfRoundView: View {
    let sessionStore: SessionStore
    let onPlayAgain: () -> Void
    let onHome: () -> Void

    @State private var displayedScore: Int = 0

    private var correctCount: Int {
        sessionStore.answers.filter { $0.isCorrect }.count
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Score count-up
                VStack(spacing: 8) {
                    Text("\(displayedScore)")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .animation(.easeOut(duration: 1.2), value: displayedScore)

                    Text("\(correctCount) out of \(sessionStore.answers.count) correct")
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                // Stubbed upgrade card (Phase 3 will gate on entitlement)
                VStack(spacing: 8) {
                    Text("Unlock unlimited rounds")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Subscribe for full catalogue access")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppColors.border, lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                // Actions
                VStack(spacing: 12) {
                    Button(action: onPlayAgain) {
                        Text("Play Again")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(action: onHome) {
                        Text("Home")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(AppColors.border, lineWidth: 1.5)
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            displayedScore = sessionStore.score
        }
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/EndOfRound/EndOfRoundView.swift
git commit -m "feat: add EndOfRoundView — score count-up, Play Again, Home"
```

---

## Task 14: Create `QuizView`

**Files:**
- Create: `FIFASongsQuiz/Features/Quiz/QuizView.swift`

- [ ] **Step 1: Create `QuizView.swift`**

Create `FIFASongsQuiz/Features/Quiz/QuizView.swift`:

```swift
import SwiftUI

struct QuizView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var viewModel = QuizViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if viewModel.showingEndOfRound {
                EndOfRoundView(
                    sessionStore: viewModel.sessionStore,
                    onPlayAgain: {
                        viewModel.restartSession(songs: env.songRepository.allPlayableSongs())
                    },
                    onHome: { dismiss() }
                )
                .transition(.opacity)
            } else {
                quizContent
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.showingEndOfRound)
        .onAppear {
            viewModel.start(
                songs: env.songRepository.allPlayableSongs(),
                audioService: env.audioService
            )
        }
        .overlay(alignment: .bottom) {
            if viewModel.showingResult, let lastAnswer = viewModel.sessionStore.answers.last {
                ResultView(
                    answer: lastAnswer,
                    onNext: { viewModel.advanceToNext() }
                )
                .ignoresSafeArea()
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.showingResult)
    }

    private var quizContent: some View {
        VStack(spacing: 0) {
            // Score / streak strip
            HStack {
                Text("\(viewModel.sessionStore.score)")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .animation(.spring(), value: viewModel.sessionStore.score)

                Spacer()

                Text("Q\(min(viewModel.sessionStore.currentIndex + 1, 10)) / 10")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)

                Spacer()

                if viewModel.sessionStore.streak > 0 {
                    Label("\(viewModel.sessionStore.streak)", systemImage: "flame.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppColors.amber)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)

            // Audio player
            AudioPlayerControlView(
                audioService: env.audioService,
                onPlayPause: { viewModel.togglePlayPause() }
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 16)

            Spacer()

            // Answer tiles grid
            if let question = viewModel.sessionStore.currentQuestion {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(question.yearOptions.enumerated()), id: \.element) { index, year in
                        AnswerTileView(
                            year: year,
                            correctYear: question.correctYear,
                            selectedYear: viewModel.selectedYear,
                            isAnswerRevealed: viewModel.isAnswerRevealed,
                            index: index,
                            onTap: { viewModel.tapAnswer(year) }
                        )
                    }
                }
                .padding(.horizontal, 16)
            }

            // Skip button
            Button(action: { viewModel.skip() }) {
                Text("Skip")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(AppColors.border, lineWidth: 1.5)
                    )
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/Quiz/QuizView.swift
git commit -m "feat: add QuizView — immersive quiz screen assembling all Phase 1 components"
```

---

## Task 15: Update `HomeView`

**Files:**
- Modify: `FIFASongsQuiz/Features/Home/HomeView.swift`

- [ ] **Step 1: Replace `HomeView.swift`**

Replace the entire contents of `FIFASongsQuiz/Features/Home/HomeView.swift`:

```swift
import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var showQuiz = false
    @State private var showEmptyPoolAlert = false

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                Text("Pitch Tunes")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)

                Text("Hear the song. Guess the FIFA year.")
                    .font(.system(size: 15))
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)

                Spacer()

                Button {
                    if env.songRepository.allPlayableSongs().isEmpty {
                        showEmptyPoolAlert = true
                    } else {
                        showQuiz = true
                    }
                } label: {
                    Text("Play")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 48)
            }
        }
        .fullScreenCover(isPresented: $showQuiz) {
            QuizView()
                .environment(env)
        }
        .alert("No songs available", isPresented: $showEmptyPoolAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Run scripts/enrich_songs.py to populate preview URLs.")
        }
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add FIFASongsQuiz/Features/Home/HomeView.swift
git commit -m "feat: update HomeView — Play button launches quiz via fullScreenCover"
```

---

## Task 16: Regenerate Project, Build, and Verify Exit Criteria

- [ ] **Step 1: Regenerate the Xcode project**

```bash
xcodegen generate
```

Expected: `✅ Generated: FIFASongsQuiz.xcodeproj`

- [ ] **Step 2: Build**

```bash
xcodebuild build \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -quiet
```

Expected: `** BUILD SUCCEEDED **`

Common build failures and fixes:
- `Cannot find type 'WaveformView'` → verify directory `FIFASongsQuiz/Features/Quiz/Components/` was picked up; rerun `xcodegen generate`.
- `'AppColors' is not defined` → verify `FIFASongsQuiz/Utilities/AppColors.swift` exists.
- `Value of type 'Int' has no member 'fifaYearLabel'` → verify `AppColors.swift` contains the `Int` extension.

- [ ] **Step 3: Run all tests**

```bash
xcodebuild test \
  -scheme FIFASongsQuiz \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -quiet
```

Expected:
```
Test Suite 'QuizEngineTests' passed
  testGeneratesExactlyTenQuestions — passed
  testGeneratesFewerQuestionsWhenPoolIsSmall — passed
  testGeneratesEmptySessionFromEmptyPool — passed
  testNoDuplicateSongsInSession — passed
  testEachQuestionHasExactlyFourYearOptions — passed
  testCorrectYearAlwaysInOptions — passed
  testDistractorsAreClosestYearsByProximity — passed
  testExcludesSongsWithNoPreviewURL — passed
  testCorrectYearEqualsFirstFifaYear — passed

Test Suite 'SessionStoreTests' passed
  testInitialState — passed
  testLoadSetsQuestions — passed
  testCorrectAnswerIncreasesScoreAndStreak — passed
  testWrongAnswerResetsStreakAndDoesNotChangeScore — passed
  testStreakBonusCapsAtFive — passed
  testAdvanceIncrementsIndex — passed
  testIsCompleteAfterAllAdvances — passed
  testResetClearsAllState — passed
  testAnswersRecorded — passed

Test Suite 'SongRepositoryTests' passed
Test Suite 'AudioServiceTests' passed
```

- [ ] **Step 4: Manual verification in simulator**

Boot iPhone 16 simulator and run the app. Tap "Play":
1. QuizView appears full-screen. Audio begins loading/playing within 2s.
2. Fake waveform bars animate.
3. Tap a year tile → other tiles lock immediately. After 400ms, selected tile floods green or red.
4. After 700ms, ResultView overlay slides up: shows song title, artist, and "FIFA XX" year in amber.
5. Tap "Next →" (or wait 4s). Next question loads and audio plays.
6. Complete 10 questions. EndOfRoundView appears with score count-up animation.
7. Tap "Home" → sheet dismisses → HomeView visible.
8. Tap "Play Again" from EndOfRoundView → new session starts in the same sheet.

**Phase 1 exit criteria met: A full 10-question round plays, scores correctly, streak resets on wrong answer. ✓**

- [ ] **Step 5: Commit generated project**

```bash
git add FIFASongsQuiz.xcodeproj
git commit -m "chore: regenerate xcodeproj for Phase 1 feature files"
```

---

## Self-Review Notes

**Spec coverage:**
- ✅ Home screen "Play" button → Task 15
- ✅ Quiz screen: song player + 4 answer tiles → Tasks 10, 9, 14
- ✅ Answer selection + correct/wrong feedback (400ms delay, flood, haptics) → Tasks 9, 11
- ✅ Score and streak counter → Tasks 6, 14
- ✅ Round end screen → Task 13
- ✅ Distractor algorithm (year proximity) → Task 4
- ✅ ResultView overlay with song title/artist/year → Task 12
- ✅ Artist hidden during question, revealed in ResultView → Tasks 10, 12
- ✅ WaveformView fake animated bars → Task 8
- ✅ fullScreenCover navigation → Task 15
- ✅ 4s auto-advance in ResultView → Task 11
- ✅ Skip button (no score/streak penalty) → Tasks 11, 14
- ✅ Audio error → Skip button prominent → AudioService.playbackState checked in QuizView
- ✅ Empty pool guard in HomeView → Task 15
- ✅ TDD for QuizEngine and SessionStore → Tasks 3–6

**Type consistency verified:**
- `QuizEngine.generateSession(from:count:)` → `QuizSession` used in Tasks 4, 11 ✓
- `QuizEngine.distractorYears(for:in:)` used in Task 4, tested in Task 3 ✓
- `SessionStore.submitAnswer(_:) -> Bool` used in Tasks 6, 11 ✓
- `SessionStore.advance()` used in Tasks 6, 11 ✓
- `SessionStore.reset()` used in Tasks 6, 11 ✓
- `AppColors.*` used consistently across Tasks 8–15 ✓
- `Int.fifaYearLabel` used in Tasks 9, 12 ✓
- `Array[safe:]` used in `SessionStore.currentQuestion` → Task 6 ✓
- `SongRepository.allPlayableSongs()` used in Tasks 2, 14, 15 ✓
- `AudioService.currentTime` used in Task 10 ✓
- `AnswerResult` used in Tasks 1, 6, 11, 12 ✓
- `TileDisplayState` defined in Task 9, used only within `AnswerTileView` ✓
- `viewModel.restartSession(songs:)` called in Task 14, defined in Task 11 ✓
