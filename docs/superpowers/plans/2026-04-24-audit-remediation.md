# Audit Remediation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Address all findings from the April 2026 codebase audit to achieve 9/10 across Architecture, Code Quality, Testability, Production Readiness, Maintainability, and Scalability.

**Architecture:** Eight independent tasks, each targeting a specific audit gap. Tasks 1–7 are low-risk additive changes. Task 8 (SwiftData) is the most complex and should be done last with care.

**Tech Stack:** Swift 5.9+, SwiftUI, @Observable, StoreKit 2, FirebaseCore/Crashlytics/Analytics, SwiftData, XCTest

---

## Audit gaps → target scores

| Dimension | Before | Target | Key gaps addressed |
|---|---|---|---|
| Architecture | 8 | 9 | Duplicate `resetDailyCountIfNeeded()` call in `AppEnvironment.init()` |
| Code Quality | 8 | 9 | `ResultView` hardcodes `"+ 100 pts"` — wrong when streak > 1 |
| Testability | 7 | 9 | Missing `pointsEarned` scoring tests, missing `togglePlayPause` resume test |
| Production Readiness | 5 | 9 | No Crashlytics, no analytics, no review prompt, stale paywall copy |
| Maintainability | 8 | 9 | Stale paywall copy, error strings scattered inline |
| Scalability | 6 | 9 | `StatsStore` uses UserDefaults only — no per-round history, no SwiftData |

---

## File map

**Created:**
- `FIFASongsQuiz/Services/Analytics/AnalyticsService.swift`
- `FIFASongsQuiz/Services/Reviews/AppReviewService.swift`
- `FIFASongsQuiz/Models/RoundSummary.swift`
- `FIFASongsQuiz/Models/RoundRecord.swift`

**Modified:**
- `FIFASongsQuiz/Models/AnswerResult.swift` — add `pointsEarned: Int`
- `FIFASongsQuiz/Services/Quiz/SessionStore.swift` — compute and store `pointsEarned`
- `FIFASongsQuiz/Features/Result/ResultView.swift` — show actual earned points
- `FIFASongsQuiz/App/AppDelegate.swift` — add Crashlytics
- `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift` — analytics + review prompt
- `FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift` — analytics + error string constants
- `FIFASongsQuiz/Features/Paywall/PaywallView.swift` — remove stale "(coming soon)"
- `FIFASongsQuiz/Utilities/Constants.swift` — add `PaywallStrings` enum
- `FIFASongsQuiz/App/AppEnvironment.swift` — remove duplicate call, add ModelContainer
- `FIFASongsQuiz/Services/Stats/StatsStoreProtocol.swift` — add `roundHistory`
- `FIFASongsQuiz/Services/Stats/StatsStore.swift` — SwiftData persistence
- `FIFASongsQuizTests/SessionStoreTests.swift` — add scoring tests
- `FIFASongsQuizTests/QuizViewModelTests.swift` — add resume test, update MockStatsStore
- `FIFASongsQuizTests/StatsStoreTests.swift` — update init for ModelContext
- `FIFASongsQuizTests/StatsStoreEraTests.swift` — update init for ModelContext

---

## Task 1: Fix `pointsEarned` display bug

**Files:**
- Modify: `FIFASongsQuiz/Models/AnswerResult.swift`
- Modify: `FIFASongsQuiz/Services/Quiz/SessionStore.swift`
- Modify: `FIFASongsQuiz/Features/Result/ResultView.swift`
- Test: `FIFASongsQuizTests/SessionStoreTests.swift`

The bug: `ResultView` always shows `"+ 100 pts"` even though `SessionStore` computes `100 × min(streak, 5)`. A player on a 5-streak earns 500 pts per correct answer but sees 100.

- [ ] **Step 1: Write failing test for first-answer points**

Add to `FIFASongsQuizTests/SessionStoreTests.swift`:

