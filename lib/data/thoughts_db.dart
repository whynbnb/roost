import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'dates.dart';
import 'ids.dart';
import 'tag_presets.dart';
import 'thoughts_table.dart';

export 'thoughts_table.dart';

part 'thoughts_db.g.dart';

/// 单个库（空间）：一个 SQLite 文件，承载这个库自己的
/// 思绪、标签、模板、附件、评论、反应与日历。
/// 库与库之间地位完全对等、彼此不可见。
@DriftDatabase(tables: [
  Thoughts,
  EntryTemplates,
  TagCategories,
  Tags,
  ThoughtTags,
  ThoughtCategories,
  Attachments,
  AttachmentBlobs,
  Comments,
  Reactions,
  Todos,
  EventTypes,
  EventStatuses,
  CalendarEvents,
  CalendarSettings,
  Drafts,
  SyncTombstones,
  SyncStates,
  FeatureFlags,
])
class ThoughtsDb extends _$ThoughtsDb {
  /// [name] 同时用作原生库文件名与 Web 端 IndexedDB 库名
  ThoughtsDb({String name = 'thoughts'}) : super(_open(name));

  ThoughtsDb.connect(super.connection);

  @override
  int get schemaVersion => 1;

  /// 回收站保留天数：超期由 [purgeExpiredTrash] 永久清除
  static const int trashRetentionDays = 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // 全新库：播种内置心情组；之后启动不重复播种，
          // 避免把用户删掉的预设又种回来
          if (details.wasCreated) await _seedMoodCategory();
        },
      );

  /// 常用查询索引：日期、活跃态、外键反查；标签名唯一约束
  Future<void> _createIndexes() async {
    final statements = [
      'CREATE INDEX IF NOT EXISTS idx_thoughts_day ON thoughts (day)',
      'CREATE INDEX IF NOT EXISTS idx_thoughts_live ON thoughts (archived_at, deleted_at)',
      'CREATE INDEX IF NOT EXISTS idx_thoughts_starred ON thoughts (starred) WHERE starred = 1',
      'CREATE INDEX IF NOT EXISTS idx_thoughts_pinned ON thoughts (pinned_at) WHERE pinned_at IS NOT NULL',
      'CREATE INDEX IF NOT EXISTS idx_thoughts_timeline ON thoughts (timeline_day) WHERE timeline_day IS NOT NULL',
      'CREATE INDEX IF NOT EXISTS idx_todos_due ON todos (due_date)',
      'CREATE INDEX IF NOT EXISTS idx_todos_done ON todos (done_at)',
      'CREATE INDEX IF NOT EXISTS idx_thought_tags_tag ON thought_tags (tag_id)',
      'CREATE INDEX IF NOT EXISTS idx_thought_categories_category ON thought_categories (category_id)',
      'CREATE INDEX IF NOT EXISTS idx_attachments_thought ON attachments (thought_id)',
      'CREATE INDEX IF NOT EXISTS idx_comments_thought ON comments (thought_id)',
      'CREATE INDEX IF NOT EXISTS idx_reactions_thought ON reactions (thought_id)',
      'CREATE INDEX IF NOT EXISTS idx_calendar_events_start ON calendar_events (start_date)',
      'CREATE INDEX IF NOT EXISTS idx_calendar_events_type ON calendar_events (type_id)',
      'CREATE INDEX IF NOT EXISTS idx_event_statuses_type ON event_statuses (type_id)',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_tags_normal_name ON tags (name) WHERE category_id IS NULL',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_tags_category_name ON tags (category_id, name) WHERE category_id IS NOT NULL',
      for (final table in _syncTables)
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_${table}_uid ON $table (uid)',
      'CREATE INDEX IF NOT EXISTS idx_sync_tombstones_time ON sync_tombstones (deleted_at)',
    ];
    for (final sql in statements) {
      await customStatement(sql);
    }
    await _createSyncTriggers();
  }

  /// 参与同步的表与实体名（触发器与快照共用）
  static const List<(String, String)> _syncTableEntity = [
    ('thoughts', 'thought'),
    ('todos', 'todo'),
    ('entry_templates', 'template'),
    ('tag_categories', 'tagCategory'),
    ('tags', 'tag'),
    ('attachments', 'attachment'),
    ('comments', 'comment'),
    ('reactions', 'reaction'),
    ('event_types', 'eventType'),
    ('event_statuses', 'eventStatus'),
    ('calendar_events', 'event'),
  ];

  static List<String> get _syncTables =>
      [for (final t in _syncTableEntity) t.$1];

  /// 触发器：
  /// 1. 任何 UPDATE 自动推进 updated_at（同步 LWW 依据）
  /// 2. 任何 DELETE 写入墓碑（跨设备删除）
  /// 应用远端快照时把 sync_states.applying 置 1，抑制两类触发器。
  Future<void> _createSyncTriggers() async {
    const applying = "COALESCE((SELECT value FROM sync_states "
        "WHERE key = 'applying'), '0') <> '1'";
    const now = "CAST((julianday('now') - 2440587.5) * 86400000 AS INTEGER)";
    for (final (table, entity) in _syncTableEntity) {
      await customStatement('''
CREATE TRIGGER IF NOT EXISTS sync_touch_$table
AFTER UPDATE ON $table
WHEN $applying AND NEW.updated_at = OLD.updated_at
BEGIN
  UPDATE $table SET updated_at = $now WHERE id = NEW.id;
END
''');
      await customStatement('''
CREATE TRIGGER IF NOT EXISTS sync_tomb_$table
AFTER DELETE ON $table
WHEN $applying
BEGIN
  INSERT OR REPLACE INTO sync_tombstones(uid, entity, deleted_at)
  VALUES (OLD.uid, '$entity', $now);
END
''');
    }
  }

  /// 设置同步应用标记（应用远端快照期间抑制触发器）
  Future<void> setSyncApplying(bool value) async {
    await into(syncStates).insertOnConflictUpdate(
      SyncStatesCompanion.insert(
        key: 'applying',
        value: value ? '1' : '0',
      ),
    );
  }

  /// 播种内置"心情"高级标签组及其预设选项（不可删除）
  Future<void> _seedMoodCategory() async {
    final categoryName = seedUseChinese ? '心情' : 'Mood';
    final existing = await (select(tagCategories)
          ..where((c) => c.builtin.equals(true)))
        .getSingleOrNull();
    final categoryId = existing?.id ??
        await into(tagCategories).insert(
          TagCategoriesCompanion.insert(
            name: categoryName,
            builtin: const Value(true),
          ),
        );
    for (final preset in moodPresets) {
      final presetName = seedUseChinese ? preset.nameZh : preset.nameEn;
      final dup = await (select(tags)
            ..where((t) =>
                t.name.equals(presetName) & t.categoryId.equals(categoryId)))
          .getSingleOrNull();
      if (dup != null) continue;
      await into(tags).insert(
        TagsCompanion.insert(
          name: presetName,
          categoryId: Value(categoryId),
          icon: Value(preset.icon.codePoint),
          color: Value(preset.color),
        ),
      );
    }
  }

  /// 健康检查：quick_check + 业务表可读
  Future<bool> isHealthy() async {
    try {
      final rows = await customSelect('PRAGMA quick_check').get();
      final ok = rows.isNotEmpty && rows.first.read<String>('quick_check') == 'ok';
      if (!ok) return false;
      await select(tags).get();
      await select(tagCategories).get();
      await select(entryTemplates).get();
      await select(thoughtCategories).get();
      await select(thoughts).get();
      await select(comments).get();
      await select(reactions).get();
      await select(eventTypes).get();
      await select(eventStatuses).get();
      await select(calendarEvents).get();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 插入附件：元数据 + 二进制一次事务写入
  Future<Attachment> insertAttachment({
    required int thoughtId,
    required AttachmentKind kind,
    required String mime,
    required List<int> bytes,
    int? durationMs,
    int? createdAt,
    String? name,
  }) async {
    return transaction(() async {
      final id = await into(attachments).insert(
        AttachmentsCompanion.insert(
          thoughtId: thoughtId,
          kind: kind,
          mime: mime,
          name: Value(name),
          durationMs: Value(durationMs),
          sizeBytes: bytes.length,
          createdAt: createdAt == null ? const Value.absent() : Value(createdAt),
        ),
      );
      await into(attachmentBlobs).insert(
        AttachmentBlobsCompanion.insert(
          attachmentId: Value(id),
          data: Uint8List.fromList(bytes),
        ),
      );
      return (select(attachments)..where((a) => a.id.equals(id))).getSingle();
    });
  }

  Stream<List<Attachment>> watchAttachmentsFor(int thoughtId) {
    return (select(attachments)
          ..where((a) => a.thoughtId.equals(thoughtId))
          ..orderBy([(a) => OrderingTerm.asc(a.id)]))
        .watch();
  }

  Stream<Map<int, List<Attachment>>> watchAllAttachmentMeta() {
    return select(attachments).watch().map((rows) {
      final map = <int, List<Attachment>>{};
      for (final r in rows) {
        map.putIfAbsent(r.thoughtId, () => []).add(r);
      }
      return map;
    });
  }

  Future<List<int>?> attachmentData(int id) async {
    final row = await (select(attachmentBlobs)
            ..where((b) => b.attachmentId.equals(id)))
        .getSingleOrNull();
    return row?.data;
  }

  Future<void> deleteAttachment(int id) async {
    await (delete(attachments)..where((a) => a.id.equals(id))).go();
  }

  /// 清空本空间全部数据并恢复预设心情
  // ---------- 功能开关（每库独立，key-value） ----------

  Future<Map<String, String>> readFeatureFlags() async {
    final rows = await select(featureFlags).get();
    return {for (final r in rows) r.key: r.value};
  }

  Stream<Map<String, String>> watchFeatureFlags() {
    return select(featureFlags).watch().map(
          (rows) => {for (final r in rows) r.key: r.value},
        );
  }

  Future<List<FeatureFlagRecord>> featureFlagRecords() =>
      select(featureFlags).get();

  Future<void> setFeatureFlag(
    String key,
    String value, {
    int? updatedAt,
  }) {
    return into(featureFlags).insertOnConflictUpdate(
      FeatureFlagsCompanion.insert(
        key: key,
        value: value,
        updatedAt: Value(updatedAt ?? DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// 合并一批开关：按 updatedAt 做 LWW
  Future<int> mergeFeatureFlags(
    Map<String, (String, int)> incoming,
  ) async {
    var merged = 0;
    await transaction(() async {
      for (final entry in incoming.entries) {
        final key = entry.key;
        final value = entry.value.$1;
        final updatedAt = entry.value.$2;
        final local = await (select(featureFlags)
              ..where((f) => f.key.equals(key)))
            .getSingleOrNull();
        if (local == null || local.updatedAt < updatedAt) {
          await into(featureFlags).insertOnConflictUpdate(
            FeatureFlagsCompanion.insert(
              key: key,
              value: value,
              updatedAt: Value(updatedAt),
            ),
          );
          merged++;
        }
      }
    });
    return merged;
  }

  Future<void> resetAllData() async {
    await transaction(() async {
      // 全量重置属于本机行为：不生成墓碑，避免把其他设备一并清空
      await setSyncApplying(true);
      await customStatement('DELETE FROM attachment_blobs');
      await customStatement('DELETE FROM attachments');
      await customStatement('DELETE FROM thought_tags');
      await customStatement('DELETE FROM comments');
      await customStatement('DELETE FROM reactions');
      await customStatement('DELETE FROM calendar_events');
      await customStatement('DELETE FROM event_statuses');
      await customStatement('DELETE FROM event_types');
      await customStatement('DELETE FROM calendar_settings');
      await customStatement('DELETE FROM thoughts');
      await customStatement('DELETE FROM thought_categories');
      await customStatement('DELETE FROM tags');
      await customStatement('DELETE FROM tag_categories');
      await customStatement('DELETE FROM entry_templates');
      await customStatement('DELETE FROM sync_tombstones');
      await setSyncApplying(false);
    });
    await _seedMoodCategory();
  }

  /// 重置心情标签组：删除内置组下全部选项，恢复预设
  Future<void> resetMoodTags() async {
    final cat = await (select(tagCategories)
          ..where((c) => c.builtin.equals(true)))
        .getSingleOrNull();
    if (cat != null) {
      await (delete(tags)..where((t) => t.categoryId.equals(cat.id))).go();
    }
    await _seedMoodCategory();
  }

  // ---------- 写作模板 ----------

  Stream<List<EntryTemplate>> watchEntryTemplates() {
    return (select(entryTemplates)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .watch();
  }

  Future<List<EntryTemplate>> _orderedTemplates() {
    return (select(entryTemplates)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .get();
  }

  Future<int> createEntryTemplate({
    required String name,
    required String content,
    int? createdAt,
  }) async {
    final list = await _orderedTemplates();
    return into(entryTemplates).insert(
      EntryTemplatesCompanion.insert(
        name: name,
        content: content,
        sortOrder: Value(list.length),
        createdAt: createdAt == null ? const Value.absent() : Value(createdAt),
      ),
    );
  }

  Future<void> updateEntryTemplate(
    int id, {
    required String name,
    required String content,
  }) {
    return (update(entryTemplates)..where((t) => t.id.equals(id))).write(
      EntryTemplatesCompanion(
        name: Value(name),
        content: Value(content),
      ),
    );
  }

  Future<void> deleteEntryTemplate(int id) {
    return (delete(entryTemplates)..where((t) => t.id.equals(id))).go();
  }

  Future<void> moveEntryTemplate(int id, int delta) async {
    final list = await _orderedTemplates();
    final index = list.indexWhere((t) => t.id == id);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= list.length) return;
    final reordered = [...list];
    reordered.insert(target, reordered.removeAt(index));
    await transaction(() async {
      for (var i = 0; i < reordered.length; i++) {
        await (update(entryTemplates)
              ..where((t) => t.id.equals(reordered[i].id)))
            .write(EntryTemplatesCompanion(sortOrder: Value(i)));
      }
    });
  }

  // ---------- 导出 / 导入（单空间） ----------

  /// 完整导出为纯数据结构（文件读写交给 UI 层）
  Future<Map<String, dynamic>> exportData() async {
    final thoughtRows = await select(thoughts).get();
    final categoryRows = await select(tagCategories).get();
    final tagRows = await select(tags).get();
    final linkRows = await select(thoughtTags).get();
    final thoughtCategoryRows = await select(thoughtCategories).get();
    final attachmentRows = await select(attachments).get();
    final blobRows = await select(attachmentBlobs).get();
    final commentRows = await select(comments).get();
    final reactionRows = await select(reactions).get();
    final templateRows = await _orderedTemplates();
    final typeRows = await select(eventTypes).get();
    final statusRows = await select(eventStatuses).get();
    final eventRows = await select(calendarEvents).get();
    final taskRows = await select(todos).get();
    final featureRows = await select(featureFlags).get();
    final tombstoneRows = await select(syncTombstones).get();
    final typeIdByIndex = <int, int>{
      for (var i = 0; i < typeRows.length; i++) typeRows[i].id: i,
    };
    final tagNameById = {for (final t in tagRows) t.id: t.name};
    final categoryIndexById = <int, int>{
      for (var i = 0; i < categoryRows.length; i++) categoryRows[i].id: i,
    };
    final tagCategoryIndex = <int, int?>{
      for (final t in tagRows)
        t.id: t.categoryId == null ? null : categoryIndexById[t.categoryId],
    };
    final blobById = {for (final b in blobRows) b.attachmentId: b.data};
    final thoughtIndexById = <int, int>{
      for (final t in thoughtRows) t.id: thoughtRows.indexOf(t),
    };
    return {
      'app': 'roost',
      'kind': 'space',
      'schema': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'thoughts': [
        for (final t in thoughtRows)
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
          },
      ],
      'templates': [
        for (final t in templateRows)
          {
            'uid': t.uid,
            'name': t.name,
            'content': t.content,
            'sortOrder': t.sortOrder,
            'createdAt': t.createdAt,
            'updatedAt': t.updatedAt,
          },
      ],
      'tagCategories': [
        for (final c in categoryRows)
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
        for (final t in tagRows)
          {
            'uid': t.uid,
            'name': t.name,
            'category':
                t.categoryId == null ? null : categoryIndexById[t.categoryId],
            'icon': t.icon,
            'glyph': t.glyph,
            'color': t.color,
            'createdAt': t.createdAt,
            'updatedAt': t.updatedAt,
          },
      ],
      'links': [
        for (final l in linkRows)
          if (thoughtIndexById.containsKey(l.thoughtId))
            {
              'thought': thoughtIndexById[l.thoughtId],
              'tag': tagNameById[l.tagId],
              'category': tagCategoryIndex[l.tagId],
            },
      ],
      'thoughtCategories': [
        for (final l in thoughtCategoryRows)
          if (thoughtIndexById.containsKey(l.thoughtId) &&
              categoryIndexById.containsKey(l.categoryId))
            {
              'thought': thoughtIndexById[l.thoughtId],
              'category': categoryIndexById[l.categoryId],
            },
      ],
      'attachments': [
        for (final a in attachmentRows)
          if (blobById.containsKey(a.id) &&
              thoughtIndexById.containsKey(a.thoughtId))
            {
              'uid': a.uid,
              'thought': thoughtIndexById[a.thoughtId],
              'kind': a.kind.value,
              'mime': a.mime,
              'name': a.name,
              'durationMs': a.durationMs,
              'createdAt': a.createdAt,
              'updatedAt': a.updatedAt,
              'data': base64Encode(blobById[a.id]!),
            },
      ],
      'comments': [
        for (final c in commentRows)
          if (thoughtIndexById.containsKey(c.thoughtId))
            {
              'uid': c.uid,
              'thought': thoughtIndexById[c.thoughtId],
              'content': c.content,
              'createdAt': c.createdAt,
              'updatedAt': c.updatedAt,
            },
      ],
      'reactions': [
        for (final r in reactionRows)
          if (thoughtIndexById.containsKey(r.thoughtId))
            {
              'uid': r.uid,
              'thought': thoughtIndexById[r.thoughtId],
              'kind': r.kind.value,
              'createdAt': r.createdAt,
              'updatedAt': r.updatedAt,
            },
      ],
      // 本库自己的日历
      'eventTypes': [
        for (var i = 0; i < typeRows.length; i++)
          {
            'uid': typeRows[i].uid,
            'updatedAt': typeRows[i].updatedAt,
            'name': typeRows[i].name,
            'color': typeRows[i].color,
            'glyph': typeRows[i].glyph,
            'sortOrder': typeRows[i].sortOrder,
            'counter': typeRows[i].counter,
            'kind': typeRows[i].kind.value,
            'statuses': [
              for (final s in statusRows.where((s) => s.typeId == typeRows[i].id))
                {
                  'id': s.id,
                  'uid': s.uid,
                  'updatedAt': s.updatedAt,
                  'name': s.name,
                  'color': s.color,
                  'glyph': s.glyph,
                  'sortOrder': s.sortOrder,
                  'isDone': s.isDone,
                },
            ],
          },
      ],
      'calendarEvents': [
        for (final e in eventRows)
          if (typeIdByIndex.containsKey(e.typeId))
            {
              'uid': e.uid,
              'updatedAt': e.updatedAt,
              'type': typeIdByIndex[e.typeId],
              'title': e.title,
              'startDate': e.startDate,
              'endDate': e.endDate,
              'recurrence': e.recurrence.value,
              'remindMinutes': e.remindMinutes,
              'count': e.count,
              'status': e.statusId,
            },
      ],
      'todos': [
        for (final t in taskRows)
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
      'featureFlags': [
        for (final f in featureRows)
          {'key': f.key, 'value': f.value, 'updatedAt': f.updatedAt},
      ],
      'tombstones': [
        for (final t in tombstoneRows)
          {'uid': t.uid, 'entity': t.entity, 'deletedAt': t.deletedAt},
      ],
    };
  }

  /// 导入（合并）：同日同内容同创建时间去重；标签按名称合并；返回新增思绪数
  Future<int> importData(Map<String, dynamic> data) async {
    final thoughtsIn = (data['thoughts'] as List?) ?? const [];
    final templatesIn = (data['templates'] as List?) ?? const [];
    final categoriesIn = (data['tagCategories'] as List?) ?? const [];
    final tagsIn = (data['tags'] as List?) ?? const [];
    final linksIn = (data['links'] as List?) ?? const [];
    final thoughtCategoriesIn =
        (data['thoughtCategories'] as List?) ?? const [];
    final attachmentsIn = (data['attachments'] as List?) ?? const [];
    final commentsIn = (data['comments'] as List?) ?? const [];
    final reactionsIn = (data['reactions'] as List?) ?? const [];
    final typesIn = (data['eventTypes'] as List?) ?? const [];
    final eventsIn = (data['calendarEvents'] as List?) ?? const [];
    final todosIn = (data['todos'] as List?) ?? const [];
    var imported = 0;
    await transaction(() async {
      final thoughtIdByIndex = <int, int>{};
      final importedIndexes = <int>{};
      for (var i = 0; i < thoughtsIn.length; i++) {
        final m = thoughtsIn[i] as Map;
        final content = (m['content'] ?? '') as String;
        final day = (m['day'] ?? '') as String;
        final createdAt = (m['createdAt'] as num?)?.toInt() ?? 0;
        final updatedAt = (m['updatedAt'] as num?)?.toInt() ?? createdAt;
        if (content.isEmpty || day.isEmpty) continue;
        final dup = await (select(thoughts)
              ..where((t) => t.day.equals(day) &
                  t.createdAt.equals(createdAt) &
                  t.content.equals(content)))
            .getSingleOrNull();
        if (dup != null) {
          thoughtIdByIndex[i] = dup.id;
          continue;
        }
        final uidRaw = m['uid'] as String?;
        final id = await into(thoughts).insert(
          ThoughtsCompanion.insert(
            uid: uidRaw == null || uidRaw.isEmpty
                ? const Value.absent()
                : Value(uidRaw),
            content: content,
            day: day,
            createdAt: createdAt,
            updatedAt: updatedAt,
            archivedAt: Value((m['archivedAt'] as num?)?.toInt()),
            deletedAt: Value((m['deletedAt'] as num?)?.toInt()),
            locked: Value((m['locked'] as bool?) ?? false),
            starred: Value((m['starred'] as bool?) ?? false),
            pinnedAt: Value((m['pinnedAt'] as num?)?.toInt()),
            timelineDay: Value(m['timelineDay'] as String?),
          ),
        );
        thoughtIdByIndex[i] = id;
        importedIndexes.add(i);
        imported++;
      }
      for (final raw in templatesIn) {
        final m = raw as Map;
        final name = ((m['name'] ?? '') as String).trim();
        final content = (m['content'] ?? '') as String;
        if (name.isEmpty || content.trim().isEmpty) continue;
        final dup = await (select(entryTemplates)
              ..where((t) => t.name.equals(name)))
            .getSingleOrNull();
        if (dup != null) continue;
        await createEntryTemplate(
          name: name,
          content: content,
          createdAt: (m['createdAt'] as num?)?.toInt(),
        );
      }
      final categoryIdByIndex = <int, int>{};
      for (var i = 0; i < categoriesIn.length; i++) {
        final m = categoriesIn[i] as Map;
        final name = ((m['name'] ?? '') as String).trim();
        if (name.isEmpty) continue;
        final existing = await (select(tagCategories)
              ..where((c) => c.name.equals(name)))
            .getSingleOrNull();
        if (existing != null) {
          categoryIdByIndex[i] = existing.id;
          continue;
        }
        final id = await into(tagCategories).insert(
          TagCategoriesCompanion.insert(
            name: name,
            multi: Value((m['multi'] as bool?) ?? false),
            color: Value((m['color'] as num?)?.toInt()),
            icon: Value((m['icon'] as num?)?.toInt()),
            glyph: Value(m['glyph'] as String?),
            sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
            createdAt: (m['createdAt'] as num?) == null
                ? const Value.absent()
                : Value((m['createdAt'] as num).toInt()),
          ),
        );
        categoryIdByIndex[i] = id;
      }
      for (final raw in tagsIn) {
        final m = raw as Map;
        final name = ((m['name'] ?? '') as String).trim();
        if (name.isEmpty) continue;
        final catIndex = (m['category'] as num?)?.toInt();
        await getOrCreateTag(
          name,
          categoryId: catIndex == null ? null : categoryIdByIndex[catIndex],
          icon: (m['icon'] as num?)?.toInt(),
          glyph: m['glyph'] as String?,
          color: (m['color'] as num?)?.toInt(),
          createdAt: (m['createdAt'] as num?)?.toInt(),
        );
      }
      for (final raw in linksIn) {
        final m = raw as Map;
        final tid = thoughtIdByIndex[(m['thought'] as num?)?.toInt() ?? -1];
        final tagName = m['tag'] as String?;
        if (tid == null || tagName == null) continue;
        final catIndex = (m['category'] as num?)?.toInt();
        final tag = await tagByName(
          tagName,
          categoryId: catIndex == null ? null : categoryIdByIndex[catIndex],
        );
        if (tag == null) continue;
        await into(thoughtTags).insert(
          ThoughtTagsCompanion.insert(thoughtId: tid, tagId: tag.id),
          mode: InsertMode.insertOrIgnore,
        );
      }
      for (final raw in attachmentsIn) {
        final m = raw as Map;
        final index = (m['thought'] as num?)?.toInt() ?? -1;
        if (!importedIndexes.contains(index)) continue;
        final kindIdx = (m['kind'] as num?)?.toInt() ?? 0;
        if (kindIdx < 0 || kindIdx >= AttachmentKind.values.length) continue;
        final b64 = m['data'] as String?;
        if (b64 == null || b64.isEmpty) continue;
        late final List<int> bytes;
        try {
          bytes = base64Decode(b64);
        } catch (_) {
          continue;
        }
        final attachmentId = await into(attachments).insert(
          AttachmentsCompanion.insert(
            uid: _uidValue(m['uid']),
            thoughtId: thoughtIdByIndex[index]!,
            kind: AttachmentKind.values[kindIdx],
            mime: (m['mime'] ?? '') as String,
            name: Value(m['name'] as String?),
            durationMs: Value((m['durationMs'] as num?)?.toInt()),
            sizeBytes: bytes.length,
            createdAt: (m['createdAt'] as num?) == null
                ? const Value.absent()
                : Value((m['createdAt'] as num).toInt()),
            updatedAt: Value((m['updatedAt'] as num?)?.toInt() ??
                ((m['createdAt'] as num?)?.toInt() ?? 0)),
          ),
        );
        await into(attachmentBlobs).insert(
          AttachmentBlobsCompanion.insert(
            attachmentId: Value(attachmentId),
            data: Uint8List.fromList(bytes),
          ),
        );
      }
      for (final raw in thoughtCategoriesIn) {
        final m = raw as Map;
        final tid = thoughtIdByIndex[(m['thought'] as num?)?.toInt() ?? -1];
        final cid = categoryIdByIndex[(m['category'] as num?)?.toInt() ?? -1];
        if (tid == null || cid == null) continue;
        await into(thoughtCategories).insert(
          ThoughtCategoriesCompanion.insert(
            thoughtId: tid,
            categoryId: cid,
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
      for (final raw in commentsIn) {
        final m = raw as Map;
        final tid = thoughtIdByIndex[(m['thought'] as num?)?.toInt() ?? -1];
        final content = ((m['content'] ?? '') as String).trim();
        if (tid == null || content.isEmpty) continue;
        await into(comments).insert(
          CommentsCompanion.insert(
            uid: _uidValue(m['uid']),
            thoughtId: tid,
            content: content,
            createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
            updatedAt: Value((m['updatedAt'] as num?)?.toInt() ??
                ((m['createdAt'] as num?)?.toInt() ?? 0)),
          ),
        );
      }
      for (final raw in reactionsIn) {
        final m = raw as Map;
        final tid = thoughtIdByIndex[(m['thought'] as num?)?.toInt() ?? -1];
        final kind =
            ReactionKind.fromValue((m['kind'] as num?)?.toInt() ?? -1);
        if (tid == null || kind == null) continue;
        await into(reactions).insert(
          ReactionsCompanion.insert(
            uid: _uidValue(m['uid']),
            thoughtId: tid,
            kind: kind,
            createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
            updatedAt: Value((m['updatedAt'] as num?)?.toInt() ??
                ((m['createdAt'] as num?)?.toInt() ?? 0)),
          ),
        );
      }
      // 本库日历
      final typeIdByIndex = <int, int>{};
      final statusIdMap = <int, int>{};
      for (var i = 0; i < typesIn.length; i++) {
        final m = typesIn[i] as Map;
        final name = ((m['name'] ?? '') as String).trim();
        if (name.isEmpty) continue;
        final existing = await (select(eventTypes)
              ..where((t) => t.name.equals(name)))
            .getSingleOrNull();
        final id = existing?.id ??
            await into(eventTypes).insert(
              EventTypesCompanion.insert(
                uid: _uidValue(m['uid']),
                name: name,
                color: (m['color'] as num?)?.toInt() ?? 0xFF4A7DC4,
                glyph: Value(m['glyph'] as String?),
                sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                counter: Value((m['counter'] as bool?) ?? false),
                kind: Value(EventTypeKind.fromValue(
                    (m['kind'] as num?)?.toInt() ?? 0)),
                updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
              ),
            );
        typeIdByIndex[i] = id;
        for (final sRaw in (m['statuses'] as List?) ?? const []) {
          final sm = sRaw as Map;
          final sName = ((sm['name'] ?? '') as String).trim();
          if (sName.isEmpty) continue;
          final oldSid = (sm['id'] as num?)?.toInt();
          final dup = await (select(eventStatuses)
                ..where((s) => s.typeId.equals(id) & s.name.equals(sName)))
              .getSingleOrNull();
          final sid = dup?.id ??
              await into(eventStatuses).insert(
                EventStatusesCompanion.insert(
                  uid: _uidValue(sm['uid']),
                  typeId: id,
                  name: sName,
                  color: (sm['color'] as num?)?.toInt() ?? 0xFF9E9E9E,
                  glyph: Value((sm['glyph'] ?? '') as String),
                  sortOrder: Value((sm['sortOrder'] as num?)?.toInt() ?? 0),
                  isDone: Value((sm['isDone'] as bool?) ?? false),
                  updatedAt:
                      Value((sm['updatedAt'] as num?)?.toInt() ?? 0),
                ),
              );
          if (oldSid != null) statusIdMap[oldSid] = sid;
        }
      }
      for (final raw in eventsIn) {
        final m = raw as Map;
        final typeId = typeIdByIndex[(m['type'] as num?)?.toInt() ?? -1];
        final start = m['startDate'] as String?;
        if (typeId == null || start == null || start.isEmpty) continue;
        final rawStatus = (m['status'] as num?)?.toInt();
        final eventUid = m['uid'] as String?;
        if (eventUid != null && eventUid.isNotEmpty) {
          final dupEvent = await (select(calendarEvents)
                ..where((e) => e.uid.equals(eventUid)))
              .getSingleOrNull();
          if (dupEvent != null) continue;
        }
        await into(calendarEvents).insert(
          CalendarEventsCompanion.insert(
            uid: _uidValue(m['uid']),
            typeId: typeId,
            title: Value(m['title'] as String?),
            startDate: start,
            endDate: Value(m['endDate'] as String?),
            recurrence: Value(_parseRecurrence(m['recurrence'])),
            remindMinutes: Value((m['remindMinutes'] as num?)?.toInt()),
            count: Value((m['count'] as num?)?.toInt() ?? 1),
            statusId:
                Value(rawStatus == null ? null : statusIdMap[rawStatus]),
            updatedAt: Value((m['updatedAt'] as num?)?.toInt() ?? 0),
          ),
        );
      }
      for (final raw in todosIn) {
        final m = raw as Map;
        final title = ((m['title'] ?? '') as String).trim();
        if (title.isEmpty) continue;
        final uid = m['uid'] as String?;
        final updatedAt = (m['updatedAt'] as num?)?.toInt() ?? 0;
        final dueDate = m['dueDate'] as String?;
        final doneAt = (m['doneAt'] as num?)?.toInt();
        final priority = (m['priority'] as num?)?.toInt() ?? 0;
        final remind = (m['remind'] as bool?) ?? false;
        final thoughtUid = m['thoughtUid'] as String?;
        final note = (m['note'] as String?) ?? '';
        final createdAt = (m['createdAt'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch;
        if (uid != null && uid.isNotEmpty) {
          final dup = await (select(todos)..where((t) => t.uid.equals(uid)))
              .getSingleOrNull();
          if (dup != null) {
            if (dup.updatedAt < updatedAt) {
              await (update(todos)..where((t) => t.id.equals(dup.id))).write(
                TodosCompanion(
                  title: Value(title),
                  note: Value(note),
                  dueDate: Value(dueDate),
                  doneAt: Value(doneAt),
                  priority: Value(priority),
                  remind: Value(remind),
                  thoughtUid: Value(thoughtUid),
                  updatedAt: Value(updatedAt),
                ),
              );
            }
            continue;
          }
        }
        await into(todos).insert(
          TodosCompanion.insert(
            uid: _uidValue(uid),
            title: title,
            note: Value(note),
            dueDate: Value(dueDate),
            doneAt: Value(doneAt),
            priority: Value(priority),
            remind: Value(remind),
            thoughtUid: Value(thoughtUid),
            createdAt: Value(createdAt),
            updatedAt: Value(updatedAt),
          ),
        );
      }
      for (final raw in (data['featureFlags'] as List?) ?? const []) {
        final m = raw as Map;
        final key = m['key'] as String?;
        final value = m['value'] as String?;
        if (key == null || key.isEmpty || value == null) continue;
        final updatedAt = (m['updatedAt'] as num?)?.toInt() ?? 0;
        final local = await (select(featureFlags)
              ..where((f) => f.key.equals(key)))
            .getSingleOrNull();
        if (local == null || local.updatedAt < updatedAt) {
          await into(featureFlags).insertOnConflictUpdate(
            FeatureFlagsCompanion.insert(
              key: key,
              value: value,
              updatedAt: Value(updatedAt),
            ),
          );
        }
      }
      for (final raw in (data['tombstones'] as List?) ?? const []) {
        final m = raw as Map;
        final uid = m['uid'] as String?;
        final entity = m['entity'] as String?;
        final deletedAt = (m['deletedAt'] as num?)?.toInt() ?? 0;
        if (uid == null || entity == null) continue;
        await into(syncTombstones).insertOnConflictUpdate(
          SyncTombstonesCompanion.insert(
            uid: uid,
            entity: entity,
            deletedAt: deletedAt,
          ),
        );
      }
    });
    return imported;
  }

  // ---------- 日历（属于本库） ----------

  Future<String?> getSetting(String key) async {
    final row = await (select(calendarSettings)
          ..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await into(calendarSettings).insertOnConflictUpdate(
      CalendarSettingsCompanion.insert(key: key, value: value),
    );
  }

  /// 每周起始日：0 = 周日，1 = 周一
  Future<int?> get weekStartIndex async {
    final raw = await getSetting('weekStart');
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> setWeekStartIndex(int value) =>
      setSetting('weekStart', value.toString());

  Stream<List<EventType>> watchEventTypes() {
    return (select(eventTypes)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .watch();
  }

  Stream<List<CalendarEvent>> watchEvents() {
    return (select(calendarEvents)
          ..orderBy([(e) => OrderingTerm.asc(e.startDate)]))
        .watch();
  }

  Stream<List<EventStatus>> watchEventStatuses() {
    return (select(eventStatuses)..orderBy([
          (s) => OrderingTerm.asc(s.typeId),
          (s) => OrderingTerm.asc(s.sortOrder),
          (s) => OrderingTerm.asc(s.id),
        ]))
        .watch();
  }

  /// 待办聚合：跨类型汇总本库所有"未完成"事件
  Stream<List<TodoItem>> watchTodos() {
    final q = select(calendarEvents).join([
      innerJoin(eventTypes, eventTypes.id.equalsExp(calendarEvents.typeId)),
      leftOuterJoin(
          eventStatuses, eventStatuses.id.equalsExp(calendarEvents.statusId)),
    ])
      ..orderBy([
        OrderingTerm.asc(calendarEvents.startDate),
        OrderingTerm.asc(calendarEvents.id),
      ]);
    return q.watch().asyncMap((rows) async {
      final allStatuses = await select(eventStatuses).get();
      final doneByType = <int, EventStatus>{};
      for (final s in allStatuses) {
        if (!s.isDone) continue;
        final cur = doneByType[s.typeId];
        if (cur == null || s.sortOrder < cur.sortOrder) {
          doneByType[s.typeId] = s;
        }
      }
      final items = <TodoItem>[];
      for (final r in rows) {
        final type = r.readTable(eventTypes);
        final doneStatus = doneByType[type.id];
        if (doneStatus == null) continue;
        final status = r.read(eventStatuses.id) == null
            ? null
            : r.readTable(eventStatuses);
        if (status?.isDone ?? false) continue;
        items.add(TodoItem(
          event: r.readTable(calendarEvents),
          type: type,
          status: status,
          doneStatusId: doneStatus.id,
        ));
      }
      return items;
    });
  }

  Future<List<EventStatus>> statusesFor(int typeId) {
    return (select(eventStatuses)
          ..where((s) => s.typeId.equals(typeId))
          ..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
        .get();
  }

  Future<int> createEventType({
    required String name,
    required int color,
    String? glyph,
    bool counter = false,
    EventTypeKind kind = EventTypeKind.custom,
    List<EventStatusesCompanion> statuses = const [],
  }) async {
    return transaction(() async {
      final typeId = await into(eventTypes).insert(
        EventTypesCompanion.insert(
          name: name,
          color: color,
          glyph: Value(glyph),
          counter: Value(counter),
          kind: Value(kind),
        ),
      );
      for (final s in statuses) {
        await into(eventStatuses).insert(
          EventStatusesCompanion.insert(
            typeId: typeId,
            name: s.name.value,
            color: s.color.value,
            glyph: s.glyph,
            sortOrder: s.sortOrder,
            isDone: s.isDone,
          ),
        );
      }
      return typeId;
    });
  }

  Future<void> updateEventType(
    int id, {
    required String name,
    required int color,
    String? glyph,
    bool counter = false,
    EventTypeKind kind = EventTypeKind.custom,
  }) {
    return (update(eventTypes)..where((t) => t.id.equals(id))).write(
      EventTypesCompanion(
        name: Value(name),
        color: Value(color),
        glyph: Value(glyph),
        counter: Value(counter),
        kind: Value(kind),
      ),
    );
  }

  Future<int> createEventStatus({
    required int typeId,
    required String name,
    required int color,
    String glyph = '',
    int sortOrder = 0,
    bool isDone = false,
  }) {
    return into(eventStatuses).insert(
      EventStatusesCompanion.insert(
        typeId: typeId,
        name: name,
        color: color,
        glyph: Value(glyph),
        sortOrder: Value(sortOrder),
        isDone: Value(isDone),
      ),
    );
  }

  Future<void> updateEventStatus(
    int id, {
    required String name,
    required int color,
    String glyph = '',
    bool isDone = false,
  }) {
    return (update(eventStatuses)..where((s) => s.id.equals(id))).write(
      EventStatusesCompanion(
        name: Value(name),
        color: Value(color),
        glyph: Value(glyph),
        isDone: Value(isDone),
      ),
    );
  }

  Future<void> deleteEventStatus(int id) {
    return (delete(eventStatuses)..where((s) => s.id.equals(id))).go();
  }

  Future<void> deleteEventType(int id) {
    return (delete(eventTypes)..where((t) => t.id.equals(id))).go();
  }

  Future<int> insertEvent({
    required int typeId,
    required String startDate,
    String? endDate,
    String? title,
    EventRecurrence recurrence = EventRecurrence.none,
    int? statusId,
    int? remindMinutes,
  }) {
    return into(calendarEvents).insert(
      CalendarEventsCompanion.insert(
        typeId: typeId,
        title: Value(title),
        startDate: startDate,
        endDate: Value(endDate),
        recurrence: Value(recurrence),
        count: const Value(1),
        statusId: Value(statusId),
        remindMinutes: Value(remindMinutes),
      ),
    );
  }

  Future<void> updateEvent(
    int id, {
    required String startDate,
    String? endDate,
    String? title,
    EventRecurrence recurrence = EventRecurrence.none,
    int? statusId,
    int? remindMinutes,
  }) {
    return (update(calendarEvents)..where((e) => e.id.equals(id))).write(
      CalendarEventsCompanion(
        title: Value(title),
        startDate: Value(startDate),
        endDate: Value(endDate),
        recurrence: Value(recurrence),
        statusId: Value(statusId),
        remindMinutes: Value(remindMinutes),
      ),
    );
  }

  Future<void> completeTodo(TodoItem item) {
    return (update(calendarEvents)..where((e) => e.id.equals(item.event.id)))
        .write(CalendarEventsCompanion(statusId: Value(item.doneStatusId)));
  }

  Future<void> setEventStatus(int eventId, int? statusId) {
    return (update(calendarEvents)..where((e) => e.id.equals(eventId)))
        .write(CalendarEventsCompanion(statusId: Value(statusId)));
  }

  Future<void> deleteEvent(int id) {
    return (delete(calendarEvents)..where((e) => e.id.equals(id))).go();
  }

  Future<void> incrementCounter({
    required int typeId,
    required String date,
  }) async {
    final existing = await (select(calendarEvents)..where(
            (e) =>
                e.typeId.equals(typeId) &
                e.startDate.equals(date) &
                e.endDate.isNull()))
        .getSingleOrNull();
    if (existing == null) {
      await into(calendarEvents).insert(
        CalendarEventsCompanion.insert(
          typeId: typeId,
          startDate: date,
          count: const Value(1),
        ),
      );
    } else {
      await (update(calendarEvents)..where((e) => e.id.equals(existing.id)))
          .write(CalendarEventsCompanion(count: Value(existing.count + 1)));
    }
  }

  Future<void> decrementCounter({
    required int typeId,
    required String date,
  }) async {
    final existing = await (select(calendarEvents)..where(
            (e) =>
                e.typeId.equals(typeId) &
                e.startDate.equals(date) &
                e.endDate.isNull()))
        .getSingleOrNull();
    if (existing == null) return;
    if (existing.count <= 1) {
      await deleteEvent(existing.id);
    } else {
      await (update(calendarEvents)..where((e) => e.id.equals(existing.id)))
          .write(CalendarEventsCompanion(count: Value(existing.count - 1)));
    }
  }

  /// 事件在某年覆盖的日期（yyyy-MM-dd 升序）
  static List<String> eventDaysInYear(CalendarEvent e, int year) {
    final start = DateTime.parse(e.startDate);
    if (e.recurrence != EventRecurrence.none) {
      return [
        for (final d in recurringDays(e, year)) formatDay(d),
      ];
    }
    final end = DateTime.parse(e.endDate ?? e.startDate);
    final yearStart = DateTime(year, 1, 1);
    final yearEnd = DateTime(year, 12, 31);
    final from = start.isBefore(yearStart) ? yearStart : start;
    final to = end.isAfter(yearEnd) ? yearEnd : end;
    if (to.isBefore(from)) return const [];
    final days = <String>[];
    for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
      days.add(formatDay(d));
    }
    return days;
  }

  /// 某个重复事件在指定年份内发生的日期
  static List<DateTime> recurringDays(CalendarEvent e, int year) {
    final start = DateTime.parse(e.startDate);
    final recEnd =
        e.endDate == null ? null : DateTime.parse(e.endDate ?? e.startDate);
    final yearStart = DateTime(year, 1, 1);
    final yearEnd = DateTime(year, 12, 31);
    final out = <DateTime>[];
    switch (e.recurrence) {
      case EventRecurrence.weekly:
        var d = start;
        if (d.isBefore(yearStart)) {
          final weeks = yearStart.difference(d).inDays ~/ 7;
          d = d.add(Duration(days: weeks * 7));
          while (d.isBefore(yearStart)) {
            d = d.add(const Duration(days: 7));
          }
        }
        while (!d.isAfter(yearEnd)) {
          if (recEnd != null && d.isAfter(recEnd)) break;
          out.add(d);
          d = d.add(const Duration(days: 7));
        }
      case EventRecurrence.monthly:
        for (var m = 1; m <= 12; m++) {
          final d = DateTime(year, m, start.day);
          if (d.month != m) continue; // 该月没有这一天
          if (d.isBefore(start)) continue;
          if (recEnd != null && d.isAfter(recEnd)) break;
          if (d.isBefore(yearStart) || d.isAfter(yearEnd)) continue;
          out.add(d);
        }
      case EventRecurrence.yearly:
        if (start.day <= DateTime(year, start.month + 1, 0).day) {
          final d = DateTime(year, start.month, start.day);
          if (!d.isBefore(start) &&
              (recEnd == null || !d.isAfter(recEnd)) &&
              !d.isBefore(yearStart) &&
              !d.isAfter(yearEnd)) {
            out.add(d);
          }
        }
      case EventRecurrence.none:
        break;
    }
    return out;
  }

  /// 下一次发生（提醒排期用）；没有未来发生则返回 null
  static DateTime? nextOccurrence(CalendarEvent e, DateTime from) {
    final start = DateTime.parse(e.startDate);
    final today = DateTime(from.year, from.month, from.day);
    if (e.recurrence == EventRecurrence.none) {
      return start.isBefore(today) ? null : start;
    }
    final recEnd =
        e.endDate == null ? null : DateTime.parse(e.endDate ?? e.startDate);
    for (var i = 0; i < 400; i++) {
      DateTime? d;
      switch (e.recurrence) {
        case EventRecurrence.weekly:
          d = start.add(Duration(days: 7 * i));
        case EventRecurrence.monthly:
          final m = DateTime(start.year, start.month + i, start.day);
          d = m.month == ((start.month + i - 1) % 12) + 1 ? m : null;
        case EventRecurrence.yearly:
          final y = DateTime(start.year + i, start.month, start.day);
          d = y.month == start.month ? y : null;
        case EventRecurrence.none:
          d = null;
      }
      if (d == null) continue;
      if (recEnd != null && d.isAfter(recEnd)) return null;
      if (d.isBefore(today)) continue;
      return d;
    }
    return null;
  }

  static EventRecurrence _parseRecurrence(dynamic raw) {
    final v = (raw as num?)?.toInt() ?? 0;
    if (v < 0 || v >= EventRecurrence.values.length) {
      return EventRecurrence.none;
    }
    return EventRecurrence.values[v];
  }

  static Value<String> _uidValue(dynamic raw) {
    return raw is String && raw.isNotEmpty ? Value(raw) : const Value.absent();
  }

  static QueryExecutor _open(String name) {
    return driftDatabase(
      name: name,
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  // ---------- 思绪：写入 ----------

  Future<int> insertThought({
    required String content,
    required String day,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool locked = false,
    bool starred = false,
    int? archivedAt,
    int? deletedAt,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(thoughts).insert(
      ThoughtsCompanion.insert(
        content: content,
        day: day,
        createdAt: createdAt?.millisecondsSinceEpoch ?? now,
        updatedAt: updatedAt?.millisecondsSinceEpoch ?? now,
        locked: Value(locked),
        starred: Value(starred),
        archivedAt: Value(archivedAt),
        deletedAt: Value(deletedAt),
      ),
    );
  }

  /// 更新内容；传 [day] 即改记录日
  Future<int> updateThought(int id, String content, {String? day}) {
    return (update(thoughts)..where((t) => t.id.equals(id))).write(
      ThoughtsCompanion(
        content: Value(content),
        day: day == null ? const Value.absent() : Value(day),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> setThoughtLocked(int id, bool locked) {
    return (update(thoughts)..where((t) => t.id.equals(id)))
        .write(ThoughtsCompanion(locked: Value(locked)));
  }

  Future<void> setThoughtPinned(int id, bool pinned) {
    return (update(thoughts)..where((t) => t.id.equals(id))).write(
      ThoughtsCompanion(
        pinnedAt: pinned
            ? Value(DateTime.now().millisecondsSinceEpoch)
            : const Value(null),
      ),
    );
  }

  Future<void> setThoughtStarred(int id, bool starred) {
    return (update(thoughts)..where((t) => t.id.equals(id)))
        .write(ThoughtsCompanion(starred: Value(starred)));
  }

  Future<int> deleteThought(int id) async {
    await deleteDraft(id);
    return (delete(thoughts)..where((t) => t.id.equals(id))).go();
  }

  // ---------- 待办 ----------

  /// 全部待办：未完成在前，再按截止日、优先级排序
  Stream<List<TodoTask>> watchTasks() {
    return (select(todos)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch()
        .map((rows) => rows.toList()..sort(compareTasks));
  }

  /// 与 [watchTasks] 相同的排序规则，供聚合视图使用
  static int compareTasks(TodoTask a, TodoTask b) {
    final aDone = a.doneAt != null;
    final bDone = b.doneAt != null;
    if (aDone != bDone) return aDone ? 1 : -1;
    if (a.dueDate != null || b.dueDate != null) {
      if (a.dueDate == null) return 1;
      if (b.dueDate == null) return -1;
      final byDue = a.dueDate!.compareTo(b.dueDate!);
      if (byDue != 0) return byDue;
    }
    if (a.priority != b.priority) return b.priority.compareTo(a.priority);
    return b.createdAt.compareTo(a.createdAt);
  }

  Future<int> createTask({
    required String title,
    String note = '',
    String? dueDate,
    int priority = 0,
    bool remind = false,
    String? thoughtUid,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(todos).insert(
      TodosCompanion.insert(
        title: title,
        note: Value(note),
        dueDate: Value(dueDate),
        priority: Value(priority),
        remind: Value(remind),
        thoughtUid: Value(thoughtUid),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateTask(
    int id, {
    required String title,
    required String note,
    required String? dueDate,
    required int priority,
    required bool remind,
    required String? thoughtUid,
  }) {
    return (update(todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        title: Value(title),
        note: Value(note),
        dueDate: Value(dueDate),
        priority: Value(priority),
        remind: Value(remind),
        thoughtUid: Value(thoughtUid),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> setTaskDone(int id, bool done) {
    return (update(todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        doneAt: Value(
            done ? DateTime.now().millisecondsSinceEpoch : null),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> deleteTask(int id) {
    return (delete(todos)..where((t) => t.id.equals(id))).go();
  }

  Future<TodoTask?> taskByUid(String uid) {
    return (select(todos)..where((t) => t.uid.equals(uid)))
        .getSingleOrNull();
  }

  // ---------- 时间线 ----------

  /// 手动加入时间线的思绪（按时间线日期倒序）
  Stream<List<ThoughtEntry>> watchTimelineThoughts() {
    return (select(thoughts)
          ..where((t) =>
              t.timelineDay.isNotNull() &
              t.archivedAt.isNull() &
              t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.timelineDay),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// 设置/清除思绪的时间线日期（yyyy-MM-dd）；传 null 即移出时间线
  Future<void> setThoughtTimelineDay(int id, String? day) {
    return (update(thoughts)..where((t) => t.id.equals(id))).write(
      ThoughtsCompanion(
        timelineDay: Value(day),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  // ---------- 草稿 ----------

  static String _draftKey(int? thoughtId) =>
      thoughtId == null ? 'new' : 't$thoughtId';

  Future<EntryDraft?> draftFor(int? thoughtId) {
    return (select(drafts)
          ..where((d) => d.draftKey.equals(_draftKey(thoughtId))))
        .getSingleOrNull();
  }

  Future<void> saveDraft({
    int? thoughtId,
    required String content,
    required String day,
  }) {
    return into(drafts).insertOnConflictUpdate(
      DraftsCompanion.insert(
        draftKey: _draftKey(thoughtId),
        thoughtId: Value(thoughtId),
        content: content,
        day: day,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> deleteDraft(int? thoughtId) {
    return (delete(drafts)
          ..where((d) => d.draftKey.equals(_draftKey(thoughtId))))
        .go();
  }

  // ---------- 思绪：查询 ----------

  /// 搜索（内容 LIKE + 可选标签），搜索时排除私密
  Stream<List<ThoughtEntry>> watchSearch(String query, {String? tagName}) {
    final joined = (select(thoughts)
          ..where((t) {
            final content = query.trim();
            final searching = content.isNotEmpty;
            final match = content.isEmpty
                ? const Constant(true)
                : t.content.like('%$content%');
            return match &
                t.archivedAt.isNull() &
                t.deletedAt.isNull() &
                (searching ? t.locked.equals(false) : const Constant(true));
          })
          ..orderBy([
            (t) => OrderingTerm.desc(t.day),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .join([
      if (tagName != null) ...[
        innerJoin(thoughtTags, thoughtTags.thoughtId.equalsExp(thoughts.id)),
        innerJoin(tags, tags.id.equalsExp(thoughtTags.tagId)),
      ],
    ]);
    if (tagName != null) {
      joined.where(tags.name.equals(tagName));
    }
    return joined.watch().map((rows) {
      final list = rows.map((r) => r.readTable(thoughts)).toList()
        ..sort((a, b) {
          final byDay = b.day.compareTo(a.day);
          return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
        });
      return list;
    });
  }

  /// 某一天的思绪（按时间倒序，仅活跃）
  Stream<List<ThoughtEntry>> watchDay(String day) {
    return (select(thoughts)
          ..where((t) =>
              t.day.equals(day) &
              t.archivedAt.isNull() &
              t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.pinnedAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// 随机漫步：随机抽 N 条旧思绪（仅活跃）
  Future<List<ThoughtEntry>> randomThoughts({int limit = 5}) {
    final now = DateTime.now();
    return (select(thoughts)
          ..where((t) =>
              t.day.equals(formatDay(now)).not() &
              t.archivedAt.isNull() &
              t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(
                  expression: CustomExpression<Object>('RANDOM()'),
                ),
          ])
          ..limit(limit))
        .get();
  }

  /// "那年今日"：历史上同月同日的所有思绪
  Future<List<ThoughtEntry>> onThisDay({required int month, required int day}) {
    final suffix =
        '-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
    return (select(thoughts)
          ..where((t) =>
              t.day.like('%$suffix') &
              t.day.equals(today()).not() &
              t.archivedAt.isNull() &
              t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.day)]))
        .get();
  }

  Stream<List<ThoughtEntry>> watchStarredEntries() {
    return (select(thoughts)
          ..where((t) =>
              t.starred.equals(true) &
              t.archivedAt.isNull() &
              t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.pinnedAt),
            (t) => OrderingTerm.desc(t.day),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// 未删除的全部思绪（含归档），用于待办关联展示
  Stream<List<ThoughtEntry>> watchThoughtIndex() {
    return (select(thoughts)..where((t) => t.deletedAt.isNull())).watch();
  }

  Stream<List<ThoughtEntry>> watchAllEntries() {
    return (select(thoughts)
          ..where((t) => t.archivedAt.isNull() & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.pinnedAt),
            (t) => OrderingTerm.desc(t.day),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// 全局搜索的取值范围：归档与回收站按开关并入
  Stream<List<ThoughtEntry>> watchEntriesForSearch({
    bool includeArchived = false,
    bool includeTrash = false,
  }) {
    return (select(thoughts)
          ..where((t) {
            Expression<bool> cond = const Constant(true);
            if (!includeArchived) cond = cond & t.archivedAt.isNull();
            if (!includeTrash) cond = cond & t.deletedAt.isNull();
            return cond;
          })
          ..orderBy([
            (t) => OrderingTerm.desc(t.day),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  // ---------- 归档与回收站 ----------

  Stream<List<ThoughtEntry>> watchArchivedEntries() {
    return (select(thoughts)
          ..where((t) => t.archivedAt.isNotNull() & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.archivedAt)]))
        .watch();
  }

  Stream<List<ThoughtEntry>> watchTrashedEntries() {
    return (select(thoughts)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .watch();
  }

  Future<void> archiveThought(int id) {
    return (update(thoughts)..where((t) => t.id.equals(id))).write(
      ThoughtsCompanion(
        archivedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> unarchiveThought(int id) {
    return (update(thoughts)..where((t) => t.id.equals(id)))
        .write(const ThoughtsCompanion(archivedAt: Value(null)));
  }

  Future<void> trashThought(int id) async {
    await deleteDraft(id);
    await (update(thoughts)..where((t) => t.id.equals(id))).write(
      ThoughtsCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> restoreThought(int id) {
    return (update(thoughts)..where((t) => t.id.equals(id)))
        .write(const ThoughtsCompanion(deletedAt: Value(null)));
  }

  Future<int> purgeExpiredTrash() {
    final cutoff = DateTime.now()
        .subtract(const Duration(days: trashRetentionDays))
        .millisecondsSinceEpoch;
    return (delete(thoughts)
          ..where((t) =>
              t.deletedAt.isNotNull() & t.deletedAt.isSmallerThanValue(cutoff)))
        .go();
  }

  Future<int> emptyTrash() {
    return (delete(thoughts)..where((t) => t.deletedAt.isNotNull())).go();
  }

  // ---------- 评论与反应 ----------

  Stream<List<Comment>> watchCommentsFor(int thoughtId) {
    return (select(comments)
          ..where((c) => c.thoughtId.equals(thoughtId))
          ..orderBy([
            (c) => OrderingTerm.asc(c.createdAt),
            (c) => OrderingTerm.asc(c.id),
          ]))
        .watch();
  }

  Stream<List<Reaction>> watchReactionsFor(int thoughtId) {
    return (select(reactions)
          ..where((r) => r.thoughtId.equals(thoughtId))
          ..orderBy([
            (r) => OrderingTerm.asc(r.createdAt),
            (r) => OrderingTerm.asc(r.id),
          ]))
        .watch();
  }

  Future<int> addComment({
    required int thoughtId,
    required String content,
    DateTime? createdAt,
  }) {
    final c = content.trim();
    if (c.isEmpty) return Future.value(-1);
    return into(comments).insert(
      CommentsCompanion.insert(
        thoughtId: thoughtId,
        content: c,
        createdAt: createdAt?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> deleteComment(int id) {
    return (delete(comments)..where((c) => c.id.equals(id))).go();
  }

  Future<int> addReaction({
    required int thoughtId,
    required ReactionKind kind,
    DateTime? createdAt,
  }) {
    return into(reactions).insert(
      ReactionsCompanion.insert(
        thoughtId: thoughtId,
        kind: kind,
        createdAt:
            createdAt?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> deleteReaction(int id) {
    return (delete(reactions)..where((r) => r.id.equals(id))).go();
  }

  // ---------- 高级标签组 ----------

  Stream<List<TagCategory>> watchTagCategories() {
    return (select(tagCategories)..orderBy([
          (c) => OrderingTerm.desc(c.builtin),
          (c) => OrderingTerm.asc(c.sortOrder),
          (c) => OrderingTerm.asc(c.id),
        ]))
        .watch();
  }

  Stream<TagCategory?> watchMoodCategory() {
    return (select(tagCategories)..where((c) => c.builtin.equals(true)))
        .watchSingleOrNull();
  }

  Future<int> createTagCategory({
    required String name,
    bool multi = false,
    int? color,
    int? icon,
    String? glyph,
  }) {
    return into(tagCategories).insert(
      TagCategoriesCompanion.insert(
        name: name,
        multi: Value(multi),
        color: Value(color),
        icon: Value(icon),
        glyph: Value(glyph),
      ),
    );
  }

  Future<void> updateTagCategory(
    int id, {
    required String name,
    required bool multi,
    int? color,
    int? icon,
    String? glyph,
  }) {
    return (update(tagCategories)..where((c) => c.id.equals(id))).write(
      TagCategoriesCompanion(
        name: Value(name),
        multi: Value(multi),
        color: Value(color),
        icon: Value(icon),
        glyph: Value(glyph),
      ),
    );
  }

  Future<void> deleteTagCategory(int id) async {
    final cat = await (select(tagCategories)..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    if (cat == null || cat.builtin) return;
    await (delete(tagCategories)..where((c) => c.id.equals(id))).go();
  }

  Future<List<Tag>> categoryTags(int categoryId) {
    return (select(tags)
          ..where((t) => t.categoryId.equals(categoryId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  // ---------- 标签 ----------

  Future<Tag?> tagByName(String name, {int? categoryId}) {
    return (select(tags)
          ..where((t) =>
              t.name.equals(name) &
              (categoryId == null
                  ? t.categoryId.isNull()
                  : t.categoryId.equals(categoryId))))
        .getSingleOrNull();
  }

  Future<Tag> getOrCreateTag(
    String name, {
    int? categoryId,
    int? icon,
    String? glyph,
    int? color,
    int? createdAt,
  }) async {
    final trimmed = name.trim();
    final existing = await tagByName(trimmed, categoryId: categoryId);
    if (existing != null) return existing;
    // 唯一索引兜底：并发/重入时忽略插入，再按名称取回
    await into(tags).insert(
      TagsCompanion.insert(
        name: trimmed,
        categoryId: Value(categoryId),
        icon: Value(icon),
        glyph: Value(glyph),
        color: Value(color),
        createdAt: createdAt == null ? const Value.absent() : Value(createdAt),
      ),
      mode: InsertMode.insertOrIgnore,
    );
    return (await tagByName(trimmed, categoryId: categoryId))!;
  }

  /// 追加一个普通标签（保留已有标签）
  Future<void> addNormalTag(int thoughtId, String name) async {
    final tag = await getOrCreateTag(name);
    await into(thoughtTags).insert(
      ThoughtTagsCompanion.insert(thoughtId: thoughtId, tagId: tag.id),
      mode: InsertMode.insertOrIgnore,
    );
    await _touchThought(thoughtId);
  }

  /// 关联变化也视为思绪更新（同步 LWW 以思绪版本为准）
  Future<void> _touchThought(int id) {
    return (update(thoughts)..where((t) => t.id.equals(id))).write(
      ThoughtsCompanion(
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// 把 source 标签下的思绪全部并入 target，然后删除 source
  Future<int> mergeTag(int sourceId, int targetId) async {
    if (sourceId == targetId) return 0;
    var moved = 0;
    await transaction(() async {
      final joins = await (select(thoughtTags)
            ..where((t) => t.tagId.equals(sourceId)))
          .get();
      final touched = <int>{};
      for (final j in joins) {
        await into(thoughtTags).insert(
          ThoughtTagsCompanion.insert(
            thoughtId: j.thoughtId,
            tagId: targetId,
          ),
          mode: InsertMode.insertOrIgnore,
        );
        touched.add(j.thoughtId);
        moved++;
      }
      for (final id in touched) {
        await _touchThought(id);
      }
      await (delete(thoughtTags)..where((t) => t.tagId.equals(sourceId))).go();
      await (delete(tags)..where((t) => t.id.equals(sourceId))).go();
    });
    return moved;
  }

  /// 清理由历史遗留/异常写入造成的孤立附件与附件数据
  Future<int> cleanupOrphanAttachments() async {
    final orphanAttachments = await customUpdate(
      'DELETE FROM attachments '
      'WHERE thought_id NOT IN (SELECT id FROM thoughts)',
    );
    final orphanBlobs = await customUpdate(
      'DELETE FROM attachment_blobs '
      'WHERE attachment_id NOT IN (SELECT id FROM attachments)',
    );
    return orphanAttachments + orphanBlobs;
  }

  Future<void> setThoughtNormalTags(int thoughtId, List<String> names) async {
    await transaction(() async {
      final normalIds = await (select(tags)
            ..where((t) => t.categoryId.isNull()))
          .get();
      final normalIdSet = normalIds.map((t) => t.id).toSet();
      final joins = await (select(thoughtTags)
            ..where((t) => t.thoughtId.equals(thoughtId)))
          .get();
      for (final j in joins) {
        if (normalIdSet.contains(j.tagId)) {
          await (delete(thoughtTags)
                ..where((t) =>
                    t.thoughtId.equals(thoughtId) & t.tagId.equals(j.tagId)))
              .go();
        }
      }
      final unique =
          names.map((n) => n.trim()).where((n) => n.isNotEmpty).toSet();
      for (final name in unique) {
        final tag = await getOrCreateTag(name);
        await into(thoughtTags).insert(
          ThoughtTagsCompanion.insert(thoughtId: thoughtId, tagId: tag.id),
          mode: InsertMode.insertOrIgnore,
        );
      }
      await _touchThought(thoughtId);
    });
  }

  Future<Set<int>> thoughtCategoryIds(int thoughtId) async {
    final rows = await (select(thoughtCategories)
          ..where((t) => t.thoughtId.equals(thoughtId)))
        .get();
    return rows.map((r) => r.categoryId).toSet();
  }

  Stream<Set<int>> watchThoughtCategoryIds(int thoughtId) {
    return (select(thoughtCategories)
          ..where((t) => t.thoughtId.equals(thoughtId)))
        .watch()
        .map((rows) => rows.map((r) => r.categoryId).toSet());
  }

  Future<void> addThoughtCategory(int thoughtId, int categoryId) async {
    await into(thoughtCategories).insert(
      ThoughtCategoriesCompanion.insert(
        thoughtId: thoughtId,
        categoryId: categoryId,
      ),
      mode: InsertMode.insertOrIgnore,
    );
    await _touchThought(thoughtId);
  }

  Future<void> removeThoughtCategory(int thoughtId, int categoryId) async {
    await transaction(() async {
      final tagRows = await (select(tags)
            ..where((t) => t.categoryId.equals(categoryId)))
          .get();
      for (final t in tagRows) {
        await (delete(thoughtTags)
              ..where((j) =>
                  j.thoughtId.equals(thoughtId) & j.tagId.equals(t.id)))
            .go();
      }
      await (delete(thoughtCategories)
            ..where((j) =>
                j.thoughtId.equals(thoughtId) & j.categoryId.equals(categoryId)))
          .go();
      await _touchThought(thoughtId);
    });
  }

  Future<void> setThoughtCategoryTags(
    int thoughtId,
    int categoryId,
    List<String> names,
  ) async {
    await transaction(() async {
      final cat = await (select(tagCategories)
            ..where((c) => c.id.equals(categoryId)))
          .getSingleOrNull();
      final tagRows = await (select(tags)
            ..where((t) => t.categoryId.equals(categoryId)))
          .get();
      final tagIdSet = tagRows.map((t) => t.id).toSet();
      final joins = await (select(thoughtTags)
            ..where((t) => t.thoughtId.equals(thoughtId)))
          .get();
      for (final j in joins) {
        if (tagIdSet.contains(j.tagId)) {
          await (delete(thoughtTags)
                ..where((t) =>
                    t.thoughtId.equals(thoughtId) & t.tagId.equals(j.tagId)))
              .go();
        }
      }
      var unique =
          names.map((n) => n.trim()).where((n) => n.isNotEmpty).toSet().toList();
      if (cat != null && !cat.multi && unique.length > 1) {
        unique = [unique.first];
      }
      for (final name in unique) {
        final tag = await getOrCreateTag(name, categoryId: categoryId);
        await into(thoughtTags).insert(
          ThoughtTagsCompanion.insert(thoughtId: thoughtId, tagId: tag.id),
          mode: InsertMode.insertOrIgnore,
        );
      }
      await _touchThought(thoughtId);
    });
  }

  Future<List<TagWithCategory>> tagsFor(int thoughtId) async {
    final q = select(thoughtTags).join([
      innerJoin(tags, tags.id.equalsExp(thoughtTags.tagId)),
      leftOuterJoin(tagCategories, tagCategories.id.equalsExp(tags.categoryId)),
    ])
      ..where(thoughtTags.thoughtId.equals(thoughtId));
    final rows = await q.get();
    return rows
        .map((r) => TagWithCategory(
              tag: r.readTable(tags),
              category: r.readTableOrNull(tagCategories),
            ))
        .toList();
  }

  Stream<Map<int, List<TagWithCategory>>> watchAllThoughtTags() {
    final q = select(thoughtTags).join([
      innerJoin(tags, tags.id.equalsExp(thoughtTags.tagId)),
      leftOuterJoin(tagCategories, tagCategories.id.equalsExp(tags.categoryId)),
    ]);
    return q.watch().map((rows) {
      final map = <int, List<TagWithCategory>>{};
      for (final r in rows) {
        map.putIfAbsent(r.read(thoughtTags.thoughtId)!, () => []).add(
              TagWithCategory(
                tag: r.readTable(tags),
                category: r.readTableOrNull(tagCategories),
              ),
            );
      }
      return map;
    });
  }

  Stream<List<TagWithCount>> watchTagsWithCount() {
    final usage = thoughts.id.count();
    final q = select(tags).join([
      leftOuterJoin(
        thoughtTags,
        thoughtTags.tagId.equalsExp(tags.id),
      ),
      leftOuterJoin(
        thoughts,
        thoughts.id.equalsExp(thoughtTags.thoughtId) &
            thoughts.archivedAt.isNull() &
            thoughts.deletedAt.isNull(),
      ),
      leftOuterJoin(
        tagCategories,
        tagCategories.id.equalsExp(tags.categoryId),
      ),
    ])
      ..addColumns([usage])
      ..groupBy([tags.id])
      ..orderBy([
        OrderingTerm.desc(usage),
        OrderingTerm.asc(tags.name),
      ]);
    return q.watch().map(
          (rows) => rows
              .map((r) => TagWithCount(
                    tag: r.readTable(tags),
                    category: r.readTableOrNull(tagCategories),
                    count: r.read(usage) ?? 0,
                  ))
              .toList(),
        );
  }

  Stream<List<ThoughtEntry>> watchEntriesWithTag(int tagId) {
    final q = select(thoughts).join([
      innerJoin(thoughtTags, thoughtTags.thoughtId.equalsExp(thoughts.id)),
    ])
      ..where(thoughtTags.tagId.equals(tagId) &
          thoughts.archivedAt.isNull() &
          thoughts.deletedAt.isNull())
      ..orderBy([
        OrderingTerm.desc(thoughts.day),
        OrderingTerm.desc(thoughts.createdAt),
      ]);
    return q.watch().map((rows) => rows.map((r) => r.readTable(thoughts)).toList());
  }

  Future<void> renameTag(int tagId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    await transaction(() async {
      final target = await (select(tags)..where((t) => t.id.equals(tagId)))
          .getSingleOrNull();
      if (target == null) return;
      final targetCategory = target.categoryId;
      final existing = await (select(tags)
            ..where((t) =>
                t.name.equals(trimmed) &
                (targetCategory == null
                    ? t.categoryId.isNull()
                    : t.categoryId.equals(targetCategory))))
          .getSingleOrNull();
      if (existing != null && existing.id != tagId) {
        final joins = await (select(thoughtTags)
                ..where((t) => t.tagId.equals(tagId)))
            .get();
        for (final row in joins) {
          await into(thoughtTags).insert(
            ThoughtTagsCompanion.insert(
                thoughtId: row.thoughtId, tagId: existing.id),
            mode: InsertMode.insertOrIgnore,
          );
        }
        await (delete(tags)..where((t) => t.id.equals(tagId))).go();
      } else {
        await (update(tags)..where((t) => t.id.equals(tagId)))
            .write(TagsCompanion(name: Value(trimmed)));
      }
    });
  }

  Future<void> setTagAppearance(
    int tagId, {
    int? icon,
    String? glyph,
    int? color,
  }) async {
    await (update(tags)..where((t) => t.id.equals(tagId))).write(
      TagsCompanion(
        icon: Value(icon),
        glyph: Value(glyph),
        color: Value(color),
      ),
    );
  }

  Future<void> setCategoryAppearance(
    int categoryId, {
    int? icon,
    String? glyph,
    int? color,
  }) async {
    await (update(tagCategories)..where((c) => c.id.equals(categoryId))).write(
      TagCategoriesCompanion(
        icon: Value(icon),
        glyph: Value(glyph),
        color: Value(color),
      ),
    );
  }

  Future<void> deleteTag(int tagId) async {
    await (delete(tags)..where((t) => t.id.equals(tagId))).go();
  }
}

/// 标签、其使用数量与所属高级标签组
class TagWithCount {
  final Tag tag;
  final TagCategory? category;
  final int count;

  const TagWithCount({required this.tag, this.category, required this.count});
}

/// 标签及其所属高级标签组（category 为空即普通标签）
class TagWithCategory {
  final Tag tag;
  final TagCategory? category;

  const TagWithCategory({required this.tag, this.category});

  bool get isNormal => category == null;
  bool get isBuiltin => category?.builtin ?? false;
}

/// 待办聚合视图的一条：事件 + 类型 + 当前状态 + 完成态状态 id
class TodoItem {
  final CalendarEvent event;
  final EventType type;
  final EventStatus? status;
  final int doneStatusId;

  const TodoItem({
    required this.event,
    required this.type,
    required this.status,
    required this.doneStatusId,
  });
}
