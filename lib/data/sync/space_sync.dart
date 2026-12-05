import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../thoughts_db.dart';

/// 单个空间（SQLite 文件）的快照编解码与 LWW 合并。
///
/// 设计要点：
/// - 每条可同步记录都有跨设备稳定的 `uid` 与 `updatedAt`；
/// - 合并规则是 last-write-wins：updatedAt 大者胜，相同则按规范化 JSON 字典序
///   决胜，保证双方最终收敛；
/// - 删除通过 `sync_tombstones` 传播，避免旧设备把数据又同步回来；
/// - 附件二进制按 sha256 内容寻址，快照只带元数据，服务层负责 blob 文件。
class SpaceSync {
  static const int snapshotVersion = 1;

  /// 导出完整快照。`ensureBlob` 负责把附件二进制落到同步目录，
  /// 返回的 blobShas 供接收端确认可用性。
  static Future<Map<String, dynamic>> export(
    ThoughtsDb db, {
    required String deviceId,
    required Future<void> Function(String sha256, List<int> bytes) ensureBlob,
  }) async {
    final categories = await db.select(db.tagCategories).get();
    final tags = await db.select(db.tags).get();
    final templates = await db.select(db.entryTemplates).get();
    final thoughts = await db.select(db.thoughts).get();
    final attachments = await db.select(db.attachments).get();
    final comments = await db.select(db.comments).get();
    final reactions = await db.select(db.reactions).get();
    final types = await db.select(db.eventTypes).get();
    final statuses = await db.select(db.eventStatuses).get();
    final events = await db.select(db.calendarEvents).get();
    final tasks = await db.select(db.todos).get();
    final features = await db.select(db.featureFlags).get();
    final tombstones = await db.select(db.syncTombstones).get();

    final categoryUid = {for (final c in categories) c.id: c.uid};
    final tagUid = {for (final t in tags) t.id: t.uid};
    final thoughtUid = {for (final t in thoughts) t.id: t.uid};
    final typeUid = {for (final t in types) t.id: t.uid};
    final statusUid = {for (final s in statuses) s.id: s.uid};

    final thoughtTags = <int, List<String>>{};
    for (final j in await db.select(db.thoughtTags).get()) {
      final uid = tagUid[j.tagId];
      if (uid != null) {
        thoughtTags.putIfAbsent(j.thoughtId, () => []).add(uid);
      }
    }
    final thoughtCategories = <int, List<String>>{};
    for (final j in await db.select(db.thoughtCategories).get()) {
      final uid = categoryUid[j.categoryId];
      if (uid != null) {
        thoughtCategories.putIfAbsent(j.thoughtId, () => []).add(uid);
      }
    }
    for (final list in thoughtTags.values) {
      list.sort();
    }
    for (final list in thoughtCategories.values) {
      list.sort();
    }

    final blobShas = <String>{};
    final attachmentJson = <Map<String, dynamic>>[];
    for (final a in attachments) {
      final tu = thoughtUid[a.thoughtId];
      if (tu == null) continue;
      final bytes = await db.attachmentData(a.id);
      if (bytes == null) continue;
      final sha = sha256.convert(bytes).toString();
      await ensureBlob(sha, bytes);
      blobShas.add(sha);
      attachmentJson.add({
        'uid': a.uid,
        'thoughtUid': tu,
        'kind': a.kind.value,
        'mime': a.mime,
        'name': a.name,
        'durationMs': a.durationMs,
        'sizeBytes': a.sizeBytes,
        'sha256': sha,
        'createdAt': a.createdAt,
        'updatedAt': a.updatedAt,
      });
    }

    return {
      'kind': 'roost-space-snapshot',
      'version': snapshotVersion,
      'deviceId': deviceId,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'records': {
        'tagCategories': [
          for (final c in categories)
            {
              'uid': c.uid,
              'name': c.name,
              'multi': c.multi,
              'builtin': c.builtin,
              'color': c.color,
              'icon': c.icon,
              'glyph': c.glyph,
              'sortOrder': c.sortOrder,
              'createdAt': c.createdAt,
              'updatedAt': c.updatedAt,
            },
        ],
        'tags': [
          for (final t in tags)
            {
              'uid': t.uid,
              'name': t.name,
              'categoryUid': t.categoryId == null
                  ? null
                  : categoryUid[t.categoryId],
              'icon': t.icon,
              'glyph': t.glyph,
              'color': t.color,
              'createdAt': t.createdAt,
              'updatedAt': t.updatedAt,
            },
        ],
        'templates': [
          for (final t in templates)
            {
              'uid': t.uid,
              'name': t.name,
              'content': t.content,
              'sortOrder': t.sortOrder,
              'createdAt': t.createdAt,
              'updatedAt': t.updatedAt,
            },
        ],
        'thoughts': [
          for (final t in thoughts)
            {
              'uid': t.uid,
              'content': t.content,
              'day': t.day,
              'createdAt': t.createdAt,
              'updatedAt': t.updatedAt,
              'archivedAt': t.archivedAt,
              'deletedAt': t.deletedAt,
              'locked': t.locked,
              'starred': t.starred,
              'pinnedAt': t.pinnedAt,
              'timelineDay': t.timelineDay,
              'tagUids': thoughtTags[t.id] ?? const <String>[],
              'categoryUids': thoughtCategories[t.id] ?? const <String>[],
            },
        ],
        'attachments': attachmentJson,
        'comments': [
          for (final c in comments)
            if (thoughtUid[c.thoughtId] != null)
              {
                'uid': c.uid,
                'thoughtUid': thoughtUid[c.thoughtId],
                'content': c.content,
                'createdAt': c.createdAt,
                'updatedAt': c.updatedAt,
              },
        ],
        'reactions': [
          for (final r in reactions)
            if (thoughtUid[r.thoughtId] != null)
              {
                'uid': r.uid,
                'thoughtUid': thoughtUid[r.thoughtId],
                'kind': r.kind.value,
                'createdAt': r.createdAt,
                'updatedAt': r.updatedAt,
              },
        ],
        'eventTypes': [
          for (final t in types)
            {
              'uid': t.uid,
              'name': t.name,
              'color': t.color,
              'glyph': t.glyph,
              'sortOrder': t.sortOrder,
              'counter': t.counter,
              'kind': t.kind.value,
              'updatedAt': t.updatedAt,
            },
        ],
        'eventStatuses': [
          for (final s in statuses)
            if (typeUid[s.typeId] != null)
              {
                'uid': s.uid,
                'typeUid': typeUid[s.typeId],
                'name': s.name,
                'color': s.color,
                'glyph': s.glyph,
                'sortOrder': s.sortOrder,
                'isDone': s.isDone,
                'updatedAt': s.updatedAt,
              },
        ],
        'features': [
          for (final f in features)
            {
              'key': f.key,
              'value': f.value,
              'updatedAt': f.updatedAt,
            },
        ],
        'events': [
          for (final e in events)
            if (typeUid[e.typeId] != null)
              {
                'uid': e.uid,
                'typeUid': typeUid[e.typeId],
                'title': e.title,
                'startDate': e.startDate,
                'endDate': e.endDate,
                'recurrence': e.recurrence.value,
                'count': e.count,
                'statusUid':
                    e.statusId == null ? null : statusUid[e.statusId],
                'remindMinutes': e.remindMinutes,
                'updatedAt': e.updatedAt,
              },
        ],
        'todos': [
          for (final t in tasks)
            {
              'uid': t.uid,
              'title': t.title,
              'note': t.note,
              'dueDate': t.dueDate,
              'doneAt': t.doneAt,
              'priority': t.priority,
              'remind': t.remind,
              'thoughtUid': t.thoughtUid,
              'createdAt': t.createdAt,
              'updatedAt': t.updatedAt,
            },
        ],
      },
      'tombstones': [
        for (final t in tombstones)
          {
            'uid': t.uid,
            'entity': t.entity,
            'deletedAt': t.deletedAt,
          },
      ],
      'blobShas': blobShas.toList()..sort(),
    };
  }

