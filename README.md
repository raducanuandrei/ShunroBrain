# SHUNRO — Daily 4-Minute Brain Workout (iOS · SwiftUI · AdMob)

Aesthetics: Japanese Zen Editorial (`#F7F5F0` Washi, `#FFFFFF` cards, `#E24A33` Vermilion, `#3B7A57` Sage, `#3D5A80` Indigo, `#D99116` Ochre).  
Languages: **English (`en`)**, **Japanese (`ja`)**, **Traditional Chinese (`zh-Hant`)**, **Simplified Chinese (`zh-Hans`)**.  
Server/Hosting Cost: **\$0** (100% offline SwiftUI + SwiftData + deterministic daily challenges + free GitHub Pages for legal/app-ads.txt).

---

## 1. Conectare AdMob Production IDs (2 minute)

1. În **Google AdMob Console**, creează aplicația iOS **SHUNRO** și generează 4 Ad Units:
   - **Banner** (Adaptive Banner)
   - **Interstitial**
   - **Rewarded**
   - **App Open**
2. Înlocuiește `GADApplicationIdentifier` în `project.yml` (linia ~84) cu **AdMob App ID**-ul tău real (`ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`).
3. Deschide `ShunroBrain/Monetization/AdConfig.swift`:
   - Lipește cele 4 Ad Unit IDs în `prodBannerID`, `prodInterstitialID`, `prodRewardedID`, `prodAppOpenID`.
   - Schimbă `useProductionIDsInRelease = true`.
4. În `docs/app-ads.txt`, înlocuiește `pub-0000000000000000` cu Publisher ID-ul tău AdMob.

> **Important:** Build-urile `#if DEBUG` folosesc întotdeauna Google Test IDs oficiale pentru a proteja contul AdMob de trafic invalid.

---

## 2. Hosting Gratuit (\$0) pentru Privacy Policy, Support & `app-ads.txt`

1. Urcă folderul `ShunroBrain` într-un repo GitHub public (ex. `github.com/<user>/ShunroBrain`).
2. În GitHub Repo → **Settings → Pages → Source: Deploy from a branch → `main` / `/docs`**.
3. Actualizează URL-urile în `ShunroBrain/Monetization/AdConfig.swift` (`privacyPolicyURL` și `supportURL`) dacă username-ul GitHub diferă de `novaprtech`.
4. În **App Store Connect**, completează:
   - **Marketing URL:** `https://<user>.github.io/ShunroBrain/`
   - **Privacy Policy URL:** `https://<user>.github.io/ShunroBrain/privacy-policy.html`
   - **Support URL:** `https://<user>.github.io/ShunroBrain/support.html`
   *(Notă: pentru ca AdMob să valideze `app-ads.txt`, URL-ul Developer Website din App Store Connect trebuie să ducă la rădăcina unde există `/app-ads.txt` — adică un repo `<user>.github.io` sau un domeniu propriu.)*

---

## 3. Build & Upload în App Store Connect prin Codemagic (Fără Mac)

1. În **App Store Connect**:
   - Creează o aplicație nouă cu Bundle ID `com.novaprtech.shunro` (sau schimbă-l în `project.yml` și `codemagic.yaml`).
   - Notează numeric **Apple ID** (App Information → Apple ID) și pune-l în `codemagic.yaml` → `APP_STORE_APPLE_ID`.
   - Generează o cheie API în **Users and Access → Integrations → App Store Connect API** (rol `App Manager` sau `Admin`).
2. În **Codemagic**:
   - Conectează repository-ul GitHub `ShunroBrain`.
   - Mergi la **Teams → Integrations → App Store Connect**, adaugă cheia `.p8` (Key ID + Issuer ID) și numește integrarea exact **`ShunroAppStoreConnect`** (ca în `codemagic.yaml`).
   - Rulează mai întâi workflow-ul **`ios-compile-check`** (verificare rapidă de compilare) sau direct **`ios-app-store`** pentru build semnat + upload automat în TestFlight / App Store Connect!

---

## 4. App Store Review Notes recomandate (pentru aprobare rapidă)

> *"SHUNRO is a 100% native SwiftUI & SwiftData cognitive training app running completely offline with four interactive daily drills (Memory Matrix, Speed Math, Color Trap, and Reflex Pulse), deterministic daily challenges, Swift Charts analytics, a 28-day streak heatmap, native haptics, local notifications, shareable ImageRenderer score cards, and 4 built-in languages (EN, JA, ZH-Hant, ZH-Hans). All AdMob placements comply with Apple ATT and Google UMP GDPR consent, and no banner ads are shown during active timed gameplay."*

## 5. App Privacy Questionnaire (App Store Connect)
- **Data Used to Track You:** Device ID *(via Google AdMob SDK, only if user grants ATT)*.
- **Data Not Linked to You:** Device ID, Advertising Data / Product Interaction *(Third-Party Advertising — Google AdMob)*.
- **All game scores & history:** Stored locally on-device only (not collected).
