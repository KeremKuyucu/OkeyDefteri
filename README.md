# 🎴 Okey Defteri

A Flutter score-keeping app for physical Okey 101 games, built on **Material Design 3 / Material You**. Track scores in real time, analyze player and team performance, and enjoy dynamic nicknames that react to how the game unfolds.

Built entirely with AI assistance for personal use during real-life Okey matches.

<a href="https://play.google.com/store/apps/details?id=com.keremkuyucu.okey_defteri">
  <img alt="Get it on Google Play" src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" height="70" />
</a>

## ✨ Features

### 🎮 Live Match Tracking
- 4-player table layout (Team 1 vs Team 2, or individual) with a clean M3 game board.
- Tap a player card to add a score, long-press to undo the last entry.
- Bottom app bar with score history, statistics and end-game actions, plus a primary **Next Round** extended FAB.
- Americano game mode with its own scoring rules and penalty dialogs.

### ➕ Comprehensive Score Types
| Penalty / Bonus | Points |
|---|---|
| İşlek Attı (Threw Islek) | +101 |
| Okey Attı (Threw Okey) | +101 |
| Okeyini Aldılar (Okey Taken) | +101 |
| Yanlış El Açtı (Wrong Hand) | +101 |
| Açamadı (Couldn't Open) | +202 |
| Attığı Taşı Aldılar (Tile Taken) | Manual |
| Elde Kalan Taşlar (Tiles Left) | Manual (with built-in calculator) |
| Normal / Elden / Okey Finish | −101 |
| Okey + Elden Finish | 2× bonus |

### 🧮 Tile Calculator
Tap tiles **1–13** to add them to the running total, remove individual tiles via chips, and use quick chips for Americano bonuses (`+30` / `+50`) or the `202` can't-open penalty. Supports the **Çiftli (Double)** modifier for `×2` scoring and gives subtle haptic feedback when vibration is enabled.

### 📊 In-Depth Statistics
- Per-player penalty breakdown, win counts, and error analysis.
- Cumulative round-by-round **score trend chart**.
- Team-level score comparison and score-type leaderboards.
- **Career** screen with long-term player profiles and best-partner synergy.

### 😈 Dynamic Nicknames
Each player earns a context-aware nickname that changes every round based on their performance (early / mid / late game logic). Nicknames can be toggled on/off and come in a *toxic* variant for those who appreciate colorful language.

### 🎨 Material You Theming
- Real Material Design 3 (`useMaterial3`) with tonal surfaces and true dark mode.
- **Dynamic color** on Android 12+ via `dynamic_color`, generated from the system wallpaper.
- Fallback seed palettes when dynamic color is off or unsupported: Felt Green (default), Lavender, Ocean Blue and Terracotta.
- Theme mode selector (System / Light / Dark) with a live preview in Settings; all choices persist across launches.
- Score highlight colors (`OkeyScoreColors` theme extension) are harmonized with the active color scheme.
- New adaptive, themed (monochrome) and splash-screen icons for Android, plus a Material You loading screen on web.

### 🌐 Multi-Language Support
- English (`eng`) and Turkish (`tur`) via JSON-based localization files.
- Language can be switched at runtime from Settings.

### 💾 Auto-Save, Cloud Backup & Game History
- Active games are persisted locally (`SharedPreferences`) on every action.
- Browse, resume, share or delete past games from the Past Games screen.
- Cloud backup/restore through Supabase authentication.

### 📡 Anonymous Telemetry
- Optional daily ping (UUID + timestamp) to track app usage count. Contains no personal data and can be disabled in Settings.

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| Framework | [Flutter](https://flutter.dev/) (Dart) |
| Design System | Material Design 3, `dynamic_color` |
| Local Storage | `shared_preferences` |
| Backend / Auth | `supabase_flutter` |
| Networking | `http` |
| Audio | `audioplayers` |
| Haptics | `vibration`, `HapticFeedback` |
| Sharing | `share_plus` |
| Ads | `google_mobile_ads` |
| Versioning | `package_info_plus` |
| Links | `url_launcher` |
| Identity | `uuid` |
| Icons | `flutter_launcher_icons` |

## 📂 Project Structure

```
lib/
├── main.dart                          # Entry point, DynamicColorBuilder + theme wiring
├── models/                            # Game, player, score and rule models + nickname engine
├── services/
│   ├── settings_service.dart          # Preferences (theme, dynamic color, palette, sound, vibration, language)
│   ├── storage_service.dart           # Local game persistence
│   ├── cloud_service.dart             # Cloud backup / restore
│   ├── auth_service.dart              # Authentication
│   ├── career_service.dart            # Long-term player profiles
│   ├── localization_service.dart      # JSON-based i18n engine
│   ├── share_service.dart             # Game sharing
│   ├── ad_service.dart                # AdMob integration
│   └── telemetry_service.dart         # Anonymous telemetry
├── theme/
│   └── app_theme.dart                 # M3 color schemes, seed palettes, OkeyScoreColors extension
├── screens/                           # Home, new game, game, Americano, history, past games, stats, career, rules
└── widgets/                           # Player cards, score/calculator dialogs, trend chart, settings sheet, etc.

assets/
├── lang/                              # Localization JSON files (eng.json, tur.json)
├── sounds/                            # UI sound effects
└── images/                            # App logo and launcher icon sources
```

## 🚀 Getting Started

### 📲 Download
Install the app directly on your Android device from Google Play:

<a href="https://play.google.com/store/apps/details?id=com.keremkuyucu.okey_defteri">
  <img alt="Get it on Google Play" src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" height="60" />
</a>

---

### 💻 Building from Source

#### Prerequisites
- Flutter SDK (`^3.12.0`)
- Android emulator or a physical device (web is also supported)

#### Installation

```bash
# Clone the repository
git clone https://github.com/KeremKuyucu/OkeyDefteri.git
cd OkeyDefteri

# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Static analysis and tests
flutter analyze
flutter test
```

## 💡 Quick Tips

| Action | How |
|---|---|
| Add a score | Tap a player card |
| Undo last score | Long-press the player card |
| Calculate remaining tiles | Use the calculator icon inside the score dialog |
| Double scoring (Çiftli) | Toggle the ×2 chip on a player card |
| Change theme / colors | Settings → Appearance |
| Switch language | Settings → Language |
| Back up your games | Settings → Cloud Backup |

## 📦 Releases

- **Google Play:** [Okey Defteri on Google Play Store](https://play.google.com/store/apps/details?id=com.keremkuyucu.okey_defteri)
- **GitHub Releases:** Releases are automatically built and published to GitHub Releases, Vercel (web) and Google Play Console by GitHub Actions when a version tag (e.g. `v2.0.0`) is pushed. Release notes are generated with the Gemini API.

## 📄 License

This project is for personal use. See the repository for details.

---

*Developed by [Kerem Kuyucu](https://github.com/keremkuyucu)*
