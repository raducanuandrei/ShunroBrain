# App Store Connect — Review Notes (Copy-Paste Template)

> Paste this into **App Store Connect → App Review Information → Notes** (satisfies all 6 required sections under Guideline 2.1, 2.3.1(a), and 2.5.19).

---

### 1. Screen Recording (Physical Device)
[Paste link to a 60–90s screen recording captured on your physical iPhone via TestFlight showing: app launch → UMP/ATT consent → Start Daily Workout → all 4 cognitive drills → Daily Results & Share Card → Stats tab → Practice tab → Settings language switcher.]

### 2. App Purpose Description
SHUNRO is a 100% offline, native SwiftUI daily cognitive training application designed for adults who want a calm, 4-minute daily mental ritual without subscriptions or account walls. Every calendar day, SHUNRO deterministically generates the exact same 4-round cognitive workout locally on-device (Ordered Memory Matrix, Speed Math, localized Stroop Color Trap, and millisecond Reflex Pulse), computes a 0–1000 Brain Index, tracks 7-day trends and a 28-day streak heatmap in SwiftData, and renders a shareable score card via SwiftUI ImageRenderer.

### 3. Access Instructions & Test Credentials
- **No login or account required.** All functionality is immediately accessible upon launch.
- **Daily Workout:** Tap "Start Daily Workout" on the Today tab to play all 4 timed rounds sequentially (1. Ordered Memory Matrix with per-board countdown, 2. Speed Math with per-equation countdown, 3. Color Trap Stroop with per-card countdown, 4. Reflex Pulse with 5 millisecond trials and decoy signals).
- **Practice Mode:** Tap any module card on Today or open the Practice tab (3 free runs/day, or watch an optional Rewarded Video ad to unlock 24h unlimited practice).
- **Languages:** Switch live between English, Japanese (日本語), Traditional Chinese (繁體中文), and Simplified Chinese (简体中文) via the Stats tab language pill or Settings → Language.
- **No hidden features or remote feature flags (Guideline 2.5.19):** Every feature is locally compiled and visible in this build.

### 4. External Services List
- **Google AdMob SDK (v12) & Google User Messaging Platform (UMP SDK v3):** Used solely to serve optional Rewarded Video ads, transition Interstitials, App Open ads, and cleanly separated Adaptive Banners on non-gameplay screens (Today, Stats, Practice, Results). No banner ads appear during timed gameplay.
- **No custom backend, no third-party analytics, no AI/LLM APIs, and no user account servers.** All gameplay data is stored locally on the user's device via Apple SwiftData and UserDefaults.

### 5. Regional Differences
SHUNRO functions identically across all supported regions with 4 built-in languages (EN, JA, ZH-Hant, ZH-Hans). In the EEA, UK, and Switzerland, Google UMP automatically displays the GDPR consent form before requesting ads, and users can modify consent anytime via Settings → Manage Ad Consent.

### 6. Regulated Industry Confirmation
SHUNRO is a general-audience casual cognitive training app and is NOT a medical device, clinical diagnostic tool, financial service, or gambling product.