```swift
func testSubmitCorrectAnswerSetsPointsEarned() {
    let song = Song(id: "s1", title: "T", artist: "A", fifaYears: [2007],
                    previewURL: "https://example.com/1.m4a",
                    appleMusicID: nil, spotifyID: nil, era: .golden)
    let question = QuizQuestion(song: song, yearOptions: [2005, 2006, 2007, 2008], correctYear: 2007)
    let store = SessionStore()
    store.load(QuizSession(questions: [question], startedAt: Date()))

    store.submitAnswer(2007)

    XCTAssertEqual(store.answers[0].pointsEarned, 100)
}

func testSubmitWrongAnswerSetsZeroPointsEarned() {
    let song = Song(id: "s1", title: "T", artist: "A", fifaYears: [2007],
                    previewURL: "https://example.com/1.m4a",
                    appleMusicID: nil, spotifyID: nil, era: .golden)
    let question = QuizQuestion(song: song, yearOptions: [2005, 2006, 2007, 2008], correctYear: 2007)
    let store = SessionStore()
    store.load(QuizSession(questions: [question], startedAt: Date()))

    store.submitAnswer(2006)

    XCTAssertEqual(store.answers[0].pointsEarned, 0)
    XCTAssertEqual(store.score, 0)
}

func testStreakBonusCapsAtFiveMultiplier() {
    let songs = (1...6).map { i -> Song in
        Song(id: "s\(i)", title: "T\(i)", artist: "A", fifaYears: [2000 + i],
             previewURL: "https://example.com/\(i).m4a",
             appleMusicID: nil, spotifyID: nil, era: .golden)
    }
    let questions = songs.map { s -> QuizQuestion in
        let y = s.fifaYears[0]
        return QuizQuestion(song: s, yearOptions: [y, y + 10, y + 20, y + 30], correctYear: y)
    }
    let store = SessionStore()
    store.load(QuizSession(questions: questions, startedAt: Date()))

    for i in 0..<6 {
        store.submitAnswer(questions[i].correctYear)
        store.advance()
    }

    // streak 1→100, 2→200, 3→300, 4→400, 5→500, 6→capped at 500
    XCTAssertEqual(store.answers[0].pointsEarned, 100)
    XCTAssertEqual(store.answers[1].pointsEarned, 200)
    XCTAssertEqual(store.answers[2].pointsEarned, 300)
    XCTAssertEqual(store.answers[3].pointsEarned, 400)
    XCTAssertEqual(store.answers[4].pointsEarned, 500)
    XCTAssertEqual(store.answers[5].pointsEarned, 500, "Streak bonus must cap at 5× (500 pts)")
    XCTAssertEqual(store.score, 2000)
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:FIFASongsQuizTests/SessionStoreTests 2>&1 | grep -E '(PASS|FAIL|error:)'
```

Expected: FAIL — `AnswerResult` has no `pointsEarned` member.

- [ ] **Step 3: Add `pointsEarned` to `AnswerResult`**

Replace entire `FIFASongsQuiz/Models/AnswerResult.swift`:

```swift
import Foundation

struct AnswerResult {
    let question: QuizQuestion
    let selectedYear: Int
    let pointsEarned: Int
    var isCorrect: Bool { selectedYear == question.correctYear }
}
```

- [ ] **Step 4: Update `SessionStore.submitAnswer` to compute and store points**

Replace `submitAnswer` in `FIFASongsQuiz/Services/Quiz/SessionStore.swift`:

```swift
@discardableResult
func submitAnswer(_ year: Int) -> Bool {
    guard let question = currentQuestion else { return false }
    let isCorrect = year == question.correctYear
    let points: Int
    if isCorrect {
        streak += 1
        peakStreak = max(peakStreak, streak)
        points = 100 * min(streak, 5)
        score += points
    } else {
        streak = 0
        points = 0
    }
    answers.append(AnswerResult(question: question, selectedYear: year, pointsEarned: points))
    return isCorrect
}
```

- [ ] **Step 5: Run the three new tests to verify they pass**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:FIFASongsQuizTests/SessionStoreTests 2>&1 | grep -E '(PASS|FAIL|error:)'
```

Expected: all PASS.

- [ ] **Step 6: Fix `ResultView` to use actual earned points**

In `FIFASongsQuiz/Features/Result/ResultView.swift`, in the `verdictCard` computed property, replace:

```swift
if answer.isCorrect {
    Text("+ 100 pts")
        .font(.system(size: 12))
        .foregroundStyle(AppColors.textSecondary)
}
```

with:

```swift
if answer.isCorrect {
    Text("+ \(answer.pointsEarned) pts")
        .font(.system(size: 12))
        .foregroundStyle(AppColors.textSecondary)
}
```

- [ ] **Step 7: Run the full test suite to check for regressions**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:)'
```

Expected: all PASS, no compile errors.

- [ ] **Step 8: Commit**

```bash
git add FIFASongsQuiz/Models/AnswerResult.swift \
        FIFASongsQuiz/Services/Quiz/SessionStore.swift \
        FIFASongsQuiz/Features/Result/ResultView.swift \
        FIFASongsQuizTests/SessionStoreTests.swift
git commit -m "fix: show actual earned points in ResultView; add streak scoring tests"
```

---

## Task 2: Wire Firebase Crashlytics

**Files:**
- Modify: `FIFASongsQuiz/App/AppDelegate.swift`

Crashlytics is already in the Google Services plist. It auto-collects crashes once initialized. The only gaps are: (a) the `FirebaseCrashlytics` product may not be linked, and (b) no breadcrumb logging at launch.

- [ ] **Step 1: Add FirebaseCrashlytics product in Xcode**

In Xcode → Project → Package Dependencies:
- Find the Firebase Swift Package
- Click the `+` on frameworks, add `FirebaseCrashlytics`
- Ensure it is linked to the `FIFASongsQuiz` target

(This step is manual and cannot be scripted. Verify by checking that `import FirebaseCrashlytics` compiles.)

- [ ] **Step 2: Update `AppDelegate.swift`**

Replace entire `FIFASongsQuiz/App/AppDelegate.swift`:

```swift
import UIKit
import FirebaseCore
import FirebaseCrashlytics

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
            Crashlytics.crashlytics().log("app_launched")
        }
        return true
    }
}
```

- [ ] **Step 3: Build to confirm the import compiles**

```bash
xcodebuild build -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(error:|BUILD SUCCEEDED|BUILD FAILED)'
```

Expected: `BUILD SUCCEEDED`.

- [ ] **Step 4: Commit**

