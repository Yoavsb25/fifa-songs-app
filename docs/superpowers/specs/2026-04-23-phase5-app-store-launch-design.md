# Phase 5 — App Store Launch Design

**Date:** 2026-04-23
**App name:** PitchStar
**Author:** Yoav Sborovsky

---

## Overview

Phase 5 covers everything required to ship PitchStar on the Apple App Store for the first time. This is a first-time submission from a clean developer account (no prior certificates, no App Store Connect listing). Work proceeds sequentially — each section is a hard prerequisite for the next.

Scope includes: Apple Developer Program enrollment, App Store Connect setup, database expansion to FIFA 98–21, Daily Challenge Firestore seeding, privacy manifest, App Store assets, final QA, submission, and post-launch monitoring.

---

## Approach: Sequential (A)

Work proceeds in strict dependency order. No parallelism. Rationale: first-time submissions have unpredictable external blockers (Apple enrollment approval, review queue, certificate issues). Sequential execution makes it easy to know exactly where you are and what's blocking you.

---

## Section 1 — Developer Account & App Store Connect Setup

**Goal:** Unblock all subsequent work. Nothing else can proceed without an active developer account and registered bundle ID.

### Steps

1. **Enroll in Apple Developer Program** at developer.apple.com — $99/year. Use your Apple ID. Approval takes 24–48h.
2. **Register Bundle ID** in the developer portal: `com.yoavsborovsky.pitchstar`. This is permanent — cannot be changed after submission.
3. **Create app in App Store Connect:**
   - Name: `PitchStar`
   - Primary language: English
   - Category: Games → Trivia
   - Pricing: Free (with in-app purchases)
4. **Create StoreKit products** in App Store Connect:
   - `pitchstar.premium.monthly` — $2.99/month
   - `pitchstar.premium.annual` — $19.99/year
   - Update the Xcode project's `.storekit` config to match these real product IDs (currently named `PitchTunes.storekit` — rename and update IDs).
5. **Generate distribution certificate + provisioning profile** via Xcode → Settings → Accounts → Manage Certificates. Use "Automatically manage signing" for simplest setup.

### Exit criteria
App exists in App Store Connect, bundle ID registered, both StoreKit products created, Xcode project builds against the distribution profile without signing errors.

---

## Section 2 — Database Expansion (FIFA 98–21)

**Goal:** Expand `songs.json` from ~200 songs to ~1,000 songs covering FIFA 98–21.

### Steps

1. **Format raw song data** — write `scripts/format_songs.py` that takes the raw song list (title — artist per line, grouped by FIFA year) and appends new entries to `songs.json`. Each entry follows the existing `Song` model:
   ```json
   {
     "id": "<uuid>",
     "title": "Song Title",
     "artist": "Artist Name",
     "fifa_years": [2006],
     "preview_url": "",
     "apple_music_id": "",
     "era": "golden"
   }
   ```
   Era assignment:
   - FIFA 98–05 → `"early"`
   - FIFA 06–16 → `"golden"`
   - FIFA 17–21 → `"modern"`

2. **Fetch preview URLs** — run the existing `scripts/enrich_songs.py`. It skips songs that already have a `preview_url` and fetches Apple Music preview URLs for all new entries. Runs at 2s/request to stay under iTunes API rate limits.

3. **Validate coverage** — `enrich_songs.py` prints coverage % at the end. Must be ≥70%. If below, flag the failing songs for Spotify fallback (see `ROADMAP.md`).

4. **Rebuild and validate** — rebuild the app, confirm `SongRepository` loads without errors, confirm free-tier filter (FIFA 06–16 / `"golden"` era) and premium filter (all songs) both work correctly.

### Exit criteria
`songs.json` contains FIFA 98–21 songs, ≥70% have `preview_url`, app builds and `SongRepository` loads correctly.

---

## Section 3 — Daily Challenge Content Pipeline

**Goal:** Pre-populate Firestore with Daily Challenge documents so the feature is live on day one.

### Steps

1. **Write `scripts/seed_daily_challenges.py`** — reads `songs.json`, randomly samples 10 song IDs per day, writes Firestore documents for 60 days starting from launch date. Document schema:
   ```json
   {
     "date": "2026-04-23",
     "song_ids": ["id1", "id2", "id3", "id4", "id5", "id6", "id7", "id8", "id9", "id10"],
     "version": 1
   }
   ```
   Document path: `dailyChallenges/YYYY-MM-DD`.

2. **Authenticate via Firebase Admin SDK** — download a service account key from Firebase Console → Project Settings → Service Accounts → Generate new private key. Store locally as `scripts/serviceAccountKey.json` (never commit — add to `.gitignore`).

3. **Run the script** — pre-populate 60 days before launch. Set a calendar reminder at day 45 to re-run for the next 60-day window.

4. **Verify Firestore rules** — confirm `firestore.rules` denies all client writes and allows reads on `dailyChallenges` only. Deploy rules via `firebase deploy --only firestore:rules`.

5. **Test on device** — in a debug build with real Firestore, confirm `DailyChallengeService` fetches the correct document and the quiz plays through correctly.

### Exit criteria
60 days of Daily Challenge documents exist in Firestore, Firestore rules deployed, confirmed working on device.

---

## Section 4 — Privacy Manifest

**Goal:** Satisfy Apple's required reason API declarations to avoid submission rejection.

### Steps

1. **Create `PrivacyInfo.xcprivacy`** in `FIFASongsQuiz/` and add it to the app target in Xcode. This is a structured plist file.

2. **Declare required reason APIs:**
   - `NSPrivacyAccessedAPICategoryUserDefaults` — reason `CA92.1` (app functionality: storing daily round count and stats)

