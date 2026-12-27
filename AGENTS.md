# AGENTS.md

Guidance for AI coding agents working on Okey Defteri, a Flutter score-keeping app for 101 Okey, Classic Okey and Americano. See `README.md` for the feature overview and `docs/101-okey-kurallari.md` for the game rules.

The owner writes in Turkish: answer in Turkish, short and plain. Code comments and `debugPrint` messages are mostly Turkish; commit messages are English Conventional Commits (`feat:`, `fix:`, `ci:`, `chore:`).

## Commands

```bash
flutter pub get
flutter analyze            # must be clean
flutter test               # must pass
flutter build web          # run after touching dependencies or platform code
flutter build apk --debug
```

- CI uses Flutter 3.50.3 and JDK 21. Release builds need JDK 21: with JDK 17, Android lint crashes on `camera_android_camerax`.
- CI does not run analyze or tests, so run both locally before every commit.
- Without `android/key.properties`, a local release build is unsigned. That is expected.

## Hard rules

1. **Never push, tag, publish or merge without the owner's explicit approval for that action.** A `v*` tag starts a release.
2. **Do not change `version` in `pubspec.yaml` unless asked.**
3. **Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.**
4. **No hardcoded user-facing text.** Add every key to both `assets/lang/tur.json` and `assets/lang/eng.json`, and read it with `Localization.t('section.key', args: [...])`. A missing key shows the key itself on screen.
5. **No hardcoded colors.** Use `Theme.of(context).colorScheme` and `OkeyScoreColors.of(context)`. Use `AppTheme.tabularFigures` for scores and other numbers.
6. **Android and Web must both build.** There is no iOS target. Ads, purchases and the camera exist only on Android: check the service's `isSupported` before using them.
7. **Do not touch signing or the AdMob App ID.** The ID in `AndroidManifest.xml` is the one in use; the `admobAppId` placeholders in `android/app/build.gradle.kts` are not referenced.
8. **Never commit secrets.** This repository is public. Keystore and service account data live in GitHub Secrets.

## Architecture

There is no state management package. Services in `lib/services/` are static classes that expose `ValueNotifier`s, and `main.dart` initializes them in order. Local data lives in `shared_preferences`; signed-in users also sync games to the Supabase table `okey_games`.

| Area | Where |
|---|---|
| Games, rules, scores | `lib/models/`; saved as JSON, so new fields need a default in `fromJson` |
| 101 / Classic game | `lib/screens/game_screen.dart` |
| Americano | `lib/screens/americano_game_screen.dart` |
| Ads and consent (UMP) | `lib/services/ad_service.dart` |
| Pro purchase | `lib/services/purchase_service.dart` |
| Telemetry and error logs | `lib/services/telemetry_service.dart`; respects the user's setting |

### Katlamalı (progressive opening)

An option of 101 games (`GameRules.isKatlamali`), not a separate `GameMode`. The threshold starts at 101 and never goes below it. When someone opens with N points it becomes N + 1. A new round or undoing a round resets it.

### Pro and ads

- Product ID: `okey_defteri_pro`, a one-time purchase (not consumable, not a subscription). The price always comes from Google Play; never write it in the app.
- Pro only removes ads. Do not promise anything else in the app or in store texts.
- Release builds use real ad units; debug and profile builds use Google's test units.
- "Product not found" and "Google Play unreachable" are separate results with separate messages. Keep them apart.

### Camera tile scanner

Pipeline: `MlKitTileDetector` (cleans the frame with `eraseTileMarks`, runs OCR, then `tile_parser.dart` turns the text into tiles) → `TileTracker` (stabilizes results across frames) → `TileScannerScreen`.

- Free and unlimited for everyone. Open it with `TileScannerScreen.open` after checking `TileScannerScreen.isSupported`, and show `BetaBadge` next to every entry point.
- Runs fully on the device. Frames are never saved or uploaded, and the privacy policy says so.
- It reads numbers 1–13 only, not colors.
- OCR often joins neighbouring tiles ("789") or reads one tile twice. `splitIntoTiles` and `isSameTile` handle this; run `test/tile_parser_test.dart` after changing them.
- Detections outside the visible preview are dropped, otherwise unseen tiles would be added to the total.
- To swap the recognition engine, implement `TileDetector`.
- Keep the ML Kit rules in `android/app/proguard-rules.pro`. After changing them or the ML Kit version, test a minified release build, not only debug.

## Releases

1. Raise the version and build number in `pubspec.yaml`. Google Play rejects a build number that was already uploaded.
2. Push a `v*` tag. `release.yml` publishes to the Play **internal** track, a Vercel preview and a GitHub pre-release.
3. The owner tests that build, then runs `promote.yml` by hand with the tag. It moves the same build to production without rebuilding, then updates the live web app and the GitHub release.

Gemini writes the release notes. If it fails, `.github/RELEASE_FALLBACK_PLAYSTORE.md` is used and the release continues.

## Store listing

`tool/store/build_images.py` renders the app's real screens into `store/images/`; the texts are in `store/store_listing.txt`. See "Store images" in `README.md` for the commands.

- After a change that is visible in these images (screens, theme, texts), regenerate them, look at the result and include them in the change. A stale image shows an app that no longer exists.
- When a screen is added, renamed or restructured, update `tool/store/capture_test.dart` too. A new emoji must also be added to `tool/store/noto_emoji.ttf`, otherwise it renders as a box.
- `store-listing.yml` sends the listing to Google Play. `preview` changes nothing; `publish` needs the owner's explicit approval. Publish images together with the app version they show.

## Privacy

The privacy policy, terms and account deletion pages live in the separate `kuyucu.dev` repository (`app/data/auth-content.ts`, 7 languages); the app links to `https://kuyucu.dev/auth/<tr|en>/privacy`. The app targets users aged 16 and over.

If a change collects new data or adds a permission, SDK or purchase, tell the owner that the policy and the Play Console Data safety form need an update too.
