# Feature flags

[简体中文](FEATURES.zh.md) · **English**

Every database (space) can decide which features it enables. Flags live in
that space's own SQLite file: they are not global preferences, and adding or
removing a feature never requires a table change.

## Storage model

```sql
CREATE TABLE feature_flags (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);
```

- **Key-value**: `key` is an arbitrary string; booleans use `1` / `0`, and any
  other string value is allowed.
- **Not hard-coded**: adding a feature only needs a catalog entry; there is no
  database migration.
- **Keys outside the catalog**: Settings can add any key directly. Future
  plugins or experiments can store data before the UI exists.
- **Per space**: disabling a key in space A does not affect space B.
- **Sync**: flags travel with space snapshots and merge by `updated_at` (LWW).
- **Backup**: flags are part of per-space and full backups and merge the same
  way.

## Code map

| File | Responsibility |
| --- | --- |
| `lib/data/features.dart` | Catalog, groups, defaults, value parsing |
| `lib/data/thoughts_table.dart` | `FeatureFlags` table |
| `lib/data/thoughts_db.dart` | Read/write, batch LWW merge, import/export |
| `lib/data/database_provider.dart` | Per-space in-memory mirror and `feature()` API |
| `lib/pages/feature_flags_panel.dart` | **Settings → Features** panel |
| `lib/data/sync/space_sync.dart` | Snapshot merge |

### Read and write

```dart
final store = DataStore.instance;

// Current space; cross-space views can pass an explicit space id.
if (store.feature('thought.attachments')) { ... }
if (store.feature('module.calendar', spaceId: id)) { ... }

await store.setFeature('thought.attachments', false);
await store.setFeatureValue('experiment.newEditor', 'beta1');
await store.removeFeature('experiment.newEditor');
```

`feature()` reads the in-memory mirror synchronously; writes call
`notifyListeners()`, which rebuilds the UI. Each space is reloaded after
startup, switching, sync or import. Missing keys fall back to the catalog
default.

## Granularity

The catalog currently contains 32 keys in seven groups:

- **Navigation**: timeline, to-dos, tags, calendar, insights, wander (thoughts
  and settings are always present)
- **Thoughts**: search, favorites, pin, batch selection, attachments, comments,
  reactions, templates, Markdown, drafts, private lock, archive, trash,
  move between spaces, add to timeline
- **Organize**: advanced tag groups, smart views, cross-space views
- **Calendar**: reminders, lunar dates, recurring events
- **Insights**: yearly review
- **Data**: import/export, automatic backups, multi-device sync
- **Security**: app lock

The catalog lives in `lib/data/features.dart`; its order and groups drive the
Settings page.

## Adding a flag

1. Add an entry to `featureCatalog`:

   ```dart
   FeatureDef('experiment.newEditor', FeatureGroup.thoughts, defaultOn: false),
   ```

2. Add its title and description in `_featureText` in
   `feature_flags_panel.dart` (or let the fallback show the key);
3. Check `DataStore.instance.feature('experiment.newEditor')` at the entry
   point;
4. No schema change is needed: spaces without the key use `defaultOn`.

For temporary experiments you can skip the catalog: add
`experiment.xxx = 1` under **Features → Custom flags**, read it by key in code,
and the value will be saved and synced with the space.

## Wired switch points

- Desktop rail, mobile bottom bar, shortcuts and menus are generated from the
  module flags.
- Home: search bar, batch selection, view picker and favorites entry.
- Thought cards: pin, star, Markdown, attachments, comments/reactions preview,
  advanced tags.
- Editor: templates, Markdown toolbar/preview, drafts, private lock,
  attachments, advanced tags, comments.
- Long-press sheet and title actions: add to / remove from timeline, archive,
  star, lock, delete, move.
- To-dos: standalone list with due dates, priorities, completion, notes, an
  optional linked thought and optional due-date reminders.
- Timeline: thoughts placed on a date, merged with to-dos and calendar events.
- Calendar: lunar dates, recurring events, reminders; the reminder service
  skips spaces where they are disabled.
- Tags page: advanced tag group section.
- Insights: yearly review entry.
- Data: sync, backups, import/export, per-space import/export.
- Security: app-lock settings entry.

Disabling a feature only hides entries and actions; it never deletes data.
Re-enable it to get the UI back.

## Boundaries

- Disabling smart views returns to the built-in **All** view automatically.
- App lock credentials are global; the flag only controls the settings entry,
  and an existing lock still applies.
- Disabling the calendar module stops reminders from being scheduled for that
  space.
- Unknown keys default to off; string values are preserved and displayed as-is.