3. **App Privacy disclosure in App Store Connect** — the app collects no user data. Fill in the "App Privacy" section as "Data Not Collected." Rationale: no user accounts, no PII, no analytics, no third-party advertising.

4. **Check third-party SDK manifests** — build the app and check Xcode's privacy report (Product → Archive → check for privacy warnings). Firebase SDK includes its own `PrivacyInfo.xcprivacy`; ensure it's included in the build.

### Exit criteria
App archives without privacy manifest warnings. App Privacy section completed in App Store Connect.

---

## Section 5 — App Store Assets

**Goal:** Complete all metadata and visual assets required for submission.

### App icon
Already present in `Assets.xcassets`. Verify all required sizes are present — Xcode will warn at archive time if any are missing.

### Screenshots
Required: 6.7" (iPhone 16 Pro Max). Recommended additionally: 6.5" (iPhone 14 Plus), 5.5" (iPhone 8 Plus).

Take screenshots from Xcode Simulator in the matching device configurations. Screens to capture (in this order):
1. Home screen — Daily Challenge CTA visible, streak counter
2. Quiz in progress — waveform + 4 answer tiles
3. Correct answer reveal — song info shown
4. End of Round score summary
5. Stats screen (premium) — demonstrates full-featured app

### Metadata
| Field | Value |
|-------|-------|
| Name | PitchStar |
| Subtitle | The Football Music Quiz |
| Description | 200–300 words. Lead with nostalgia hook ("Every FIFA soundtrack, one quiz"). Cover core loop (hear → guess → score), Daily Challenge, and premium features. End with a CTA. |
| Keywords | `football,soccer,music,quiz,soundtrack,FIFA,nostalgia,trivia,song,game` |
| Age rating | 4+ |
| Support URL | GitHub repo or simple landing page |
| Content rights | Declare: all audio is streamed via Apple Music API 30-second previews (licensed). No bundled audio files. |

### Exit criteria
All required screenshots uploaded, metadata complete, content rights declared, no missing fields flagged by App Store Connect.

---

## Section 6 — Final QA Pass

**Goal:** Confirm all flows work correctly on a physical device before archiving the release build.

### Test cases

| Flow | What to verify |
|------|---------------|
| Free user | Fresh install → 3 rounds play → paywall triggers on 4th → song pool is FIFA 06–16 only |
| Premium purchase | Sandbox purchase → unlimited rounds → full catalogue (FIFA 98–21) → Decade Mode, Stats, Catalog all unlock |
| Restore purchases | Delete app → reinstall → tap Restore → entitlement reinstated |
| Daily Challenge | Loads from Firestore → plays 10 songs → share card renders on iOS share sheet |
| Audio: airplane mode | Skip button appears mid-round — no score/streak penalty |
| Audio: missing URL | Song with no preview_url → Skip button appears |
| Audio: phone call | Audio pauses on call → resumes after |
| Stats persistence | Complete round → force-quit → reopen → stats correct |
| Decade Mode | Filter by each era → only correct-year songs appear |
| Onboarding | Fresh install → onboarding shows → subsequent launches skip it |
| Coverage | `songs.json` has ≥70% preview URL coverage (verify from enrich script output) |

### Exit criteria
All test cases pass on a physical iPhone running the release build.

---

## Section 7 — Submit for Review

### Steps

1. **Archive** — Xcode → Product → Archive. Scheme: Release. Destination: Any iOS Device.
2. **Upload** — Xcode Organizer → Distribute App → App Store Connect → Upload. Xcode handles signing.
3. **Complete App Store Connect** — attach screenshots, fill all metadata, select uploaded build under the version listing.
4. **Submit for review** — click "Submit for Review." First-time review: 1–3 days typical.
5. **Respond to review issues** — if rejected, fix the specified issue and resubmit. Common first-time rejections:
   - Missing privacy manifest entries
   - Missing support URL
   - Music content policy question (answer: Apple Music API licensed previews, no bundled audio)

### Exit criteria
App status shows "Waiting for Review" or "In Review" in App Store Connect.

---

## Section 8 — Post-Launch Monitoring

### Ongoing checks (first 2 weeks: daily; thereafter: weekly)

| Signal | Tool | Action threshold |
|--------|------|-----------------|
| Crash-free rate | Firebase Crashlytics | <99.5% → investigate immediately |
| Downloads | App Store Connect Analytics | Track against 10K/6-month target |
| Day-7 retention | App Store Connect Analytics | <25% → review quiz difficulty and Daily Challenge |
| Free→Premium conversion | App Store Connect → Proceeds | <3% → review paywall copy and trigger points |
| App Store rating | App Store Connect | <4.0 → triage 1–2 star reviews |
| User reviews | App Store Connect | Respond to every 1–2 star review within 24h |

### Daily Challenge continuity
The 60-day Firestore buffer provides ~2 months of content. Set a calendar reminder at day 45 to re-run `scripts/seed_daily_challenges.py` for the next window.

### Patch release process
For critical post-launch bugs: fix → archive → upload → submit for expedited review. Target <48h turnaround for P0 issues (audio playback broken, crash on launch, paywall not unlocking).

---

## Open Questions

- [ ] **Final bundle ID** — confirm `com.yoavsborovsky.pitchstar` before enrollment (permanent).
- [ ] **Support URL** — needs a live URL before submission. A GitHub Pages site or simple landing page is sufficient.
- [ ] **FIFA 22–24 songs** — deferred to post-launch. Database currently covers FIFA 98–21.
- [ ] **App preview video** — optional but recommended. Can be added post-launch without resubmission.