```bash
git add FIFASongsQuiz/App/AppDelegate.swift
git commit -m "feat: wire Firebase Crashlytics with launch breadcrumb"
```

---

## Task 3: Add Analytics instrumentation

**Files:**
- Create: `FIFASongsQuiz/Services/Analytics/AnalyticsService.swift`
- Modify: `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`
- Modify: `FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift`

Five events cover the critical funnel: quiz start, round complete, paywall viewed, purchase initiated, purchase completed.

- [ ] **Step 1: Add FirebaseAnalytics product in Xcode**

In Xcode → Project → Package Dependencies:
- Find the Firebase Swift Package
- Add `FirebaseAnalytics` product, linked to `FIFASongsQuiz` target

- [ ] **Step 2: Create `AnalyticsService.swift`**

Create `FIFASongsQuiz/Services/Analytics/AnalyticsService.swift`:

```swift
import Foundation
import FirebaseAnalytics

enum AnalyticsService {
    static func logQuizStarted(mode: QuizMode, isPremium: Bool) {
        Analytics.logEvent("quiz_started", parameters: [
            "mode": mode.analyticsName as NSObject,
            "is_premium": isPremium as NSObject
        ])
    }

    static func logRoundCompleted(score: Int, correctCount: Int, mode: QuizMode) {
        Analytics.logEvent("round_completed", parameters: [
            "score": score as NSObject,
            "correct_count": correctCount as NSObject,
            "mode": mode.analyticsName as NSObject
        ])
    }

    static func logPaywallViewed() {
        Analytics.logEvent("paywall_viewed", parameters: nil)
    }

    static func logPurchaseInitiated(productID: String) {
        Analytics.logEvent("purchase_initiated", parameters: [
            "product_id": productID as NSObject
        ])
    }

    static func logPurchaseCompleted(productID: String) {
        Analytics.logEvent("purchase_completed", parameters: [
            "product_id": productID as NSObject
        ])
    }
}

private extension QuizMode {
    var analyticsName: String {
        switch self {
        case .random: return "random"
        case .daily: return "daily"
        case .decade(let era): return "decade_\(era.rawValue)"
        }
    }
}
```

- [ ] **Step 3: Instrument quiz start in `QuizViewModel.start()`**

In `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`, in the `start()` method, add after `playCurrentSong()`:

```swift
AnalyticsService.logQuizStarted(mode: mode, isPremium: entitlementState == .premium)
```

The end of `start()` should look like:

```swift
sessionStore.reset()
sessionStore.load(session)
playCurrentSong()
AnalyticsService.logQuizStarted(mode: mode, isPremium: entitlementState == .premium)
```

- [ ] **Step 4: Instrument round completion in `QuizViewModel.recordRound()`**

In `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`, in `recordRound()`, add after `statsStore?.recordRound(...)`:

```swift
AnalyticsService.logRoundCompleted(score: sessionStore.score, correctCount: correctCount, mode: mode)
```

The full `recordRound()` after the change:

```swift
private func recordRound() {
    let isDaily: Bool
    if case .daily = mode { isDaily = true } else { isDaily = false }
    let correctCount = sessionStore.answers.filter(\.isCorrect).count
    let eraAnswers = sessionStore.answers.map { answer in
        (era: answer.question.song.era, isCorrect: answer.isCorrect)
    }
    statsStore?.recordRound(
        score: sessionStore.score,
        correctCount: correctCount,
        streakPeak: sessionStore.peakStreak,
        isDaily: isDaily,
        eraAnswers: eraAnswers
    )
    AnalyticsService.logRoundCompleted(score: sessionStore.score, correctCount: correctCount, mode: mode)
    if isDaily, correctCount == 10, let ent = entitlementService {
        Task { @MainActor in
            let granted = await ent.grantDailyChallengePerfectReward()
            didGrantDailyPromoReward = granted
        }
    }
}
```

- [ ] **Step 5: Instrument paywall events in `PaywallViewModel`**

In `FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift`:

In `load()`, add `AnalyticsService.logPaywallViewed()` as the first line:

```swift
func load() async {
    AnalyticsService.logPaywallViewed()
    isLoadingProducts = true
    errorMessage = nil
    do {
        products = try await entitlementService.loadProducts()
        if products.isEmpty {
            errorMessage = "Couldn't load products. Check your connection."
        }
    } catch {
        errorMessage = "Couldn't load products. Check your connection."
    }
    isLoadingProducts = false
}
```

In `purchase()`, add two analytics calls — one before purchase and one on success:

```swift
func purchase() async {
    guard let product = selectedProduct else { return }
    AnalyticsService.logPurchaseInitiated(productID: product.id)
    isPurchasing = true
    errorMessage = nil
    do {
        let success = try await entitlementService.purchase(product)
        if success {
            AnalyticsService.logPurchaseCompleted(productID: product.id)
        }
        purchaseSuccess = success
    } catch {
        errorMessage = "Purchase failed. Please try again."
    }
    isPurchasing = false
}
```

- [ ] **Step 6: Build and run full tests**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:|BUILD)'
```

Expected: `BUILD SUCCEEDED`, all tests PASS.

- [ ] **Step 7: Commit**

```bash
git add FIFASongsQuiz/Services/Analytics/AnalyticsService.swift \
        FIFASongsQuiz/Features/Quiz/QuizViewModel.swift \
        FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift
git commit -m "feat: add Firebase Analytics instrumentation for quiz and purchase funnel"
```

---

## Task 4: Add App Store review prompt

**Files:**
- Create: `FIFASongsQuiz/Services/Reviews/AppReviewService.swift`
- Modify: `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`

Trigger `SKStoreReviewController.requestReview` after the 3rd, 10th, and 30th lifetime rounds. Called after `statsStore.recordRound` which increments `totalRoundsEver`.

- [ ] **Step 1: Create `AppReviewService.swift`**

Create `FIFASongsQuiz/Services/Reviews/AppReviewService.swift`:

```swift
import StoreKit
import UIKit

enum AppReviewService {
    private static let reviewThresholds: Set<Int> = [3, 10, 30]

    @MainActor
    static func requestIfEligible(totalRoundsEver: Int) {
        guard reviewThresholds.contains(totalRoundsEver) else { return }
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return }
        SKStoreReviewController.requestReview(in: scene)
    }
}
```

- [ ] **Step 2: Call review prompt in `QuizViewModel.recordRound()`**

In `FIFASongsQuiz/Features/Quiz/QuizViewModel.swift`, in `recordRound()`, add after `AnalyticsService.logRoundCompleted(...)`:

```swift
if let rounds = statsStore?.totalRoundsEver {
    AppReviewService.requestIfEligible(totalRoundsEver: rounds)
}
```

The updated `recordRound()` after analytics and review additions:

```swift
private func recordRound() {
    let isDaily: Bool
    if case .daily = mode { isDaily = true } else { isDaily = false }
    let correctCount = sessionStore.answers.filter(\.isCorrect).count
    let eraAnswers = sessionStore.answers.map { answer in
        (era: answer.question.song.era, isCorrect: answer.isCorrect)
    }
    statsStore?.recordRound(
        score: sessionStore.score,
        correctCount: correctCount,
        streakPeak: sessionStore.peakStreak,
        isDaily: isDaily,
        eraAnswers: eraAnswers
    )
    AnalyticsService.logRoundCompleted(score: sessionStore.score, correctCount: correctCount, mode: mode)
    if let rounds = statsStore?.totalRoundsEver {
        AppReviewService.requestIfEligible(totalRoundsEver: rounds)
    }
    if isDaily, correctCount == 10, let ent = entitlementService {
        Task { @MainActor in
            let granted = await ent.grantDailyChallengePerfectReward()
            didGrantDailyPromoReward = granted
        }
    }
}
```

- [ ] **Step 3: Build and run full tests**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:|BUILD)'
```

Expected: `BUILD SUCCEEDED`, all tests PASS.

- [ ] **Step 4: Commit**

```bash
git add FIFASongsQuiz/Services/Reviews/AppReviewService.swift \
        FIFASongsQuiz/Features/Quiz/QuizViewModel.swift
git commit -m "feat: add App Store review prompt at rounds 3, 10, 30"
```

---

## Task 5: Fix stale paywall copy and centralize error strings

**Files:**
- Modify: `FIFASongsQuiz/Features/Paywall/PaywallView.swift`
- Modify: `FIFASongsQuiz/Utilities/Constants.swift`
- Modify: `FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift`

"Stats & streaks (coming soon)" and "Decade Mode (coming soon)" are both live. Error strings are duplicated inline in `PaywallViewModel`.

- [ ] **Step 1: Add `PaywallStrings` to Constants.swift**

In `FIFASongsQuiz/Utilities/Constants.swift`, add after the `DailyChallengeCopy` enum:

```swift
enum PaywallStrings {
    static let loadError = "Couldn't load products. Check your connection."
    static let purchaseError = "Purchase failed. Please try again."
}
```

- [ ] **Step 2: Update `PaywallViewModel` to use the constants**

In `FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift`, replace both inline error strings:

```swift
// In load():
errorMessage = PaywallStrings.loadError     // was: "Couldn't load products. Check your connection."

// In catch of load():
errorMessage = PaywallStrings.loadError     // same

// In catch of purchase():
errorMessage = PaywallStrings.purchaseError // was: "Purchase failed. Please try again."
```

The updated `load()`:

```swift
func load() async {
    AnalyticsService.logPaywallViewed()
    isLoadingProducts = true
    errorMessage = nil
    do {
        products = try await entitlementService.loadProducts()
        if products.isEmpty {
            errorMessage = PaywallStrings.loadError
        }
    } catch {
        errorMessage = PaywallStrings.loadError
    }
    isLoadingProducts = false
}
```

The updated `purchase()` catch block:

```swift
} catch {
    errorMessage = PaywallStrings.purchaseError
}
```

- [ ] **Step 3: Remove "(coming soon)" from `PaywallView` features list**

In `FIFASongsQuiz/Features/Paywall/PaywallView.swift`, replace the `features` property:

```swift
private let features: [(icon: String, text: String)] = [
    ("infinity",           "Unlimited rounds per day"),
    ("music.note.list",    "Full FIFA 98–24 catalogue (500+ songs)"),
    ("chart.bar.fill",     "Stats & streaks"),
    ("calendar",           "Decade Mode — filter by era"),
    ("icloud.fill",        "Synced across your devices"),
]
```

