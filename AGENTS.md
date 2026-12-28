# Okey Defteri

Flutter score-keeping app for 101 Okey, Classic Okey and Americano (Android and Web). Features are in `README.md`, game rules in `docs/101-okey-kurallari.md`. Answer the owner in Turkish, short and plain. Commits are English Conventional Commits.

## Code

- Import `package:material_ui/material_ui.dart` instead of `flutter/material.dart`.
- UI text goes in every `lib/l10n/app_*.arb`, read with `context.l10n.sectionKey` (`Localization.current` where there is no context). `flutter gen-l10n` rebuilds the generated code, which is not in git. Colors come from the theme and `OkeyScoreColors`.
- Games are saved as JSON: new fields need a default in `fromJson`.
- Ads, purchases and the camera are Android only; check `isSupported`.
- Pro (`okey_defteri_pro`) is a one-time purchase that only removes ads. Camera scanning is free for everyone and marked Beta.
- Camera frames stay on the device, as the privacy policy says. After changing the ML Kit version or its ProGuard rules, test a release build.
- CI runs no checks, so run `flutter analyze` and `flutter test` before committing.

## Releases

- Raise the version and build number in `pubspec.yaml`, then push a `v*` tag: it goes to Play internal testing. `promote.yml` publishes that build to everyone.
- After a visible design change, run `python tool/store/build_images.py` and check `store/images/`. `store-listing.yml` sends the images and `store/store_listing.txt` to Google Play.
- The privacy policy is in the `kuyucu.dev` repository (`app/data/auth-content.ts`). New data collection, permissions or purchases need an update there and in Play Console Data safety.