  static Future<SyncMergeResult> import(
    ThoughtsDb db,
    Map<String, dynamic> snapshot, {
    required Future<List<int>?> Function(String sha256) readBlob,
  }) async {
    final result = SyncMergeResult();
    final records = (snapshot['records'] as Map?)?.cast<String, dynamic>() ??
        const {};
    await db.setSyncApplying(true);
    try {
      await db.transaction(() async {
        // 本地 uid 索引
        final localCats = {
          for (final c in await db.select(db.tagCategories).get()) c.uid: c,
        };
        final localTags = {
          for (final t in await db.select(db.tags).get()) t.uid: t,
        };
        final localThoughts = {
          for (final t in await db.select(db.thoughts).get()) t.uid: t,
        };
        final localTypes = {
          for (final t in await db.select(db.eventTypes).get()) t.uid: t,
        };
        final localStatuses = {
          for (final s in await db.select(db.eventStatuses).get()) s.uid: s,
        };

        // 1. 标签组（内置心情组先按 builtin 对齐，避免每台设备各一份）
        final catAlias = <String, int>{};
        for (final raw
            in (records['tagCategories'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          if (uid == null || uid.isEmpty) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final remoteBuiltin = (m['builtin'] as bool?) ?? false;
          final local = localCats[uid];
          if (local != null) {
            if (_wins(local.updatedAt, m['updatedAt'],
                _catJson(local), m)) {
              await (db.update(db.tagCategories)
                    ..where((c) => c.id.equals(local.id)))
                  .write(
                TagCategoriesCompanion(
                  name: Value(m['name'] as String? ?? local.name),
                  multi: Value((m['multi'] as bool?) ?? local.multi),
                  builtin: Value((m['builtin'] as bool?) ?? local.builtin),
                  color: Value((m['color'] as num?)?.toInt()),
                  icon: Value((m['icon'] as num?)?.toInt()),
                  glyph: Value(m['glyph'] as String?),
                  sortOrder: Value(
                      (m['sortOrder'] as num?)?.toInt() ?? local.sortOrder),
                  updatedAt: Value((m['updatedAt'] as num?)?.toInt() ??
                      local.updatedAt),
                ),
              );
              result.tagCategories++;
            }
            catAlias[uid] = local.id;
            continue;
          }
          if (remoteBuiltin) {
            TagCategory? localBuiltin;
            for (final c in localCats.values) {
              if (c.builtin) {
                localBuiltin = c;
                break;
              }
            }
            if (localBuiltin != null) {
              catAlias[uid] = localBuiltin.id;
              continue;
            }
          }
          final id = await db.into(db.tagCategories).insert(
                TagCategoriesCompanion.insert(
                  uid: Value(uid),
                  name: m['name'] as String? ?? '',
                  multi: Value((m['multi'] as bool?) ?? false),
                  builtin: Value(remoteBuiltin),
                  color: Value((m['color'] as num?)?.toInt()),
                  icon: Value((m['icon'] as num?)?.toInt()),
                  glyph: Value(m['glyph'] as String?),
                  sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                  createdAt: Value((m['createdAt'] as num?)?.toInt() ??
                      DateTime.now().millisecondsSinceEpoch),
                  updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                ),
              );
          catAlias[uid] = id;
          result.tagCategories++;
        }
        final localCatsAfter = await db.select(db.tagCategories).get();
        final catId = {
          for (final c in localCatsAfter) c.uid: c.id,
          ...catAlias,
        };

        // 2. 标签（同名/同组标签按自然键对齐，避免唯一索引冲突）
        final tagAlias = <String, int>{};
        for (final raw in (records['tags'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          if (uid == null || uid.isEmpty) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final categoryUid = m['categoryUid'] as String?;
          final categoryId =
              categoryUid == null ? null : catId[categoryUid];
          final local = localTags[uid];
          if (local != null) {
            if (_wins(local.updatedAt, m['updatedAt'],
                _tagJson(local), m)) {
              await (db.update(db.tags)
                    ..where((t) => t.id.equals(local.id)))
                  .write(
                TagsCompanion(
                  name: Value(m['name'] as String? ?? local.name),
                  categoryId: Value(categoryId),
                  icon: Value((m['icon'] as num?)?.toInt()),
                  glyph: Value(m['glyph'] as String?),
                  color: Value((m['color'] as num?)?.toInt()),
                  updatedAt: Value(
                      (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
                ),
              );
              result.tags++;
            }
            tagAlias[uid] = local.id;
            continue;
          }
          final name = m['name'] as String? ?? '';
          final existing = await (db.select(db.tags)
                ..where((t) => t.name.equals(name) &
                    (categoryId == null
                        ? t.categoryId.isNull()
                        : t.categoryId.equals(categoryId))))
              .getSingleOrNull();
          if (existing != null) {
            tagAlias[uid] = existing.id;
            continue;
          }
          final id = await db.into(db.tags).insert(
                TagsCompanion.insert(
                  uid: Value(uid),
                  name: name,
                  categoryId: Value(categoryId),
                  icon: Value((m['icon'] as num?)?.toInt()),
                  glyph: Value(m['glyph'] as String?),
                  color: Value((m['color'] as num?)?.toInt()),
                  createdAt: Value((m['createdAt'] as num?)?.toInt() ??
                      DateTime.now().millisecondsSinceEpoch),
                  updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                ),
              );
          tagAlias[uid] = id;
          result.tags++;
        }
        final localTagsAfter = await db.select(db.tags).get();
        final tagId = {
          for (final t in localTagsAfter) t.uid: t.id,
          ...tagAlias,
        };

        // 3. 模板
        for (final raw in (records['templates'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          if (uid == null || uid.isEmpty) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final local = await (db.select(db.entryTemplates)
                ..where((t) => t.uid.equals(uid)))
              .getSingleOrNull();
          if (local == null) {
            await db.into(db.entryTemplates).insert(
                  EntryTemplatesCompanion.insert(
                    uid: Value(uid),
                    name: m['name'] as String? ?? '',
                    content: m['content'] as String? ?? '',
                    sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                    createdAt: Value((m['createdAt'] as num?)?.toInt() ??
                        DateTime.now().millisecondsSinceEpoch),
                    updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.templates++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _templateJson(local), m)) {
            await (db.update(db.entryTemplates)
                  ..where((t) => t.id.equals(local.id)))
                .write(
              EntryTemplatesCompanion(
                name: Value(m['name'] as String? ?? local.name),
                content: Value(m['content'] as String? ?? local.content),
                sortOrder: Value(
                    (m['sortOrder'] as num?)?.toInt() ?? local.sortOrder),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.templates++;
          }
        }

        // 4. 思绪
        for (final raw in (records['thoughts'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          if (uid == null || uid.isEmpty) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final local = localThoughts[uid];
          int localId;
          var takeLinks = false;
          if (local == null) {
            localId = await db.into(db.thoughts).insert(
                  ThoughtsCompanion.insert(
                    uid: Value(uid),
                    content: m['content'] as String? ?? '',
                    day: m['day'] as String? ?? '',
                    createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
                    updatedAt: (m['updatedAt'] as num?)?.toInt() ?? 0,
                    archivedAt: Value((m['archivedAt'] as num?)?.toInt()),
                    deletedAt: Value((m['deletedAt'] as num?)?.toInt()),
                    locked: Value((m['locked'] as bool?) ?? false),
                    starred: Value((m['starred'] as bool?) ?? false),
                    pinnedAt: Value((m['pinnedAt'] as num?)?.toInt()),
                    timelineDay: Value(m['timelineDay'] as String?),
                  ),
                );
            result.thoughts++;
            takeLinks = true;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _thoughtJson(local), m)) {
            localId = local.id;
            await (db.update(db.thoughts)
                  ..where((t) => t.id.equals(localId)))
                .write(
              ThoughtsCompanion(
                content: Value(m['content'] as String? ?? local.content),
                day: Value(m['day'] as String? ?? local.day),
                createdAt: Value(
                    (m['createdAt'] as num?)?.toInt() ?? local.createdAt),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
                archivedAt: Value((m['archivedAt'] as num?)?.toInt()),
                deletedAt: Value((m['deletedAt'] as num?)?.toInt()),
                locked: Value((m['locked'] as bool?) ?? local.locked),
                starred: Value((m['starred'] as bool?) ?? local.starred),
                pinnedAt: Value((m['pinnedAt'] as num?)?.toInt()),
                timelineDay: Value(m['timelineDay'] as String?),
              ),
            );
            result.thoughts++;
            takeLinks = true;
          } else {
            continue;
          }
          if (!takeLinks) continue;
          // 标签关联按思绪版本整体替换
          await (db.delete(db.thoughtTags)
                ..where((j) => j.thoughtId.equals(localId)))
              .go();
          for (final tagUid in (m['tagUids'] as List?) ?? const []) {
            final tid = tagId[tagUid as String?];
            if (tid == null) continue;
            await db.into(db.thoughtTags).insert(
                  ThoughtTagsCompanion.insert(
                    thoughtId: localId,
                    tagId: tid,
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
          await (db.delete(db.thoughtCategories)
                ..where((j) => j.thoughtId.equals(localId)))
              .go();
          for (final catUid in (m['categoryUids'] as List?) ?? const []) {
            final cid = catId[catUid as String?];
            if (cid == null) continue;
            await db.into(db.thoughtCategories).insert(
                  ThoughtCategoriesCompanion.insert(
                    thoughtId: localId,
                    categoryId: cid,
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
        }
        final thoughtId = {
          for (final t in await db.select(db.thoughts).get()) t.uid: t.id,
        };

        // 5. 附件（blob 缺失则跳过，下次同步补齐）
        for (final raw in (records['attachments'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final tu = m['thoughtUid'] as String?;
          final sha = m['sha256'] as String?;
          if (uid == null || tu == null || sha == null) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final tid = thoughtId[tu];
          if (tid == null) continue;
          final local = await (db.select(db.attachments)
                ..where((a) => a.uid.equals(uid)))
              .getSingleOrNull();
          final kindIdx = (m['kind'] as num?)?.toInt() ?? 0;
          if (kindIdx < 0 || kindIdx >= AttachmentKind.values.length) continue;
          if (local == null) {
            final blob = await readBlob(sha);
            if (blob == null) {
              result.missingBlobs++;
              continue;
            }
            final id = await db.into(db.attachments).insert(
                  AttachmentsCompanion.insert(
                    uid: Value(uid),
                    thoughtId: tid,
                    kind: AttachmentKind.values[kindIdx],
                    mime: m['mime'] as String? ?? '',
                    name: Value(m['name'] as String?),
                    durationMs: Value((m['durationMs'] as num?)?.toInt()),
                    sizeBytes: blob.length,
                    createdAt: Value((m['createdAt'] as num?)?.toInt() ??
                        DateTime.now().millisecondsSinceEpoch),
                    updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            await db.into(db.attachmentBlobs).insert(
                  AttachmentBlobsCompanion.insert(
                    attachmentId: Value(id),
                    data: Uint8List.fromList(blob),
                  ),
                );
            result.attachments++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _attachmentJson(local), m)) {
            await (db.update(db.attachments)
                  ..where((a) => a.id.equals(local.id)))
                .write(
              AttachmentsCompanion(
                kind: Value(AttachmentKind.values[kindIdx]),
                mime: Value(m['mime'] as String? ?? local.mime),
                name: Value(m['name'] as String?),
                durationMs: Value((m['durationMs'] as num?)?.toInt()),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.attachments++;
            // 本地缺 blob 时补上
            final existingBlob = await db.attachmentData(local.id);
            if (existingBlob == null) {
              final blob = await readBlob(sha);
              if (blob != null) {
                await db.into(db.attachmentBlobs).insert(
                      AttachmentBlobsCompanion.insert(
                        attachmentId: Value(local.id),
                        data: Uint8List.fromList(blob),
                      ),
                    );
              } else {
                result.missingBlobs++;
              }
            }
          }
        }

        // 6. 评论
        for (final raw in (records['comments'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final tid = thoughtId[m['thoughtUid'] as String?];
          if (uid == null || tid == null) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final local = await (db.select(db.comments)
                ..where((c) => c.uid.equals(uid)))
              .getSingleOrNull();
          if (local == null) {
            await db.into(db.comments).insert(
                  CommentsCompanion.insert(
                    uid: Value(uid),
                    thoughtId: tid,
                    content: m['content'] as String? ?? '',
                    createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
                    updatedAt:
                        Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.comments++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _commentJson(local), m)) {
            await (db.update(db.comments)
                  ..where((c) => c.id.equals(local.id)))
                .write(
              CommentsCompanion(
                content: Value(m['content'] as String? ?? local.content),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.comments++;
          }
        }

        // 7. 反应
        for (final raw in (records['reactions'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final tid = thoughtId[m['thoughtUid'] as String?];
          if (uid == null || tid == null) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final local = await (db.select(db.reactions)
                ..where((r) => r.uid.equals(uid)))
              .getSingleOrNull();
          final kindValue = (m['kind'] as num?)?.toInt() ?? 0;
          final kind = ReactionKind.fromValue(kindValue);
          if (kind == null) continue;
          if (local == null) {
            await db.into(db.reactions).insert(
                  ReactionsCompanion.insert(
                    uid: Value(uid),
                    thoughtId: tid,
                    kind: kind,
                    createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
                    updatedAt:
                        Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.reactions++;
          }
        }

        // 8. 事件类型
        for (final raw in (records['eventTypes'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          if (uid == null || uid.isEmpty) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final local = localTypes[uid];
          final kind = EventTypeKind.fromValue(
              (m['kind'] as num?)?.toInt() ?? 0);
          if (local == null) {
            await db.into(db.eventTypes).insert(
                  EventTypesCompanion.insert(
                    uid: Value(uid),
                    name: m['name'] as String? ?? '',
                    color: (m['color'] as num?)?.toInt() ?? 0,
                    glyph: Value(m['glyph'] as String?),
                    sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                    counter: Value((m['counter'] as bool?) ?? false),
                    kind: Value(kind),
                    updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.eventTypes++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _typeJson(local), m)) {
            await (db.update(db.eventTypes)
                  ..where((t) => t.id.equals(local.id)))
                .write(
              EventTypesCompanion(
                name: Value(m['name'] as String? ?? local.name),
                color: Value((m['color'] as num?)?.toInt() ?? local.color),
                glyph: Value(m['glyph'] as String?),
                sortOrder: Value(
                    (m['sortOrder'] as num?)?.toInt() ?? local.sortOrder),
                counter: Value((m['counter'] as bool?) ?? local.counter),
                kind: Value(kind),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.eventTypes++;
          }
        }
        final typeId = {
          for (final t in await db.select(db.eventTypes).get()) t.uid: t.id,
        };

        // 9. 事件状态
        for (final raw in (records['eventStatuses'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final typeRef = m['typeUid'] as String?;
          if (uid == null || typeRef == null) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final type = typeId[typeRef];
          if (type == null) continue;
          final local = localStatuses[uid];
          if (local == null) {
            await db.into(db.eventStatuses).insert(
                  EventStatusesCompanion.insert(
                    uid: Value(uid),
                    typeId: type,
                    name: m['name'] as String? ?? '',
                    color: (m['color'] as num?)?.toInt() ?? 0,
                    glyph: Value(m['glyph'] as String? ?? ''),
                    sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                    isDone: Value((m['isDone'] as bool?) ?? false),
                    updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.eventStatuses++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _statusJson(local), m)) {
            await (db.update(db.eventStatuses)
                  ..where((s) => s.id.equals(local.id)))
                .write(
              EventStatusesCompanion(
                typeId: Value(type),
                name: Value(m['name'] as String? ?? local.name),
                color: Value((m['color'] as num?)?.toInt() ?? local.color),
                glyph: Value(m['glyph'] as String? ?? local.glyph),
                sortOrder: Value(
                    (m['sortOrder'] as num?)?.toInt() ?? local.sortOrder),
                isDone: Value((m['isDone'] as bool?) ?? local.isDone),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.eventStatuses++;
          }
        }
        final statusId = {
          for (final s in await db.select(db.eventStatuses).get())
            s.uid: s.id,
        };

        // 10. 事件
        for (final raw in (records['events'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final typeRef = m['typeUid'] as String?;
          if (uid == null || typeRef == null) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final type = typeId[typeRef];
          if (type == null) continue;
          final statusRef = m['statusUid'] as String?;
          final status = statusRef == null ? null : statusId[statusRef];
          final recIndex = (m['recurrence'] as num?)?.toInt() ?? 0;
          final recurrence = (recIndex >= 0 &&
                  recIndex < EventRecurrence.values.length)
              ? EventRecurrence.values[recIndex]
              : EventRecurrence.none;
          final local = await (db.select(db.calendarEvents)
                ..where((e) => e.uid.equals(uid)))
              .getSingleOrNull();
          if (local == null) {
            await db.into(db.calendarEvents).insert(
                  CalendarEventsCompanion.insert(
                    uid: Value(uid),
                    typeId: type,
                    title: Value(m['title'] as String?),
                    startDate: m['startDate'] as String? ?? '',
                    endDate: Value(m['endDate'] as String?),
                    recurrence: Value(recurrence),
                    count: Value((m['count'] as num?)?.toInt() ?? 1),
                    statusId: Value(status),
                    remindMinutes: Value(
                        (m['remindMinutes'] as num?)?.toInt()),
                    updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.events++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _eventJson(local), m)) {
            await (db.update(db.calendarEvents)
                  ..where((e) => e.id.equals(local.id)))
                .write(
              CalendarEventsCompanion(
                typeId: Value(type),
                title: Value(m['title'] as String?),
                startDate: Value(
                    m['startDate'] as String? ?? local.startDate),
                endDate: Value(m['endDate'] as String?),
                recurrence: Value(recurrence),
                count: Value((m['count'] as num?)?.toInt() ?? local.count),
                statusId: Value(status),
                remindMinutes: Value(
                    (m['remindMinutes'] as num?)?.toInt()),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.events++;
          }
        }

        // 11. 待办（按 uid LWW；关联思绪保留 uid）
        for (final raw in (records['todos'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final title = ((m['title'] ?? '') as String).trim();
          if (uid == null || uid.isEmpty || title.isEmpty) continue;
          if (await _blockedByTombstone(
              db, uid, (m['updatedAt'] as num?)?.toInt() ?? 0)) {
            continue;
          }
          final local = await (db.select(db.todos)
                ..where((t) => t.uid.equals(uid)))
              .getSingleOrNull();
          if (local == null) {
            await db.into(db.todos).insert(
                  TodosCompanion.insert(
                    uid: Value(uid),
                    title: title,
                    note: Value((m['note'] as String?) ?? ''),
                    dueDate: Value(m['dueDate'] as String?),
                    doneAt: Value((m['doneAt'] as num?)?.toInt()),
                    priority: Value((m['priority'] as num?)?.toInt() ?? 0),
                    remind: Value((m['remind'] as bool?) ?? false),
                    thoughtUid: Value(m['thoughtUid'] as String?),
                    createdAt: Value((m['createdAt'] as num?)?.toInt() ??
                        DateTime.now().millisecondsSinceEpoch),
                    updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
                  ),
                );
            result.todos++;
          } else if (_wins(local.updatedAt, m['updatedAt'],
              _todoJson(local), m)) {
            await (db.update(db.todos)
                  ..where((t) => t.id.equals(local.id)))
                .write(
              TodosCompanion(
                title: Value(title),
                note: Value((m['note'] as String?) ?? local.note),
                dueDate: Value(m['dueDate'] as String?),
                doneAt: Value((m['doneAt'] as num?)?.toInt()),
                priority:
                    Value((m['priority'] as num?)?.toInt() ?? local.priority),
                remind: Value((m['remind'] as bool?) ?? local.remind),
                thoughtUid: Value(m['thoughtUid'] as String?),
                updatedAt: Value(
                    (m['updatedAt'] as num?)?.toInt() ?? local.updatedAt),
              ),
            );
            result.todos++;
          }
        }

        // 12. 功能开关（每库独立，按 updatedAt LWW）
        final incomingFeatures = <String, (String, int)>{};
        for (final raw in (records['features'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final key = m['key'] as String?;
          final value = m['value'] as String?;
          if (key == null || key.isEmpty || value == null) continue;
          incomingFeatures[key] =
              (value, (m['updatedAt'] as num?)?.toInt() ?? 0);
        }
        if (incomingFeatures.isNotEmpty) {
          result.features += await db.mergeFeatureFlags(incomingFeatures);
        }

        // 13. 墓碑：写入本地并删除对应实体
        for (final raw in (snapshot['tombstones'] as List?) ?? const []) {
          final m = (raw as Map).cast<String, dynamic>();
          final uid = m['uid'] as String?;
          final entity = m['entity'] as String?;
          final deletedAt = (m['deletedAt'] as num?)?.toInt() ?? 0;
          if (uid == null || entity == null) continue;
          final existing = await (db.select(db.syncTombstones)
                ..where((t) => t.uid.equals(uid)))
              .getSingleOrNull();
          if (existing == null || existing.deletedAt < deletedAt) {
            await db.into(db.syncTombstones).insertOnConflictUpdate(
                  SyncTombstonesCompanion.insert(
                    uid: uid,
                    entity: entity,
                    deletedAt: deletedAt,
                  ),
                );
          }
          if (await _deleteIfOlder(db, entity, uid, deletedAt)) {
            result.deleted++;
          }
        }
      });
    } finally {
      await db.setSyncApplying(false);
    }
    return result;
  }

  static Future<bool> _blockedByTombstone(
    ThoughtsDb db,
    String uid,
    int remoteUpdated,
  ) async {
    final row = await (db.select(db.syncTombstones)
          ..where((t) => t.uid.equals(uid)))
        .getSingleOrNull();
    if (row == null) return false;
    if (remoteUpdated > row.deletedAt) {
      // 删除之后又被重新创建：移除墓碑，允许新记录
      await (db.delete(db.syncTombstones)..where((t) => t.uid.equals(uid)))
          .go();
      return false;
    }
    return true;
  }

  static Future<bool> _deleteIfOlder(
    ThoughtsDb db,
    String entity,
    String uid,
    int deletedAt,
  ) async {
    switch (entity) {
      case 'thought':
        final row = await (db.select(db.thoughts)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.thoughts)..where((t) => t.id.equals(row.id))).go();
        return true;
      case 'template':
        final row = await (db.select(db.entryTemplates)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.entryTemplates)
              ..where((t) => t.id.equals(row.id)))
            .go();
        return true;
      case 'tagCategory':
        final row = await (db.select(db.tagCategories)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.tagCategories)
              ..where((t) => t.id.equals(row.id)))
            .go();
        return true;
      case 'tag':
        final row = await (db.select(db.tags)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.tags)..where((t) => t.id.equals(row.id))).go();
        return true;
      case 'attachment':
        final row = await (db.select(db.attachments)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.attachments)
              ..where((t) => t.id.equals(row.id)))
            .go();
        return true;
      case 'comment':
        final row = await (db.select(db.comments)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.comments)..where((t) => t.id.equals(row.id))).go();
        return true;
      case 'reaction':
        final row = await (db.select(db.reactions)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.reactions)..where((t) => t.id.equals(row.id))).go();
        return true;
      case 'eventType':
        final row = await (db.select(db.eventTypes)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.eventTypes)..where((t) => t.id.equals(row.id)))
            .go();
        return true;
      case 'eventStatus':
        final row = await (db.select(db.eventStatuses)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.eventStatuses)
              ..where((t) => t.id.equals(row.id)))
            .go();
        return true;
      case 'todo':
        final row = await (db.select(db.todos)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.todos)..where((t) => t.id.equals(row.id))).go();
        return true;
      case 'event':
        final row = await (db.select(db.calendarEvents)
              ..where((t) => t.uid.equals(uid)))
            .getSingleOrNull();
        if (row == null || row.updatedAt > deletedAt) return false;
        await (db.delete(db.calendarEvents)
              ..where((t) => t.id.equals(row.id)))
            .go();
        return true;
    }
    return false;
  }

  static bool _wins(
    int localUpdated,
    dynamic remoteUpdated,
    Map<String, dynamic> localJson,
    Map<String, dynamic> remoteJson,
  ) {
    final remote = (remoteUpdated as num?)?.toInt() ?? 0;
    if (remote != localUpdated) return remote > localUpdated;
    return _canonical(remoteJson).compareTo(_canonical(localJson)) > 0;
  }

  static String _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((e) => e.toString()).toList()..sort();
      return '{${keys.map((k) => '$k:${_canonical(value[k])}').join(',')}}';
    }
    if (value is List) {
      return '[${value.map(_canonical).join(',')}]';
    }
    return jsonEncode(value);
  }

  static Map<String, dynamic> _catJson(TagCategory c) => {
        'name': c.name,
        'multi': c.multi,
        'builtin': c.builtin,
        'color': c.color,
        'icon': c.icon,
        'glyph': c.glyph,
        'sortOrder': c.sortOrder,
        'updatedAt': c.updatedAt,
      };

  static Map<String, dynamic> _tagJson(Tag t) => {
        'name': t.name,
        'categoryId': t.categoryId,
        'icon': t.icon,
        'glyph': t.glyph,
        'color': t.color,
        'updatedAt': t.updatedAt,
      };

  static Map<String, dynamic> _templateJson(EntryTemplate t) => {
        'name': t.name,
        'content': t.content,
        'sortOrder': t.sortOrder,
        'updatedAt': t.updatedAt,
      };

  static Map<String, dynamic> _thoughtJson(ThoughtEntry t) => {
        'content': t.content,
        'day': t.day,
        'createdAt': t.createdAt,
        'archivedAt': t.archivedAt,
        'deletedAt': t.deletedAt,
        'locked': t.locked,
        'starred': t.starred,
        'pinnedAt': t.pinnedAt,
        'timelineDay': t.timelineDay,
        'updatedAt': t.updatedAt,
      };

  static Map<String, dynamic> _todoJson(TodoTask t) => {
        'title': t.title,
        'note': t.note,
        'dueDate': t.dueDate,
        'doneAt': t.doneAt,
        'priority': t.priority,
        'remind': t.remind,
        'thoughtUid': t.thoughtUid,
        'updatedAt': t.updatedAt,
      };

  static Map<String, dynamic> _attachmentJson(Attachment a) => {
        'kind': a.kind.value,
        'mime': a.mime,
        'name': a.name,
        'durationMs': a.durationMs,
        'sizeBytes': a.sizeBytes,
        'updatedAt': a.updatedAt,
      };

  static Map<String, dynamic> _commentJson(Comment c) => {
        'content': c.content,
        'updatedAt': c.updatedAt,
      };

  static Map<String, dynamic> _typeJson(EventType t) => {
        'name': t.name,
        'color': t.color,
        'glyph': t.glyph,
        'sortOrder': t.sortOrder,
        'counter': t.counter,
        'kind': t.kind.value,
        'updatedAt': t.updatedAt,
      };

  static Map<String, dynamic> _statusJson(EventStatus s) => {
        'name': s.name,
        'color': s.color,
        'glyph': s.glyph,
        'sortOrder': s.sortOrder,
        'isDone': s.isDone,
        'updatedAt': s.updatedAt,
      };

  static Map<String, dynamic> _eventJson(CalendarEvent e) => {
        'typeId': e.typeId,
        'title': e.title,
        'startDate': e.startDate,
        'endDate': e.endDate,
        'recurrence': e.recurrence.value,
        'count': e.count,
        'statusId': e.statusId,
        'remindMinutes': e.remindMinutes,
        'updatedAt': e.updatedAt,
      };
}

class SyncMergeResult {
  int tagCategories = 0;
  int tags = 0;
  int templates = 0;
  int thoughts = 0;
  int attachments = 0;
  int comments = 0;
  int reactions = 0;
  int eventTypes = 0;
  int eventStatuses = 0;
  int events = 0;
  int todos = 0;
  int features = 0;
  int deleted = 0;
  int missingBlobs = 0;

  int get total =>
      tagCategories +
      tags +
      templates +
      thoughts +
      attachments +
      comments +
      reactions +
      eventTypes +
      eventStatuses +
      events +
      todos +
      features +
      deleted;
}