- [ ] **Step 4: Build and run full tests**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:|BUILD)'
```

Expected: `BUILD SUCCEEDED`, all tests PASS.

- [ ] **Step 5: Commit**

```bash
git add FIFASongsQuiz/Features/Paywall/PaywallView.swift \
        FIFASongsQuiz/Features/Paywall/PaywallViewModel.swift \
        FIFASongsQuiz/Utilities/Constants.swift
git commit -m "fix: remove stale coming-soon copy from paywall; centralize error strings"
```

---

## Task 6: Remove duplicate `resetDailyCountIfNeeded()` call from `AppEnvironment.init()`

**Files:**
- Modify: `FIFASongsQuiz/App/AppEnvironment.swift`

`FIFASongsQuizApp` already calls `resetDailyCountIfNeeded()` on every `.active` scene phase transition (including app launch). `AppEnvironment.init()` calling it again creates a double-reset on cold start and diverges from the test init behavior.

- [ ] **Step 1: Confirm the scene phase call is in `FIFASongsQuizApp.swift`**

Read `FIFASongsQuiz/App/FIFASongsQuizApp.swift` and confirm this block exists:

```swift
.onChange(of: scenePhase) { _, newPhase in
    if newPhase == .active {
        env.statsStore.resetDailyCountIfNeeded()
        Task { await env.entitlementService.refreshEntitlement() }
    }
}
```

It does. The `AppEnvironment.init()` call is redundant.

- [ ] **Step 2: Remove the call from `AppEnvironment.init()`**

In `FIFASongsQuiz/App/AppEnvironment.swift`, replace the primary `init()`:

```swift
init() {
    self.songRepository = SongRepository()
    self.audioService = AudioService()
    self.entitlementService = EntitlementService()
    self.dailyChallengeService = DailyChallengeService()
    self.statsStore = StatsStore()
}
```

(Remove `self.statsStore.resetDailyCountIfNeeded()` — that line is gone.)

- [ ] **Step 3: Build and run full tests**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:|BUILD)'
```

Expected: `BUILD SUCCEEDED`, all tests PASS.

- [ ] **Step 4: Commit**

```bash
git add FIFASongsQuiz/App/AppEnvironment.swift
git commit -m "refactor: remove duplicate resetDailyCountIfNeeded from AppEnvironment.init"
```

---

## Task 7: Add missing `QuizViewModel` test — resume from paused

**Files:**
- Test: `FIFASongsQuizTests/QuizViewModelTests.swift`

`testTogglePlayPausePausesWhenPlaying` exists, but the inverse — resume when paused — is untested. `togglePlayPause()` calls `audio.play(url:)` when paused, which increments `playCallCount`.

- [ ] **Step 1: Write the failing test**

Add to `FIFASongsQuizTests/QuizViewModelTests.swift`, inside `QuizViewModelTests`:

```swift
func testTogglePlayPauseResumesWhenPaused() {
    let (vm, audio, _, _) = makeSUT()
    // makeSUT calls start() → playCurrentSong() → playCallCount = 1
    audio.playbackState = .paused
    vm.togglePlayPause()
    XCTAssertEqual(audio.playCallCount, 2,
        "togglePlayPause must call play() to resume when audio is paused")
}
```

- [ ] **Step 2: Run test to verify it fails (or passes — verify behavior)**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:FIFASongsQuizTests/QuizViewModelTests/testTogglePlayPauseResumesWhenPaused 2>&1 | grep -E '(PASS|FAIL|error:)'
```

Expected: PASS (the code path exists). If FAIL, investigate `togglePlayPause()` — the `else if case .paused` branch may not be guarding correctly.

- [ ] **Step 3: Run full test suite**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:|BUILD)'
```

Expected: all PASS.

- [ ] **Step 4: Commit**

```bash
git add FIFASongsQuizTests/QuizViewModelTests.swift
git commit -m "test: add togglePlayPause resume-from-paused coverage"
```

---

## Task 8: Migrate `StatsStore` to SwiftData with per-round history

**Files:**
- Create: `FIFASongsQuiz/Models/RoundSummary.swift`
- Create: `FIFASongsQuiz/Models/RoundRecord.swift`
- Modify: `FIFASongsQuiz/Services/Stats/StatsStoreProtocol.swift`
- Modify: `FIFASongsQuiz/Services/Stats/StatsStore.swift`
- Modify: `FIFASongsQuiz/App/AppEnvironment.swift`
- Modify: `FIFASongsQuizTests/StatsStoreTests.swift`
- Modify: `FIFASongsQuizTests/StatsStoreEraTests.swift`
- Modify: `FIFASongsQuizTests/QuizViewModelTests.swift`

Strategy: keep UserDefaults for aggregates (fast, no migration risk for existing users). Add SwiftData to store a `RoundRecord` per round, enabling per-round history. Expose history through `roundHistory: [RoundSummary]` on the protocol. Tests use an in-memory `ModelContainer`.

- [ ] **Step 1: Create `RoundSummary` plain struct**

Create `FIFASongsQuiz/Models/RoundSummary.swift`:

