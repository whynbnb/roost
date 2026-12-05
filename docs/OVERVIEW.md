# Overview

[简体中文](OVERVIEW.zh.md) · **English**

Roost is a local-first journaling and note-taking app. This document covers
what the app does, how the data is organized, and the intentional boundaries.
For build and test instructions see [DEVELOPMENT.md](DEVELOPMENT.md).

## Design principles

- **Local-first.** No account, server or cloud dependency.
- **Spaces are peers.** Every space is a complete, standalone SQLite file.
  There is no "primary space" and no data copied between spaces for views.
- **One database file, one owner.** A space can be copied, backed up or synced
  without touching the others.
- **Schema starts at v1.** The database is treated as a greenfield format:
  there is no migration ladder. When the schema changes, the app is expected to
  rebuild from scratch rather than carry upgrade code.
- **Features are optional per space.** A key-value flag table lets each space
  hide modules it does not need.

## Feature map

| Area | Highlights |
| --- | --- |
| Spaces | Create, rename, recolor, delete; cross-space views |
| Thoughts | Markdown, tags and advanced tag groups, attachments, comments, reactions, pin, favorites, archive, trash |
| Search | Current-space and global search, keyword highlight |
| Calendar | Monthly view, lunar dates and solar terms, recurring events, local reminders |
| To-dos | Standalone tasks with due dates, priorities, completion, reminders and optional thought links |
| Timeline | Thoughts placed on a date, merged with to-dos and calendar events |
| Review | Insights, heatmap, wander, yearly review |
| Writing | Templates, drafts, paste/drop attachments, audio recording |
| Data | Local backups, JSON/Markdown/CSV export, import, orphan cleanup |
| Sync | Full-snapshot sync through a shared folder, LWW merge |
| Security | Optional app lock, per-thought private lock |
| Feature flags | 32 per-space switches, plus arbitrary key-value entries |

## Data architecture

```text
DataStore
├── MetaDb (roost-meta.sqlite)
│   ├── space_records        registered spaces
│   ├── view_records         views and filters
│   ├── view_space_links     view ↔ space relations
│   ├── meta_settings        current space/view, sync state
│   └── meta_tombstones      propagation of deletions
│
└── ThoughtsDb × N (roost-space-<id>.sqlite)
    ├── thoughts, tags, tag_categories, thought_tags
    ├── entry_templates, attachments, attachment_blobs
    ├── comments, reactions, drafts
    ├── todos
    ├── event_types, event_statuses, calendar_events, calendar_settings
    ├── feature_flags
    └── sync_tombstones, sync_states
```

### Meta database

The meta database only keeps the registry and read-layer configuration:
which spaces exist, which views exist, which spaces each view covers, and
which space/view is currently selected. It never stores thoughts or calendar
content.

### Space database

Each space owns its full dataset:

- thoughts and their day, timestamps, flags, Markdown content and optional
  timeline date;
- normal tags and grouped/advanced tags;
- templates, attachments and attachment blobs;
- comments and reactions;
- to-dos with due date, priority and optional linked thought;
- calendar event types, statuses and events;
- drafts;
- feature flags;
- sync bookkeeping.

Every synced record carries a stable `uid` and an `updated_at` timestamp.
SQLite triggers advance `updated_at` on update; deletes write tombstones.

## Schema policy

Current schema version: **1** for both databases.

- Only `onCreate` exists. There are no upgrade branches, no column-by-column
  migrations and no version counter growth.
- The app is built around the idea that the format can be reset during
  development. Existing local files are expected to be deleted when the schema
  changes.
- Backups and sync snapshots are current-format only. Older formats are not
  imported.

On macOS the data lives in:

```text
~/Library/Containers/com.roost.app.roost/Data/Documents/
├── roost-meta.sqlite
├── roost-space-<id>.sqlite
└── roost-backups/
```

## Feature flags

Every space has a `feature_flags(key, value, updated_at)` table. Keys are
plain strings; booleans use `1`/`0`. The catalog in `lib/data/features.dart`
only supplies defaults, groups and UI labels — adding a flag does not require a
database migration. Keys outside the catalog can be added from
**Settings → Features** and are preserved as-is.

See [FEATURES.md](FEATURES.md) for the full catalog and integration points.

## Multi-device sync

Sync is an optional shared-folder transport, not a server:

```text
<sync-root>/
├── meta/<deviceId>/<timestamp>.json
├── spaces/<spaceId>/<deviceId>/<timestamp>.json
├── blobs/<sha256>
└── .sync/<deviceId>-applied.json
```

- each device writes only its own subdirectory;
- a sync first imports unapplied snapshots from other devices, then writes its
  merged state so relay devices can forward changes;
- conflicts use last-write-wins on `updated_at`, with normalized JSON as a
  deterministic tie-breaker;
- deletions propagate through tombstones;
- attachments are content-addressed by SHA-256 and retried if a blob is
  missing.

It is not a real-time channel; both devices need to sync. The entry point is
only available on desktop platforms.

See [SYNC.md](SYNC.md) for details.

## Markdown

Thoughts are rendered as a CommonMark/GFM subset: headings, emphasis, code,
links, tables, task lists, block quotes, entities, reference links and GFM
autolinks. Raw HTML is never executed and remote images are not fetched; both
are deliberate safety choices. The editor includes formatting shortcuts and a
live preview.

See [MARKDOWN.md](MARKDOWN.md) for supported syntax, conformance results and
known deviations.

## Backups and export

- Automatic local backups and manual backup/restore.
- Full JSON export/import.
- Human-readable Markdown and CSV export.
- Per-space import/export.
- Database health check and orphan attachment cleanup.

## Security and privacy

- No network service, telemetry or account system.
- Raw HTML is displayed as text, never executed.
- Links only allow `http`, `https` and `mailto`; other schemes stay plain text.
- Optional app lock (PIN/pattern) and per-thought private lock.
- Sync is file-based: the shared folder is the trust boundary.

## Known limits

- Sync requires a shared folder and manual/startup sync; there is no real-time
  or peer-to-peer channel.
- Mobile platforms do not expose a file-based sync entry point.
- Raw HTML is not rendered.
- Remote images are not loaded.
- Deeply nested list edge cases follow the app's parser rather than every
  CommonMark corner.
- Feature flags hide UI, not existing data; re-enabling restores access.
- Removing a custom feature key does not delete it from other devices.
