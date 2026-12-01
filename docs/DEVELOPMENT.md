# Development

[简体中文](DEVELOPMENT.zh.md) · **English**

## Requirements

- Flutter 3.50 or newer
- Dart 3.13 or newer (`pubspec.yaml` uses `sdk: ^3.13.3`)
- Platform toolchains for the target you build
  (Xcode for macOS/iOS, Android SDK, Visual Studio for Windows, etc.)

## Run

```sh
flutter pub get

flutter run -d macos
# or: -d windows, -d linux, -d ios, -d android, -d chrome
```

macOS is the primary development target.

## Verify

```sh
flutter analyze
flutter test
```

Build and launch the desktop app:

```sh
flutter build macos --debug
open build/macos/Build/Products/Debug/roost.app
```

## Code generation

Drift table changes:

```sh
dart run build_runner build --delete-conflicting-outputs
```

Localization changes (`lib/l10n/app_en.arb`, `app_zh.arb`):

```sh
flutter gen-l10n
```

Generated localization files are written to `lib/l10n/`.

## Database policy

Both databases are on **schema v1**. This project deliberately has no migration
ladder:

- `ThoughtsDb` and `MetaDb` only implement `onCreate`;
- there is no `onUpgrade`, no wipe/rebuild branch and no version counter;
- when the schema changes, delete the local database files and let the app
  rebuild them;
- backups and sync snapshots are current-format only.

macOS data directory:

```text
~/Library/Containers/com.roost.app.roost/Data/Documents/
├── roost-meta.sqlite
├── roost-space-<id>.sqlite
└── roost-backups/
```

Reset locally:

```sh
pkill -f "MacOS/roost"
D=~/Library/Containers/com.roost.app.roost/Data/Documents
rm -f "$D"/roost-meta.sqlite* "$D"/roost-space-*.sqlite*
rm -rf "$D"/roost-backups
```

The next launch creates a fresh default space, the built-in "All" view and the
default mood group.

## Project layout

```text
lib/
├── main.dart              app entry
├── roost_app.dart         shell, navigation, startup bootstrap
├── data/
│   ├── database_provider.dart   DataStore / N-space orchestration
│   ├── thoughts_db.dart         per-space database + queries
│   ├── meta_db.dart             registry database
│   ├── features.dart            feature flag catalog
│   ├── backup*.dart             local backups
│   ├── sync/                    shared-folder sync
│   └── ...
├── pages/                 home, tags, calendar, insights, wander, settings
├── ui/                    cards, editor, attachments, locks
├── markdown/              parser, entities, renderer
├── settings/              app settings, lock session
└── l10n/                  ARB files and generated localizations
```

## Tests

```sh
flutter test                      # full suite
flutter test test/database_test.dart
flutter test test/sync_test.dart
flutter test test/markdown_test.dart
flutter test test/feature_flags_test.dart
```

The suite covers space isolation, CRUD, tags, calendar recurrence, views,
search filters, backups and import, sync merge/tombstones, Markdown parsing and
rendering, feature flags, and lock hashing.

## App icons

The source image is `tool/icon/app_icon.png`. Regenerate every platform asset
with:

```sh
tool/generate_icons.sh
```

This requires macOS (AppKit/CoreGraphics) and produces:

- iOS/macOS `AppIcon.appiconset` PNGs
- Android legacy, round and adaptive foreground icons
- Web PWA icons, maskable icons and favicon
- Windows multi-size `app_icon.ico`
- `linux/roost.png` for packaging

The README header icon (`docs/assets/icon.png`) is generated separately as a
tightly cropped rounded tile with transparent corners:

```sh
swift tool/generate_readme_icon.swift
sips -Z 256 docs/assets/icon.png --out docs/assets/icon.png
```

## Adding a feature flag

1. Add a `FeatureDef` in `lib/data/features.dart`;
2. add its label and description in
   `lib/pages/feature_flags_panel.dart`;
3. check `DataStore.instance.feature('your.key')` at the entry point;
4. no database change is required.

Users can also add arbitrary keys from **Settings → Features**.

## Documentation

- [Overview](OVERVIEW.md)
- [Feature flags](FEATURES.md)
- [Markdown](MARKDOWN.md)
- [Sync](SYNC.md)