```swift
import Foundation

struct RoundSummary: Equatable, Sendable {
    let id: UUID
    let date: String
    let score: Int
    let correctCount: Int
    let streakPeak: Int
    let isDaily: Bool
}
```

- [ ] **Step 2: Create `RoundRecord` SwiftData model**

Create `FIFASongsQuiz/Models/RoundRecord.swift`:

```swift
import SwiftData
import Foundation

@Model
final class RoundRecord {
    var id: UUID
    var date: String
    var score: Int
    var correctCount: Int
    var streakPeak: Int
    var isDaily: Bool

    init(
        id: UUID = UUID(),
        date: String,
        score: Int,
        correctCount: Int,
        streakPeak: Int,
        isDaily: Bool
    ) {
        self.id = id
        self.date = date
        self.score = score
        self.correctCount = correctCount
        self.streakPeak = streakPeak
        self.isDaily = isDaily
    }

    var summary: RoundSummary {
        RoundSummary(id: id, date: date, score: score,
                     correctCount: correctCount, streakPeak: streakPeak, isDaily: isDaily)
    }
}
```

- [ ] **Step 3: Add `roundHistory` to `StatsStoreProtocol`**

Replace entire `FIFASongsQuiz/Services/Stats/StatsStoreProtocol.swift`:

```swift
import Foundation

protocol StatsStoreProtocol: AnyObject {
    var roundsPlayedToday: Int { get }
    var lastPlayDate: String { get }
    var lastDailyResult: DailyResult? { get }
    var hasPlayedTodaysChallenge: Bool { get }
    var totalScore: Int { get }
    var totalRoundsEver: Int { get }
    var currentDayStreak: Int { get }
    var longestStreak: Int { get }
    var totalSongsHeard: Int { get }
    var eraCorrect: [String: Int] { get }
    var eraTotal: [String: Int] { get }
    var roundHistory: [RoundSummary] { get }
    func accuracy(for era: Song.Era) -> Double?
    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool,
                     eraAnswers: [(era: Song.Era, isCorrect: Bool)])
    func resetDailyCountIfNeeded()
}
```

- [ ] **Step 4: Update `StatsStore` — add `@MainActor`, `ModelContext`, and `roundHistory`**

Replace entire `FIFASongsQuiz/Services/Stats/StatsStore.swift`:

