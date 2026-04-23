# Roadmap: FIFA Songs Quiz

**Last updated:** 2026-04-23

---

## Sequencing Principles

1. **Validate the core loop before adding surfaces.** The quiz (hear → guess → score) must feel good before anything else is built.
2. **Data before UI.** A quiz with 50 songs is boring; a quiz with 500 is fun. Build the database pipeline early.
3. **Monetization last in MVP, but architect for it from day one.** StoreKit wiring should be stubbed before the first TestFlight.
4. **Ship to TestFlight fast.** Avoid local perfectionism — get real user feedback on quiz feel within 4 weeks.

---

## Phase 0 — Foundation (Week 1–2) ✅

**Goal:** Runnable Xcode project with real data and audio playback working end-to-end.

| Task | Why |
|------|-----|
| Initialize SwiftUI Xcode project | Blank canvas |
| Build song database script | Scrape Wikipedia FIFA soundtrack pages → clean JSON. This unblocks everything. |
| Validate Apple Music API preview coverage | Run 50 sample songs through the API. If <70% have previews, plan Spotify fallback now. |
| Bundle first 200 songs as `songs.json` | Enough to make the quiz feel varied |
| Wire up `AVPlayer` for 30s preview playback | Core UX; needs to work before any quiz logic |

**Exit criteria:** App plays a random song preview and logs the correct answer to console.

---

## Phase 1 — MVP Quiz Loop (Week 3–5) ✅

**Goal:** Playable quiz on device. Core loop: play → answer → score → next.

| Task | Why |
|------|-----|
| Home screen with "Play" button | Entry point |
| Quiz screen: song player + 4 answer tiles | Heart of the app |
| Answer selection logic + correct/wrong feedback | The moment of truth |
| Score and streak counter | Engagement hook |
| Round end screen (score summary) | Closure + re-engagement prompt |
| Question generation: pick distractors intelligently | Wrong answers should be plausible, not random noise |

**Exit criteria:** A full 10-question round plays, scores correctly, streak resets on wrong answer.

---

## Phase 2 — Daily Challenge + Polish (Week 6–7)

**Goal:** A reason to come back every day. App quality good enough for TestFlight.

| Task | Why |
|------|-----|
| Daily Challenge: server-defined 10-song round | Retention driver; same round for all users on a given day |
| Share card generation | Organic growth / word-of-mouth |
| Song info reveal (title, artist, year) after each answer | Educational payoff, satisfying for nostalgic users |
| App icon + launch screen | Required for TestFlight / App Store |
| Basic onboarding (1-screen) | Set expectations for new users |
| Expand database to 500+ songs | Reduce repetition in quiz pool |

**Exit criteria:** Daily Challenge works end-to-end; share card renders on iOS share sheet. App submitted to TestFlight.

---

## Phase 3 — Freemium (Week 8–10) ✅

**Goal:** Monetization live. Free tier gated. Subscription purchasable.

| Task | Status | Why |
|------|--------|-----|
| StoreKit 2 integration (monthly + annual SKUs) | ✅ | Revenue |
| Paywall screen | ✅ | Conversion surface |
| Free tier enforcement: 3 rounds/day limit | ✅ | Creates upgrade pressure |
| Free tier song pool restriction (FIFA 06–16 only) | ✅ | Makes premium feel meaningfully different |
| Entitlement checks across all premium surfaces | ✅ | Prevents free riding |
| Subscription restore + receipt validation | ✅ | Required for App Store approval |

**Exit criteria:** Free user hits limit → paywall → purchases → full access restored. Sandbox tested end-to-end.

---

## Phase 4 — Premium Features (Week 11–13) ⚠️

**Goal:** Give premium users value beyond just "unlimited."

| Task | Status | Why |
|------|--------|-----|
| Decade Mode (filter by era) | ✅ | Appeals to nostalgia for a specific FIFA period |
| Full catalog: FIFA 98–FIFA 24 | ✅ | Premium differentiator |
| Stats screen: accuracy by era, longest streak, total songs heard | ✅ | Retention for power users |
| Catalog browser: browse all songs by FIFA year | ✅ | Discovery mode for music fans |
| Expand database to 1,000+ songs | ⚠️ Currently 200 songs | Reduces repetition at scale |

**Exit criteria:** All premium features gated behind entitlement check; stats persist across sessions.

---

## Phase 5 — App Store Launch (Week 14–16)

**Goal:** Public release on the App Store.

| Task | Why |
|------|-----|
| App Store listing: screenshots, preview video, description | Discoverability |
| App Store keyword research | ASO — "football music quiz", "soccer soundtrack" |
| Privacy manifest + App Privacy disclosure | Apple requirement |
| Final QA pass on all flows | No regressions |
| Submit for App Store review | Ship it |
| Post-launch monitoring (crash rates, conversion funnel) | Know what's broken fast |

---

## Post-Launch Backlog (Unsequenced)

These are validated ideas, not yet scheduled. Sequence based on user feedback after launch.

| Feature | Signal to prioritize |
|---------|---------------------|
| Leaderboard (global / friends) | If Day-7 retention plateaus |
| Difficulty tiers (Easy / Hard distractor sets) | If users report quiz is too easy or too hard |
| "Decade" daily challenges (e.g. "00s Wednesday") | If daily engagement drops after week 2 |
| Spotify integration (full song playback for premium) | If Apple Music preview coverage is a top complaint |
| Android / React Native port | If iOS traction is strong at 3 months |
| Notification: "Today's Challenge is ready" | If daily challenge completion rate < 40% |

---

## Key Risks to Resolve Before Phase 3

1. **Apple Music API preview coverage** — must be >70% before launch. Validate in Phase 0.
2. **App Store review of music quiz** — submit a TestFlight build to a test reviewer account early. The framing (factual/educational, using legal API previews) should clear review, but validate before investing in Phase 4.
3. **App name trademark** — do not use "FIFA" in the App Store title or icon. Decide on final brand name by end of Phase 1.
