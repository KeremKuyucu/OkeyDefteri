<div align="center">

<img src="assets/images/logo_foreground.webp" alt="Okey Defteri Logo" width="120"/>

# Okey Defteri

A modern Flutter score-keeping app for physical **101 Okey**, **Classic Okey**, and **Americano** matches, built with **Material Design 3 / Material You**. Track scores in real time, calculate remaining tiles effortlessly, and analyze long-term player performance.

<a href="https://play.google.com/store/apps/details?id=com.keremkuyucu.okey_defteri">
  <img alt="Get it on Google Play" src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" height="70" />
</a>

<br/><br/>

<img src="store/feature_graphic_1024x500.png" alt="Okey Defteri Feature Graphic" width="720"/>

</div>

## 📸 Screenshots

<table>
  <tr>
    <td align="center"><b>Home</b><br/><img src="store/screenshots/home.png" alt="Home Screen" width="220"/></td>
    <td align="center"><b>New Game</b><br/><img src="store/screenshots/new_game.png" alt="New Game Screen" width="220"/></td>
    <td align="center"><b>Game Table</b><br/><img src="store/screenshots/game.png" alt="Game Table" width="220"/></td>
  </tr>
  <tr>
    <td align="center"><b>Scoreboard</b><br/><img src="store/screenshots/game_scoreboard.png" alt="Scoreboard" width="220"/></td>
    <td align="center"><b>Score History</b><br/><img src="store/screenshots/score_history.png" alt="Score History" width="220"/></td>
    <td align="center"><b>Past Games</b><br/><img src="store/screenshots/past_games.png" alt="Past Games" width="220"/></td>
  </tr>
  <tr>
    <td align="center"><b>Career Profiles</b><br/><img src="store/screenshots/career.png" alt="Career Profiles" width="220"/></td>
    <td align="center"><b>Game Rules</b><br/><img src="store/screenshots/game_rules.png" alt="Game Rules" width="220"/></td>
    <td align="center"><b>Settings & Theme</b><br/><img src="store/screenshots/settings.png" alt="Settings Sheet" width="220"/></td>
  </tr>
</table>

## ✨ Features

### 🎮 3 Game Modes, 4 Configurations
- **101 Okey (2v2 Teams):** Clean 4-player table layout with one-tap penalties, finishes, bulk round-end entry, and optional target score limits.
- **Americano (Team & Solo):** Supports both **2v2 Team** and **Solo** modes, complete with a built-in 12-round progression guide and dedicated Americano scoring.
- **Classic Okey:** Streamlined scoring for Normal (`-1`), Okey Finish (`-2`), Double (`-2`), and Double + Okey (`-4`).

### ➕ Comprehensive Score Types
| Penalty / Finish | Points |
|---|---|
| Discarded Playable Tile (Islek) | +101 |
| Discarded Okey | +101 |
| Okey Taken | +101 |
| Wrong Hand Opened | +101 |
| Couldn't Open | +202 |
| Thrown Tile Taken | Tile (1–13) × 10 (× 20 if receiver is Double) |
| Tiles Left in Hand | Manual or Tile Calculator |
| Normal / Hand / Okey Finish | −101 / −202 |
| Okey + Hand Finish | −404 |
| Opponents' Penalties | ×2 each for an Okey, Hand or Double finish (Okey + Hand: ×4) |

### 🧮 Smart Tile Calculator
Tap tiles **1–13** to sum remaining hand points, remove individual tiles via chips, and toggle the **Double (×2)** modifier on a player card with subtle haptic feedback.

### 📊 Career, Statistics & Match Archive
- **Career Profiles:** Long-term player records tracking total wins, win rate, and average score.
- **Statistics:** Per-player penalty breakdown, cumulative round-by-round **score trend chart**, and team comparisons.
- **Past Games & Sharing:** Active games auto-save locally; resume unfinished matches, inspect round-by-round breakdowns, or share visual match summary cards.

### 🎨 Material You Theming & Localization
- Built with **Material Design 3** (`material_ui`) and **Android 12+ Dynamic Color** (`dynamic_color`).
- 4 curated seed palettes (Felt Green, Lavender, Ocean Blue, Terracotta) and System / Light / Dark modes.
- Full **English (`eng`)** and **Turkish (`tur`)** localization switchable at runtime.

### 💾 Offline-First & Cloud Backup
- Works completely offline using local persistence (`shared_preferences`).
- Optional cloud backup and restore via Supabase authentication.

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| Framework | [Flutter](https://flutter.dev/) (Dart `>=3.12.0`) |
| Design System | Material Design 3, `material_ui`, `dynamic_color` |
| Local Storage | `shared_preferences` |
| Backend / Auth | `supabase_flutter` |
| Networking | `http` |
| Audio & Haptics | `audioplayers`, `vibration` |
| Sharing | `share_plus` |
| Ads | `google_mobile_ads` |
| Versioning | `package_info_plus` |

## 📂 Project Structure

```text
lib/
├── main.dart                          # Entry point, DynamicColorBuilder + theme wiring
├── models/                            # Game, player, score and rule models
├── services/                          # Storage, cloud, auth, career, l10n, settings, share, ads, telemetry
├── theme/                             # M3 color schemes, seed palettes, OkeyScoreColors extension
├── screens/                           # Home, new game, game, Americano, history, past games, stats, career, rules
└── widgets/                           # Player cards, score/tile dialogs, trend chart, settings sheet, etc.

assets/
├── lang/                              # Localization JSON files (eng.json, tur.json)
├── sounds/                            # UI sound effects
└── images/                            # In-app WebP logo (logo_foreground.webp)

store/
├── icons/                             # Launcher icon sources (logo.png, logo_adaptive_foreground.png)
├── screenshots/                       # README screenshots
├── images/                            # Play Store screenshots and feature graphics (tr, en)
├── feature_graphic_1024x500.png       # Turkish feature graphic source (1024x500)
└── store_listing.txt                  # Play Store descriptions (EN / TR)

tool/store/                            # Renders store images from the app's own screens
```

## 🚀 Getting Started

```bash
# Clone the repository
git clone https://github.com/KeremKuyucu/OkeyDefteri.git
cd OkeyDefteri

# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Static analysis
flutter analyze
```

### Store images

No device is needed; the scripts render the app's real screens. They require Python with Pillow, and Chrome or Edge.

```bash
# Play Store screenshots and feature graphics -> store/images/
python tool/store/build_images.py

# README screenshots -> store/screenshots/
python tool/store/build_images.py screenshots
```

Headlines are in `tool/store/captions.json`.

## 📦 Releases

- **Google Play:** [Okey Defteri on Google Play Store](https://play.google.com/store/apps/details?id=com.keremkuyucu.okey_defteri)
- **Testing:** Pushing a `v*` tag builds the app and publishes it to the Google Play internal track, a Vercel preview, and a GitHub pre-release.
- **Production:** Run the **Promote to Production** workflow in GitHub Actions with the tested tag to release that build on Google Play, the live web app, and GitHub.
- **Store listing:** Run the **Okey Defteri – Update Store Listing** workflow to sync `store/store_listing.txt` and `store/images/` with Google Play. It only sends what changed; `preview` lists the differences first.

---

*Developed by [Kerem Kuyucu](https://github.com/keremkuyucu)*