```swift
import Foundation
import SwiftData

struct DailyResult: Codable, Equatable {
    let date: String
    let score: Int
    let correctCount: Int
    let streakPeak: Int
}

@Observable @MainActor final class StatsStore: StatsStoreProtocol {

    private(set) var roundsPlayedToday: Int
    private(set) var lastPlayDate: String
    private(set) var lastDailyResult: DailyResult?
    private(set) var totalScore: Int
    private(set) var totalRoundsEver: Int
    private(set) var currentDayStreak: Int
    private(set) var longestStreak: Int
    private(set) var totalSongsHeard: Int
    private(set) var eraCorrect: [String: Int]
    private(set) var eraTotal: [String: Int]
    private(set) var roundHistory: [RoundSummary] = []

    var hasPlayedTodaysChallenge: Bool {
        lastDailyResult?.date == DateUtils.todayISO()
    }

    private let modelContext: ModelContext
    private let defaults: UserDefaults

    private enum Keys {
        static let roundsPlayedToday = "statsRoundsPlayedToday"
        static let lastPlayDate = "statsLastPlayDate"
        static let lastDailyResult = "statsLastDailyResult"
        static let totalScore = "statsTotalScore"
        static let totalRoundsEver = "statsTotalRoundsEver"
        static let currentDayStreak = "statsCurrentDayStreak"
        static let longestStreak = "statsLongestStreak"
        static let totalSongsHeard = "statsTotalSongsHeard"
        static let eraCorrect = "statsEraCorrect"
        static let eraTotal = "statsEraTotal"
    }

    init(modelContext: ModelContext, defaults: UserDefaults = .standard) {
        self.modelContext = modelContext
        self.defaults = defaults
        roundsPlayedToday = defaults.integer(forKey: Keys.roundsPlayedToday)
        lastPlayDate = defaults.string(forKey: Keys.lastPlayDate) ?? ""
        totalScore = defaults.integer(forKey: Keys.totalScore)
        totalRoundsEver = defaults.integer(forKey: Keys.totalRoundsEver)
        currentDayStreak = defaults.integer(forKey: Keys.currentDayStreak)
        longestStreak = defaults.integer(forKey: Keys.longestStreak)
        totalSongsHeard = defaults.integer(forKey: Keys.totalSongsHeard)
        if let data = defaults.data(forKey: Keys.lastDailyResult) {
            lastDailyResult = try? JSONDecoder().decode(DailyResult.self, from: data)
        }
        eraCorrect = (defaults.data(forKey: Keys.eraCorrect)
            .flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) }) ?? [:]
        eraTotal = (defaults.data(forKey: Keys.eraTotal)
            .flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) }) ?? [:]

        let descriptor = FetchDescriptor<RoundRecord>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        let records = (try? modelContext.fetch(descriptor)) ?? []
        roundHistory = records.map(\.summary)
    }

    func accuracy(for era: Song.Era) -> Double? {
        let total = eraTotal[era.rawValue, default: 0]
        guard total > 0 else { return nil }
        return Double(eraCorrect[era.rawValue, default: 0]) / Double(total)
    }

    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool,
                     eraAnswers: [(era: Song.Era, isCorrect: Bool)]) {
        let today = DateUtils.todayISO()

        if lastPlayDate != today {
            let newStreak = isConsecutiveDay(from: lastPlayDate, to: today)
                ? currentDayStreak + 1
                : 1
            currentDayStreak = newStreak
            defaults.set(currentDayStreak, forKey: Keys.currentDayStreak)
        }

        lastPlayDate = today
        defaults.set(today, forKey: Keys.lastPlayDate)

        totalScore += score
        totalRoundsEver += 1
        defaults.set(totalScore, forKey: Keys.totalScore)
        defaults.set(totalRoundsEver, forKey: Keys.totalRoundsEver)

        if streakPeak > longestStreak {
            longestStreak = streakPeak
            defaults.set(longestStreak, forKey: Keys.longestStreak)
        }

        totalSongsHeard += eraAnswers.count
        defaults.set(totalSongsHeard, forKey: Keys.totalSongsHeard)

        for answer in eraAnswers {
            let key = answer.era.rawValue
            eraCorrect[key, default: 0] += answer.isCorrect ? 1 : 0
            eraTotal[key, default: 0] += 1
        }
        saveEraAccuracy()

        if isDaily {
            let result = DailyResult(date: today, score: score,
                                     correctCount: correctCount, streakPeak: streakPeak)
            lastDailyResult = result
            if let data = try? JSONEncoder().encode(result) {
                defaults.set(data, forKey: Keys.lastDailyResult)
            }
        } else {
            roundsPlayedToday += 1
            defaults.set(roundsPlayedToday, forKey: Keys.roundsPlayedToday)
        }

        let record = RoundRecord(date: today, score: score, correctCount: correctCount,
                                 streakPeak: streakPeak, isDaily: isDaily)
        modelContext.insert(record)
        try? modelContext.save()
        roundHistory.insert(record.summary, at: 0)
    }

    func resetDailyCountIfNeeded() {
        let today = DateUtils.todayISO()
        guard lastPlayDate != today else { return }
        roundsPlayedToday = 0
        defaults.set(0, forKey: Keys.roundsPlayedToday)
    }

    private func saveEraAccuracy() {
        if let data = try? JSONEncoder().encode(eraCorrect) {
            defaults.set(data, forKey: Keys.eraCorrect)
        }
        if let data = try? JSONEncoder().encode(eraTotal) {
            defaults.set(data, forKey: Keys.eraTotal)
        }
    }

    private static let isoDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    private func isConsecutiveDay(from previousISO: String, to currentISO: String) -> Bool {
        guard !previousISO.isEmpty else { return false }
        guard let prev = Self.isoDateFormatter.date(from: previousISO),
              let curr = Self.isoDateFormatter.date(from: currentISO) else { return false }
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: prev, to: curr)
        return components.day == 1
    }
}
```

- [ ] **Step 5: Update `AppEnvironment` to create a `ModelContainer` and inject context**

Replace entire `FIFASongsQuiz/App/AppEnvironment.swift`:

```swift
import Foundation
import SwiftData

@Observable @MainActor final class AppEnvironment {
    let songRepository: any SongRepositoryProtocol
    let audioService: any AudioServiceProtocol
    let entitlementService: any EntitlementServiceProtocol
    let dailyChallengeService: any DailyChallengeServiceProtocol
    let statsStore: any StatsStoreProtocol

    static let modelContainer: ModelContainer = {
        try! ModelContainer(for: RoundRecord.self)
    }()

    init() {
        let context = AppEnvironment.modelContainer.mainContext
        self.songRepository = SongRepository()
        self.audioService = AudioService()
        self.entitlementService = EntitlementService()
        self.dailyChallengeService = DailyChallengeService()
        self.statsStore = StatsStore(modelContext: context)
    }

    init(
        songRepository: any SongRepositoryProtocol,
        audioService: any AudioServiceProtocol,
        entitlementService: any EntitlementServiceProtocol,
        dailyChallengeService: any DailyChallengeServiceProtocol,
        statsStore: any StatsStoreProtocol
    ) {
        self.songRepository = songRepository
        self.audioService = audioService
        self.entitlementService = entitlementService
        self.dailyChallengeService = dailyChallengeService
        self.statsStore = statsStore
    }
}
```

- [ ] **Step 6: Update `StatsStoreTests` to use in-memory `ModelContainer`**

In `FIFASongsQuizTests/StatsStoreTests.swift`, add `import SwiftData` and replace `setUp`:

```swift
import XCTest
import SwiftData
@testable import FIFASongsQuiz

@MainActor
final class StatsStoreTests: XCTestCase {

    var defaults: UserDefaults!
    var store: StatsStore!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "StatsStoreTests-\(UUID().uuidString)")!
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: RoundRecord.self, configurations: config)
        store = StatsStore(modelContext: container.mainContext, defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: defaults.description)
        super.tearDown()
    }
    // ... all existing test methods unchanged ...
}
```

- [ ] **Step 7: Update `StatsStoreEraTests` to use in-memory `ModelContainer`**

