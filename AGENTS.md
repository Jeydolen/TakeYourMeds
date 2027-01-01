# AGENTS.md

Guidance for agents working in this Flutter app (`take_your_meds`).

## Toolchain

- Requires **Flutter 3.50+ / Dart SDK `^3.12.0`** (pinned by `awesome_notifications ^1.0.0`). CI uses the `stable` channel.
- Setup/verify:
  ```bash
  flutter pub get
  flutter analyze          # must stay at 0 errors/warnings
  flutter test             # full suite
  flutter test test/common/utils_test.dart   # single test file
  ```

## material_ui, not package:flutter/material.dart

- This app targets Flutter 3.50+, where `package:flutter/material.dart` is deprecated. Import **`package:material_ui/material_ui.dart`** instead (see `lib/main.dart`, `test/widgets/material_ui_packages_test.dart`).
- `flutter_calendar_carousel` and `flex_color_picker` are built directly on `material_ui`; the old legacy-Material shim was removed. Don't reintroduce a `LegacyMaterialScope`/Theme bridge.

## Drift database

- Schema lives in `lib/data/app_database.dart`; the generated `app_database.g.dart` **is committed**. After changing tables, run `dart run build_runner build` and commit the regenerated file.
- The schema deliberately mirrors the older sqflite schema for compatibility with existing user databases: `dose` is REAL, `date` is nullable TEXT, `uid` has **no UNIQUE constraint**, legacy color `-1` means "none" (normalized to `null` by `MedRepository`). Legacy-schema migration tests are in `test/data/app_database_test.dart` — don't "clean up" nullability or constraints without keeping that contract.

## State & architecture

- Riverpod providers: `lib/data/providers.dart`; repositories: `lib/data/repositories.dart`.
- Events are streamed as date-window `StreamProvider` families keyed by `(start, end)`; a global all-events provider was deliberately removed for performance. Keep queries bounded per consumer.
- Reminders use `awesome_notifications` + `awesome_notifications_schedules` native scheduling (survive app close, XDG autostart on Linux) — never schedule with in-process timers. `awesome_notifications` also exports a `NotificationHandler` typedef that collides with the app's own class; `main.dart` imports it with `hide NotificationHandler`.

## Tests

- Widget tests that render `EasyLocalization` need both `SharedPreferences.setMockInitialValues({})` and `rootBundle.evict('assets/translations/en.json')` in `setUp` (the asset cache otherwise leaks and later tests hang). See `test/widget_test.dart`.
- Translations live in `assets/translations/` (`en.json`, `fr.json`) — new user-facing strings must be added to both.

## Android builds

- The Gradle wrapper binaries are intentionally not committed. If `android/gradlew` or the wrapper jar is missing: `flutter create --platforms=android --no-pub .` (keeps `pubspec.lock` untouched).
- Signed release builds need `android/key.properties` + a keystore (CI injects them from `KEYSTORE_BASE64`/`KEY_PROPERTIES` secrets, tags only).

## CI & releases

- `.github/workflows/build.yml` builds Android/Windows/Linux on pushes and PRs to **master** (the default branch).
- `.github/workflows/release.yml` runs on `v*.*.*` tags and **fails unless the `version:` in `pubspec.yaml` matches the tag** (minus the `v` prefix, `+build` suffix stripped).