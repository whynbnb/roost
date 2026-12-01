# Multi-device sync

[简体中文](SYNC.zh.md) · **English**

Roost sync uses a **shared folder plus snapshot changesets**. There is no
server.

## Usage

1. Pick a folder that every device can read and write (iCloud Drive, Dropbox,
   Syncthing, a LAN share, etc.).
2. On each device, choose the same folder under **Settings → Data →
   Multi-device sync**.
3. Press **Sync now**. Afterwards the app syncs once at startup.

In the macOS sandbox a security-scoped bookmark is stored, so the folder stays
accessible after a restart.

## Directory layout

```text
<sync-root>/
  meta/<deviceId>/<timestamp>-<rand>.json          # spaces/views/links/tombstones
  spaces/<spaceId>/<deviceId>/<timestamp>-<rand>.json
  blobs/<sha256>                                    # attachment binaries
  .sync/<deviceId>-applied.json                     # applied snapshot list
```

- Each device writes only its own subdirectory, avoiding concurrent overwrites.
- Every sync writes a **full snapshot** and keeps the latest 12. A relay device
  can therefore forward changes it merged from others.
- Relative paths are recorded in `applied` after reading, so snapshots are not
  applied twice.

## Record format

- A space snapshot groups records by table: `tagCategories / tags / templates /
  thoughts / attachments / comments / reactions / eventTypes / eventStatuses /
  events`.
- Every record has a device-stable `uid` and `updatedAt`.
- A thought's tags and tag groups are inlined as `tagUids` / `categoryUids`
  and merge with the thought version.
- Attachments sync metadata only; binaries are content-addressed by SHA-256.
  If a receiver lacks a blob, that attachment is skipped and retried on the next
  sync.

## Merge rules

1. Higher `updatedAt` wins. Equal timestamps compare normalized JSON
   lexicographically so both sides converge.
2. Deletions propagate through tombstones:
   - space database: `sync_tombstones(uid, entity, deletedAt)`
   - meta database: `meta_tombstones(kind, id, deletedAt)`
3. A tombstoned record cannot be revived by an old snapshot. If a record's
   `updatedAt` is newer than the tombstone, it is treated as recreated after
   deletion.
4. Tag groups and tags align by natural keys:
   - built-in mood groups align by `builtin`;
   - tags align by `(category, name)`, avoiding unique-index conflicts and
     duplicates.
5. A space keeps its local filename. New devices import it as
   `roost-space-<id>`.

## Automation

- There is no server polling: sync runs at startup or when **Sync now** is
  pressed.
- Delete, archive, restore, date changes and tag changes advance `updatedAt`;
  tag-link changes explicitly touch the owning thought.
- SQLite triggers advance `updated_at` on update and write tombstones on
  delete. Applying a remote snapshot sets `syncApplying=1` to suppress both.

## Known limits

- Devices rely on their clocks; a large clock skew can pick the wrong LWW
  version.
- There is no manual conflict UI: concurrent edits to the same field resolve by
  last write.
- A shared folder is not a real-time channel; both devices need to sync to see
  each other's changes.
- `blobs/` is not garbage-collected: deleting an attachment does not immediately
  remove its binary from the sync folder, so other devices can still fetch it.
- Mobile (Android/iOS) has no directly writable shared folder; the sync entry
  point is desktop-only.

## Feature flags

Each space's `feature_flags` also syncs: rows merge by `key` using
`updated_at` LWW. Removing a custom key does not currently propagate to other
devices; re-adding the same key continues from the newer value.