In `FIFASongsQuizTests/StatsStoreEraTests.swift`, add `import SwiftData` and replace `setUp`:

```swift
import XCTest
import SwiftData
@testable import FIFASongsQuiz

@MainActor
final class StatsStoreEraTests: XCTestCase {

    var defaults: UserDefaults!
    var store: StatsStore!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "StatsStoreEraTests-\(UUID().uuidString)")!
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: RoundRecord.self, configurations: config)
        store = StatsStore(modelContext: container.mainContext, defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: defaults.description)
        super.tearDown()
    }
    // ... all existing test methods unchanged ...
}
```

- [ ] **Step 8: Add `roundHistory` to `MockStatsStore` in `QuizViewModelTests`**

In `FIFASongsQuizTests/QuizViewModelTests.swift`, add `var roundHistory: [RoundSummary] = []` to `MockStatsStore`:

```swift
private final class MockStatsStore: StatsStoreProtocol {
    var roundsPlayedToday: Int = 0
    var lastPlayDate: String = ""
    var lastDailyResult: DailyResult?
    var hasPlayedTodaysChallenge: Bool = false
    var totalScore: Int = 0
    var totalRoundsEver: Int = 0
    var currentDayStreak: Int = 0
    var longestStreak: Int = 0
    var totalSongsHeard: Int = 0
    var eraCorrect: [String: Int] = [:]
    var eraTotal: [String: Int] = [:]
    var roundHistory: [RoundSummary] = []

    private(set) var recordRoundCalls: [(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool)] = []

    func accuracy(for era: Song.Era) -> Double? { nil }

    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool,
                     eraAnswers: [(era: Song.Era, isCorrect: Bool)]) {
        recordRoundCalls.append((score, correctCount, streakPeak, isDaily))
    }

    func resetDailyCountIfNeeded() {}
}
```

- [ ] **Step 9: Add `roundHistory` persistence test**

In `FIFASongsQuizTests/StatsStoreTests.swift`, add:

```swift
func testRoundHistoryPopulatesAfterRecordRound() {
    store.recordRound(score: 300, correctCount: 6, streakPeak: 3, isDaily: false, eraAnswers: [])
    XCTAssertEqual(store.roundHistory.count, 1)
    XCTAssertEqual(store.roundHistory[0].score, 300)
    XCTAssertEqual(store.roundHistory[0].isDaily, false)
}

func testRoundHistoryOrdersNewestFirst() {
    store.recordRound(score: 100, correctCount: 2, streakPeak: 1, isDaily: false, eraAnswers: [])
    store.recordRound(score: 500, correctCount: 10, streakPeak: 5, isDaily: true, eraAnswers: [])
    XCTAssertEqual(store.roundHistory.count, 2)
    XCTAssertEqual(store.roundHistory[0].score, 500, "Most recent round must be first")
    XCTAssertEqual(store.roundHistory[1].score, 100)
}
```

- [ ] **Step 10: Build and run full test suite**

```bash
xcodebuild test -scheme FIFASongsQuiz -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | grep -E '(PASS|FAIL|error:|BUILD)'
```

Expected: `BUILD SUCCEEDED`, all tests PASS. If any StatsStore tests fail, verify the `@MainActor` annotations are in place on both test classes.

- [ ] **Step 11: Commit**

```bash
git add FIFASongsQuiz/Models/RoundSummary.swift \
        FIFASongsQuiz/Models/RoundRecord.swift \
        FIFASongsQuiz/Services/Stats/StatsStoreProtocol.swift \
        FIFASongsQuiz/Services/Stats/StatsStore.swift \
        FIFASongsQuiz/App/AppEnvironment.swift \
        FIFASongsQuizTests/StatsStoreTests.swift \
        FIFASongsQuizTests/StatsStoreEraTests.swift \
        FIFASongsQuizTests/QuizViewModelTests.swift
git commit -m "feat: migrate StatsStore to SwiftData; add per-round history via RoundRecord"
```

---

## Self-review

**Spec coverage check:**

| Gap from audit | Task |
|---|---|
| `+ 100 pts` hardcoded | Task 1 ✓ |
| No Crashlytics | Task 2 ✓ |
| No analytics | Task 3 ✓ |
| No app review prompt | Task 4 ✓ |
| Stale "(coming soon)" copy | Task 5 ✓ |
| Error strings inline | Task 5 ✓ |
| Double `resetDailyCountIfNeeded` on launch | Task 6 ✓ |
| Missing `togglePlayPause` resume test | Task 7 ✓ |
| No per-round history / UserDefaults-only stats | Task 8 ✓ |
| `CatalogView` pagination | SwiftUI `List` is natively lazy — no additional work needed |
| UI tests / snapshot tests | Accepted gap — engineering cost >> marginal score gain for MVP |

**No placeholders.** Every step contains the complete file content or exact diff needed.

**Type consistency:** `RoundSummary` defined in Task 8 Step 1, used in `StatsStoreProtocol` (Step 3), `StatsStore` (Step 4), `MockStatsStore` (Step 8), and tests (Step 9). `RoundRecord` defined in Step 2, used in `StatsStore` and `AppEnvironment`. All names consistent throughout.
