<p align="center">
  <img src="docs/assets/icon.png" width="128" height="128" alt="Roost icon">
</p>

<h1 align="center">Roost</h1>

<p align="center">
  <a href="README.zh.md">简体中文</a> · <b>English</b>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-3DA639"></a>
  <img alt="Dart 3" src="https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white">
  <img alt="Flutter 3" src="https://img.shields.io/badge/Flutter-3-02569B?logo=flutter&logoColor=white">
</p>

> Vibe coded with DeepSeek V4.1 Flash 1214 / OpenCode / HITL

Roost is a local-first journaling and note-taking app built with Flutter.
Each space is a self-contained SQLite database, and everything — thoughts,
tags, calendar, attachments and preferences — stays on your device. No
account, no cloud service.

## What it does

- **Spaces** — independent databases, with cross-space views
- **Thoughts** — Markdown, tags, attachments, comments, reactions, pin,
  favorites, archive and trash
- **To-dos & timeline** — standalone tasks with due dates, plus a dated
  timeline that mixes thoughts, to-dos and calendar events
- **Calendar** — lunar dates, recurring events and local reminders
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
- [Feature flags](docs/FEATURES.md)
- [Markdown](docs/MARKDOWN.md)
- [Multi-device sync](docs/SYNC.md)

## License

Roost is released under the [MIT License](LICENSE), © 2026 0x574859.

You are free to use, copy, modify, merge, publish, distribute, sublicense and
sell copies of the software, provided the copyright notice and permission
notice are included in all copies or substantial portions. The software is
provided “as is”, without warranty of any kind.
