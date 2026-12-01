# Roost

[简体中文](README.zh.md) · **English**

Roost is a local-first journaling and note-taking app built with Flutter.
Each space is a self-contained SQLite database, and everything — thoughts,
tags, calendar, attachments and preferences — stays on your device. No
account, no cloud service.

## What it does

- **Spaces** — independent databases, with cross-space views
- **Thoughts** — Markdown, tags, attachments, comments, reactions, pin,
  favorites, archive and trash
- **Calendar** — lunar dates, recurring events, local reminders and todos
- **Review** — search, insights, wander and yearly review
- **Data** — local backups, JSON/Markdown/CSV import & export, optional
  shared-folder sync
- **Feature flags** — every database decides which modules it needs

## Run

Requires Flutter 3.50+ / Dart 3.13+.

```sh
flutter pub get
flutter run -d macos      # or: windows, linux, ios, android, web
flutter test
```

## Documentation

- [Overview](docs/OVERVIEW.md) — product, data model and architecture
- [Development](docs/DEVELOPMENT.md) — build, test, code generation, reset
- [Feature flags](docs/FEATURES.md) *(中文)*
- [Markdown](docs/MARKDOWN.md) *(中文)*
- [Multi-device sync](docs/SYNC.md) *(中文)*

## License

Roost is released under the [MIT License](LICENSE), © 2026 0x574859.

You are free to use, copy, modify, merge, publish, distribute, sublicense and
sell copies of the software, provided the copyright notice and permission
notice are included in all copies or substantial portions. The software is
provided “as is”, without warranty of any kind.
