import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/app_settings.dart';
import 'attachment_io.dart';
import 'data_io.dart';
import 'features.dart';
import 'meta_db.dart';
import 'spaces.dart';
import 'tag_presets.dart';
import 'thoughts_db.dart';
import 'views.dart';

/// 全局数据编排：N 个子库 + 1 个 meta 管理库。
/// - 每个子库是一个完整、对等的 SQLite 文件；
/// - meta 库只存子库注册表、视图定义、视图↔子库关系与当前选择；
/// - 视图只是读取层的跨库聚合，不复制任何数据。
class DataStore extends ChangeNotifier {
  DataStore._()
      : _openSpaceFn = null,
        _openMetaFn = null;

  static final DataStore instance = DataStore._();

  @visibleForTesting
  DataStore.forTest({
    required ThoughtsDb Function(String name) openSpace,
    required MetaDb Function(String name) openMeta,
  })  : _openSpaceFn = openSpace,
        _openMetaFn = openMeta;

  final ThoughtsDb Function(String name)? _openSpaceFn;
  final MetaDb Function(String name)? _openMetaFn;

  ThoughtsDb Function(String name) get _openSpace =>
      _openSpaceFn ?? ((name) => ThoughtsDb(name: name));
  MetaDb Function(String name) get _openMeta =>
      _openMetaFn ?? ((name) => MetaDb(name: name));

  bool get isTest => _openSpaceFn != null;

  // 仅用于从旧版本 SharedPreferences 注册表迁移一次
  static const _legacySpacesKey = 'spaces';
  static const _legacyActiveSpaceKey = 'activeSpace';
  static const _legacyViewsKey = 'views';
  static const _legacyActiveViewKey = 'activeView';

  static const _activeSpaceSetting = 'activeSpace';
  static const _activeViewSetting = 'activeView';

  static final _random = Random();

  final Map<String, ThoughtsDb> _dbs = {};
  // 每个空间的 key-value 功能开关（内存镜像，写入时同步更新）
  final Map<String, Map<String, String>> _featureCache = {};
  MetaDb? _meta;

  List<SpaceMeta> spaces = const [];
  List<RoostView> views = const [];
  String? _activeSpaceId;
  String? _activeViewId;

  int _epoch = 0;
  bool corrupted = false;
  bool ready = false;

  /// 管理库
  MetaDb get metaDb => _meta ??= _openMeta('roost-meta');

  /// 数据库代数：切换空间/重建实例时自增，UI 以此整体重建
  int get epoch => _epoch;

  /// 当前空间启用的功能（同步读取；默认值来自功能目录）
  bool feature(String key, {String? spaceId}) {
    final id = spaceId ?? activeSpace?.id;
    if (id == null) return featureDefaultOf(key);
    return parseFeatureValue(_featureCache[id]?[key], key);
  }

  /// 某个空间已保存的原始 key-value（不补默认值）
  Map<String, String> featureValuesFor(String spaceId) =>
      Map.unmodifiable(_featureCache[spaceId] ?? const {});

  Future<void> reloadFeatures({String? spaceId}) async {
    if (spaceId != null) {
      final handle = spaces.where((s) => s.id == spaceId).firstOrNull;
      if (handle == null) return;
      _featureCache[spaceId] = await handleFor(spaceId).db.readFeatureFlags();
      return;
    }
    for (final meta in spaces) {
      try {
        _featureCache[meta.id] = await handleFor(meta.id).db.readFeatureFlags();
      } catch (_) {}
    }
  }

  Future<void> setFeature(
    String key,
    bool enabled, {
    String? spaceId,
  }) =>
      setFeatureValue(key, encodeFeatureValue(enabled), spaceId: spaceId);

  Future<void> setFeatureValue(
    String key,
    String value, {
    String? spaceId,
  }) async {
    final id = spaceId ?? activeSpace?.id;
    if (id == null) return;
    await handleFor(id).db.setFeatureFlag(key, value);
    (_featureCache[id] ??= {})[key] = value;
    // 关闭视图功能时回到内置「全部」视图，避免停留在无法切换的筛选视图
    if (key == 'views.smart' && !parseFeatureValue(value, key)) {
      final builtin = views.where((v) => v.builtin).firstOrNull;
      if (builtin != null) await setActiveView(builtin.id);
    }
    notifyListeners();
  }

  Future<void> removeFeature(String key, {String? spaceId}) async {
    final id = spaceId ?? activeSpace?.id;
    if (id == null) return;
    await (handleFor(id).db.delete(handleFor(id).db.featureFlags)
          ..where((f) => f.key.equals(key)))
        .go();
    _featureCache[id]?.remove(key);
    notifyListeners();
  }

  SpaceMeta? get activeSpace {
    for (final s in spaces) {
      if (s.id == _activeSpaceId) return s;
    }
    return spaces.isEmpty ? null : spaces.first;
  }

  RoostView? get activeView {
    for (final v in views) {
      if (v.id == _activeViewId) return v;
    }
    return views.isEmpty ? null : views.first;
  }

  /// 当前空间（写操作默认落在这里）
  SpaceHandle get activeHandle => handleFor(activeSpace!.id);

  ThoughtsDb get activeDb => activeHandle.db;

  SpaceHandle handleFor(String id) {
    final meta = spaces.firstWhere(
      (s) => s.id == id,
      orElse: () => spaces.first,
    );
    final db = _dbs.putIfAbsent(meta.id, () => _openSpace(meta.file));
    return SpaceHandle(meta: meta, db: db);
  }

  List<SpaceHandle> handlesFor(RoostView view) {
    final selected = view.spaceIds.isEmpty
        ? spaces
        : spaces.where((s) => view.spaceIds.contains(s.id)).toList();
    return [for (final s in selected) handleFor(s.id)];
  }

  // ---------- 启动 ----------

  Future<void> init() async {
    if (ready) return;
    try {
      await metaDb.isHealthy();
      final existing = await metaDb.select(metaDb.spaceRecords).get();
      if (existing.isEmpty) {
        await _seedMeta();
      }
      await _refreshFromMeta();
      await reloadFeatures();
      await activeDb.isHealthy();
      // 日期设置属于每个库自己的日历表：以当前库为准
      await _loadWeekStartFrom(activeSpace!.id);
      ready = true;
    } catch (_) {
      ready = true;
      setCorrupted(true);
    }
    notifyListeners();
  }

  /// meta 库 + 当前子库健康检查
  Future<void> checkHealth() async {
    if (corrupted || !ready) return;
    try {
      final ok = await metaDb.isHealthy() && await activeDb.isHealthy();
      if (!ok) setCorrupted(true);
    } catch (_) {
      setCorrupted(true);
    }
  }

  void setCorrupted(bool value) {
    if (corrupted == value) return;
    corrupted = value;
    notifyListeners();
  }

  // ---------- 空间 ----------

  Future<void> setActiveSpace(String id) async {
    if (id == _activeSpaceId || !spaces.any((s) => s.id == id)) return;
    _activeSpaceId = id;
    _epoch++;
    await metaDb.setSetting(_activeSpaceSetting, id);
    await _loadWeekStartFrom(id);
    await reloadFeatures(spaceId: id);
    notifyListeners();
  }

  Future<String> createSpace({
    required String name,
    int? color,
    int? icon,
    int? createdAt,
    String? id,
  }) async {
    final spaceId = id ?? _newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    await metaDb.into(metaDb.spaceRecords).insert(
          SpaceRecordsCompanion.insert(
            id: spaceId,
            name: name.trim().isEmpty
                ? (seedUseChinese ? '新空间' : 'New space')
                : name.trim(),
            file: isTest ? 'space-$spaceId' : 'roost-space-$spaceId',
            color: Value(color),
            icon: Value(icon),
            sortOrder: Value(spaces.length),
            createdAt: Value(createdAt ?? now),
            updatedAt: Value(createdAt ?? now),
          ),
        );
    await metaDb.setSetting(_activeSpaceSetting, spaceId);
    _activeSpaceId = spaceId;
    _epoch++;
    await _refreshFromMeta();
    await handleFor(spaceId).db.isHealthy();
    await _loadWeekStartFrom(spaceId);
    await reloadFeatures(spaceId: spaceId);
    notifyListeners();
    return spaceId;
  }

  Future<void> renameSpace(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await (metaDb.update(metaDb.spaceRecords)..where((s) => s.id.equals(id)))
        .write(SpaceRecordsCompanion(name: Value(trimmed)));
    await _refreshFromMeta();
    notifyListeners();
  }

  Future<void> updateSpaceAppearance(
    String id, {
    int? color,
    int? icon,
  }) async {
    await (metaDb.update(metaDb.spaceRecords)..where((s) => s.id.equals(id)))
        .write(
      SpaceRecordsCompanion(
        color: Value(color),
        icon: Value(icon),
      ),
    );
    await _refreshFromMeta();
    notifyListeners();
  }

  /// 删除空间（至少保留一个）；库文件一并删除
  Future<void> deleteSpace(String id) async {
    if (spaces.length <= 1) return;
    final meta = spaces.firstWhere((s) => s.id == id, orElse: () => spaces.first);
    if (meta.id != id) return;
    final wasActive = _activeSpaceId == id;
    await metaDb.transaction(() async {
      // 只引用该空间的视图一并删除；多空间视图移除该关系
      final links = await (metaDb.select(metaDb.viewSpaceLinks)
            ..where((l) => l.spaceId.equals(id)))
          .get();
      for (final viewId in {for (final l in links) l.viewId}) {
        final all = await (metaDb.select(metaDb.viewSpaceLinks)
              ..where((l) => l.viewId.equals(viewId)))
            .get();
        if (all.length <= 1) {
          await (metaDb.delete(metaDb.viewRecords)
                ..where((v) => v.id.equals(viewId)))
              .go();
        } else {
          await (metaDb.delete(metaDb.viewSpaceLinks)
                ..where((l) => l.viewId.equals(viewId) & l.spaceId.equals(id)))
              .go();
        }
      }
      await (metaDb.delete(metaDb.spaceRecords)..where((s) => s.id.equals(id)))
          .go();
    });
    final db = _dbs.remove(id);
    _featureCache.remove(id);
    try {
      await db?.close();
    } catch (_) {}
    try {
      if (kIsWeb) {
        final target = _openSpace(meta.file);
        await target.resetAllData();
        await target.close();
      } else {
        await deleteDataFiles(meta.file);
        await clearAttachmentCache();
      }
    } catch (_) {}
    if (wasActive) _epoch++;
    await _refreshFromMeta();
    if (wasActive && activeSpace != null) {
      await _loadWeekStartFrom(activeSpace!.id);
    }
    await reloadFeatures();
    notifyListeners();
  }

  // ---------- 视图 ----------

  Future<void> setActiveView(String id) async {
    if (id == _activeViewId || !views.any((v) => v.id == id)) return;
    _activeViewId = id;
    await metaDb.setSetting(_activeViewSetting, id);
    notifyListeners();
  }

  Future<RoostView> createView({
    required String name,
    required List<String> spaceIds,
    ViewFilter filter = const ViewFilter(),
    int? createdAt,
    ViewSort sort = ViewSort.day,
    String? id,
  }) async {
    final valid = spaceIds.where((id) => spaces.any((s) => s.id == id)).toSet();
    final now = DateTime.now().millisecondsSinceEpoch;
    final view = RoostView(
      id: id ?? _newId(),
      name: name.trim().isEmpty
          ? (seedUseChinese ? '新视图' : 'New view')
          : name.trim(),
      spaceIds: valid.toList(),
      filter: filter,
      sortOrder: views.length,
      createdAt: createdAt ?? now,
      updatedAt: now,
      sort: sort,
    );
    await _insertView(view);
    await _refreshFromMeta();
    notifyListeners();
    return views.firstWhere((v) => v.id == view.id);
  }

  Future<void> updateView(RoostView view) async {
    await (metaDb.update(metaDb.viewRecords)..where((v) => v.id.equals(view.id)))
        .write(
      ViewRecordsCompanion(
        name: Value(view.name),
        starredOnly: Value(view.filter.starredOnly),
        keyword: Value(view.filter.keyword),
        fromDay: Value(view.filter.fromDay),
        toDay: Value(view.filter.toDay),
        weekdays: Value(_encodeWeekdays(view.filter.weekdays)),
        sortOrder: Value(view.sortOrder),
        sortMode: Value(view.sort.value),
      ),
    );
    final valid =
        view.spaceIds.where((id) => spaces.any((s) => s.id == id)).toList();
    await _replaceViewLinks(view.id, valid);
    await _refreshFromMeta();
    notifyListeners();
  }

  Future<void> deleteView(String id) async {
    final target = views.where((v) => v.id == id).firstOrNull;
    if (target == null || target.builtin) return;
    await (metaDb.delete(metaDb.viewRecords)..where((v) => v.id.equals(id)))
        .go();
    await _refreshFromMeta();
    notifyListeners();
  }

  // ---------- 跨库读取 ----------

  Stream<List<EntryRef>> watchView(RoostView view) {
    final streams = [
      for (final h in handlesFor(view)) _watchSpaceAll(h),
    ];
    return combineLists(streams).map((items) {
      final filtered = items
          .where((r) => view.filter.matches(r.entry))
          .toList()
        ..sort((a, b) => _compareEntries(view.sort, a, b));
      return filtered;
    });
  }

  /// 全部空间的活跃思绪（跨库统计用）
  Stream<List<EntryRef>> watchAllLive() => watchView(
        const RoostView(id: '__all_live__', name: '', builtin: true),
      );

  /// 当前库自己的活跃思绪（日历日面板等库内视图用）
  Stream<List<EntryRef>> watchActiveEntries() => _watchSpaceAll(activeHandle);

  Stream<List<EntryRef>> watchActiveView() {
    final view = activeView;
    if (view == null) return Stream.value(const []);
    return watchView(view);
  }

  Stream<List<EntryRef>> watchDayAll(String day) {
    final streams = [
      for (final meta in spaces)
        _watchSpace(
          handleFor(meta.id),
          (h) => combineLatest2(
            h.db.watchDay(day),
            h.db.watchAllThoughtTags(),
            (entries, tags) => [
              for (final e in entries)
                EntryRef(
                  handle: h,
                  entry: e,
                  tags: tags[e.id] ?? const [],
                ),
            ],
          ),
        ),
    ];
    return combineLists(streams).map((items) {
      final list = [...items]..sort(_byCreatedDesc);
      return list;
    });
  }

  /// 所有空间的星标思绪（仅活跃），按天/时间倒序
  Stream<List<EntryRef>> watchStarredAll() {
    final streams = [
      for (final meta in spaces)
        _watchSpace(
          handleFor(meta.id),
          (h) => combineLatest2(
            h.db.watchStarredEntries(),
            h.db.watchAllThoughtTags(),
            (entries, tags) => [
              for (final e in entries)
                EntryRef(handle: h, entry: e, tags: tags[e.id] ?? const []),
            ],
          ),
        ),
    ];
    return combineLists(streams).map((items) {
      final list = [...items]..sort(_byDayThenCreated);
      return list;
    });
  }

  Stream<List<EntryRef>> watchArchivedAll() {
    final streams = [
      for (final meta in spaces)
        _watchSpace(
          handleFor(meta.id),
          (h) => combineLatest2(
            h.db.watchArchivedEntries(),
            h.db.watchAllThoughtTags(),
            (entries, tags) => [
              for (final e in entries)
                EntryRef(handle: h, entry: e, tags: tags[e.id] ?? const []),
            ],
          ),
        ),
    ];
    return combineLists(streams).map((items) {
      final list = [...items]
        ..sort((a, b) =>
            (b.entry.archivedAt ?? 0).compareTo(a.entry.archivedAt ?? 0));
      return list;
    });
  }

  Stream<List<EntryRef>> watchTrashedAll() {
    final streams = [
      for (final meta in spaces)
        _watchSpace(
          handleFor(meta.id),
          (h) => combineLatest2(
            h.db.watchTrashedEntries(),
            h.db.watchAllThoughtTags(),
            (entries, tags) => [
              for (final e in entries)
                EntryRef(handle: h, entry: e, tags: tags[e.id] ?? const []),
            ],
          ),
        ),
    ];
    return combineLists(streams).map((items) {
      final list = [...items]
        ..sort((a, b) =>
            (b.entry.deletedAt ?? 0).compareTo(a.entry.deletedAt ?? 0));
      return list;
    });
  }

  /// 全局搜索：跨库按需并入归档/回收站，关键词在内存中过滤。
  /// 有关键词时排除私密思绪（与首页搜索一致）。
  Stream<List<EntryRef>> watchSearchAll({
    required String query,
    bool includeArchived = false,
    bool includeTrash = false,
    String? spaceId,
  }) {
    final metas = spaceId == null
        ? spaces
        : spaces.where((s) => s.id == spaceId).toList();
    final streams = [
      for (final meta in metas)
        _watchSpace(
          handleFor(meta.id),
          (h) => combineLatest2(
            h.db.watchEntriesForSearch(
              includeArchived: includeArchived,
              includeTrash: includeTrash,
            ),
            h.db.watchAllThoughtTags(),
            (entries, tags) => [
              for (final e in entries)
                EntryRef(
                  handle: h,
                  entry: e,
                  tags: tags[e.id] ?? const [],
                ),
            ],
          ),
        ),
    ];
    final kw = query.trim().toLowerCase();
    return combineLists(streams).map((items) {
      final list = items
          .where((r) {
            if (kw.isEmpty) return true;
            if (r.entry.locked) return false;
            return r.entry.content.toLowerCase().contains(kw);
          })
          .toList()
        ..sort((a, b) {
          if (includeTrash &&
              (a.entry.deletedAt != null || b.entry.deletedAt != null)) {
            return (b.entry.deletedAt ?? 0).compareTo(a.entry.deletedAt ?? 0);
          }
          return _byDayThenCreated(a, b);
        });
      return list;
    });
  }

  /// 把一条思绪完整搬到另一个库：内容/日期/标签/附件/评论/反应一并复制，
  /// 成功后删除源库中的那条。跨文件无法原子提交，失败时回滚目标侧副本。
  Future<int> moveThought(EntryRef ref, SpaceMeta target) async {
    if (target.id == ref.space.id) return ref.entry.id;
    final src = ref.db;
    final dst = handleFor(target.id).db;
    final entry = ref.entry;
    final tags = await src.tagsFor(entry.id);
    final atts = await src.watchAttachmentsFor(entry.id).first;
    final comments = await src.watchCommentsFor(entry.id).first;
    final reactions = await src.watchReactionsFor(entry.id).first;
    final blobs = <int, List<int>>{};
    for (final a in atts) {
      final data = await src.attachmentData(a.id);
      if (data != null) blobs[a.id] = data;
    }
    final dstCats = [...await dst.watchTagCategories().first];
    var newId = -1;
    try {
      newId = await dst.insertThought(
        content: entry.content,
        day: entry.day,
        createdAt: DateTime.fromMillisecondsSinceEpoch(entry.createdAt),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(entry.updatedAt),
        locked: entry.locked,
        starred: entry.starred,
        archivedAt: entry.archivedAt,
        deletedAt: entry.deletedAt,
      );
      final normalNames = [
        for (final t in tags.where((t) => t.isNormal)) t.tag.name,
      ];
      if (normalNames.isNotEmpty) {
        await dst.setThoughtNormalTags(newId, normalNames);
      }
      final groups = <TagCategory, List<String>>{};
      for (final t in tags) {
        final cat = t.category;
        if (cat == null) continue;
        groups.putIfAbsent(cat, () => []).add(t.tag.name);
      }
      for (final group in groups.entries) {
        final sc = group.key;
        TagCategory? match;
        if (sc.builtin) {
          for (final c in dstCats) {
            if (c.builtin) {
              match = c;
              break;
            }
          }
        }
        match ??= dstCats.where((c) => c.name == sc.name).firstOrNull;
        var cid = match?.id;
        if (cid == null) {
          cid = await dst.createTagCategory(
            name: sc.name,
            multi: sc.multi,
            color: sc.color,
            icon: sc.icon,
            glyph: sc.glyph,
          );
        }
        await dst.addThoughtCategory(newId, cid);
        await dst.setThoughtCategoryTags(newId, cid, group.value);
      }
      for (final a in atts) {
        final data = blobs[a.id];
        if (data == null) continue;
        await dst.insertAttachment(
          thoughtId: newId,
          kind: a.kind,
          mime: a.mime,
          bytes: data,
          durationMs: a.durationMs,
          createdAt: a.createdAt,
          name: a.name,
        );
      }
      for (final c in comments) {
        await dst.addComment(
          thoughtId: newId,
          content: c.content,
          createdAt: DateTime.fromMillisecondsSinceEpoch(c.createdAt),
        );
      }
      for (final r in reactions) {
        await dst.addReaction(
          thoughtId: newId,
          kind: r.kind,
          createdAt: DateTime.fromMillisecondsSinceEpoch(r.createdAt),
        );
      }
      await src.deleteThought(entry.id);
    } catch (_) {
      if (newId > 0) {
        try {
          await dst.deleteThought(newId);
        } catch (_) {}
      }
      rethrow;
    }
    notifyListeners();
    return newId;
  }

  /// 某空间内某标签的思绪（标签页使用）
  Stream<List<EntryRef>> watchEntriesWithTag(SpaceHandle h, int tagId) {
    return combineLatest2(
      h.db.watchEntriesWithTag(tagId),
      h.db.watchAllThoughtTags(),
      (entries, tags) => [
        for (final e in entries)
          EntryRef(handle: h, entry: e, tags: tags[e.id] ?? const []),
      ],
    );
  }

  Stream<List<EntryRef>> _watchSpaceAll(SpaceHandle h) => _watchSpace(
        h,
        (handle) => combineLatest2(
          handle.db.watchAllEntries(),
          handle.db.watchAllThoughtTags(),
          (entries, tags) => [
            for (final e in entries)
              EntryRef(
                handle: handle,
                entry: e,
                tags: tags[e.id] ?? const [],
              ),
          ],
        ),
      );

  Stream<List<EntryRef>> _watchSpace(
    SpaceHandle h,
    Stream<List<EntryRef>> Function(SpaceHandle h) build,
  ) =>
      build(h);

  static int _compareEntries(ViewSort sort, EntryRef a, EntryRef b) {
    final pinA = a.entry.pinnedAt != null ? 1 : 0;
    final pinB = b.entry.pinnedAt != null ? 1 : 0;
    if (pinA != pinB) return pinB - pinA;
    final byCreated = b.entry.createdAt.compareTo(a.entry.createdAt);
    switch (sort) {
      case ViewSort.day:
        final byDay = b.entry.day.compareTo(a.entry.day);
        return byDay != 0 ? byDay : byCreated;
      case ViewSort.created:
        return byCreated;
      case ViewSort.updated:
        final byUpdated = b.entry.updatedAt.compareTo(a.entry.updatedAt);
        return byUpdated != 0 ? byUpdated : byCreated;
      case ViewSort.length:
        final byLength =
            b.entry.content.length.compareTo(a.entry.content.length);
        return byLength != 0 ? byLength : byCreated;
    }
  }

  static int _byDayThenCreated(EntryRef a, EntryRef b) {
    final pinA = a.entry.pinnedAt != null ? 1 : 0;
    final pinB = b.entry.pinnedAt != null ? 1 : 0;
    if (pinA != pinB) return pinB - pinA;
    final byDay = b.entry.day.compareTo(a.entry.day);
    return byDay != 0 ? byDay : b.entry.createdAt.compareTo(a.entry.createdAt);
  }

  static int _byCreatedDesc(EntryRef a, EntryRef b) {
    final pinA = a.entry.pinnedAt != null ? 1 : 0;
    final pinB = b.entry.pinnedAt != null ? 1 : 0;
    if (pinA != pinB) return pinB - pinA;
    return b.entry.createdAt.compareTo(a.entry.createdAt);
  }

  // ---------- 维护 ----------

  /// 清理所有空间回收站中超期的思绪
  Future<void> purgeExpiredTrash() async {
    for (final meta in spaces) {
      try {
        await handleFor(meta.id).db.purgeExpiredTrash();
      } catch (_) {}
    }
  }

  /// 管理库损坏或丢失时：扫描本机子库文件并重建注册表。
  /// 只重写 roost-meta，不删除任何子库文件。
  Future<void> recoverFromFiles() async {
    try {
      await closeAll();
    } catch (_) {}
    corrupted = false;
    ready = false;
    _meta = null;
    try {
      if (!kIsWeb) await deleteDataFiles('roost-meta');
    } catch (_) {}
    try {
      await metaDb.isHealthy();
      final existing = await metaDb.select(metaDb.spaceRecords).get();
      if (existing.isEmpty) {
        final files = await listDataFiles();
        if (files.isEmpty) {
          await _seedMeta();
        } else {
          String? firstId;
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          for (var i = 0; i < files.length; i++) {
            final file = files[i];
            final id = _newId();
            firstId ??= id;
            final suffix = file.replaceFirst('roost-space-', '');
            final name = file == 'roost-space-default'
                ? (seedUseChinese ? '默认' : 'Default')
                : (seedUseChinese ? '恢复的库 $suffix' : 'Recovered $suffix');
            await metaDb.into(metaDb.spaceRecords).insert(
                  SpaceRecordsCompanion.insert(
                    id: id,
                    name: name,
                    file: file,
                    sortOrder: Value(i),
                    createdAt: Value(nowMs),
                    updatedAt: Value(nowMs),
                  ),
                );
          }
          await _insertView(RoostView(
            id: 'all',
            name: seedUseChinese ? '全部' : 'All',
            builtin: true,
          ));
          await metaDb.setSetting(_activeSpaceSetting, firstId!);
          await metaDb.setSetting(_activeViewSetting, 'all');
        }
      }
      await _refreshFromMeta();
      await activeDb.isHealthy();
      ready = true;
    } catch (_) {
      ready = true;
      corrupted = true;
    }
    notifyListeners();
  }

  /// 从备份 JSON 恢复：先重建管理库，再合并导入
  Future<int> restoreFromBackupData(Map<String, dynamic> data) async {
    await recoverFromFiles();
    return importAll(data);
  }

  /// 跨库清理孤立附件，返回清理数量
  Future<int> cleanupOrphanAttachments() async {
    var total = 0;
    for (final meta in spaces) {
      try {
        total += await handleFor(meta.id).db.cleanupOrphanAttachments();
      } catch (_) {}
    }
    return total;
  }

  /// 清空全部空间与日历（保留空间/视图结构），恢复预设心情
  Future<void> resetAllData() async {
    for (final meta in spaces) {
      await handleFor(meta.id).db.resetAllData();
    }
    _epoch++;
    notifyListeners();
  }

  /// 导出全部：空间元信息 + 各库数据 + 日历 + 视图
  Future<Map<String, dynamic>> exportAll() async {
    return {
      'app': 'roost',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'spaces': [
        for (final meta in spaces)
          {
            'meta': meta.toJson(),
            'data': await handleFor(meta.id).db.exportData(),
          },
      ],
      'views': [for (final v in views) v.toJson()],
      'metaTombstones': [
        for (final t in await metaDb.select(metaDb.metaTombstones).get())
          {'kind': t.kind, 'id': t.id, 'deletedAt': t.deletedAt},
      ],
    };
  }

  /// 导入全部：空间按名称合并（不存在则新建），日历与视图合并
  Future<int> importAll(Map<String, dynamic> data) async {
    var imported = 0;
    final previousActive = _activeSpaceId;
    final spacesIn = (data['spaces'] as List?) ?? const [];
    // 旧格式（单库导出）：直接并入当前空间（含该库自己的日历）
    if (spacesIn.isEmpty && data['thoughts'] is List) {
      imported += await activeDb.importData(data);
    }
    // 导出里的旧空间 id → 导入后新 id（视图聚合需要重新映射）
    final idMap = <String, String>{};
    for (final raw in spacesIn) {
      final m = raw as Map;
      final metaJson = (m['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
      final name = ((metaJson['name'] ?? '') as String).trim();
      if (name.isEmpty) continue;
      final oldId = (metaJson['id'] ?? '') as String;
      SpaceMeta? meta = oldId.isEmpty
          ? null
          : spaces.where((s) => s.id == oldId).firstOrNull;
      meta ??= spaces.where((s) => s.name == name).firstOrNull;
      if (meta == null) {
        final id = await createSpace(
          name: name,
          createdAt: (metaJson['createdAt'] as num?)?.toInt(),
          id: oldId.isEmpty ? null : oldId,
        );
        meta = spaces.firstWhere((s) => s.id == id);
      }
      if (oldId.isNotEmpty) idMap[oldId] = meta.id;
      final payload = (m['data'] as Map?)?.cast<String, dynamic>();
      if (payload != null) {
        imported += await handleFor(meta.id).db.importData(payload);
      }
    }
    final viewsIn = (data['views'] as List?) ?? const [];
    for (final raw in viewsIn) {
      final v = RoostView.fromJson(
          (raw as Map).cast<String, dynamic>());
      if (v.id.isEmpty || views.any((x) => x.name == v.name)) continue;
      final mapped = [
        for (final id in v.spaceIds)
          if (idMap[id] != null) idMap[id]!,
      ];
      await createView(
        name: v.name,
        spaceIds: mapped,
        filter: v.filter,
        createdAt: v.createdAt == 0 ? null : v.createdAt,
        sort: v.sort,
        id: views.any((x) => x.id == v.id) ? null : v.id,
      );
    }
    for (final raw in (data['metaTombstones'] as List?) ?? const []) {
      final m = raw as Map;
      final kind = m['kind'] as String?;
      final id = m['id'] as String?;
      final deletedAt = (m['deletedAt'] as num?)?.toInt() ?? 0;
      if (kind == null || id == null) continue;
      await metaDb.into(metaDb.metaTombstones).insertOnConflictUpdate(
            MetaTombstonesCompanion.insert(
              kind: kind,
              id: id,
              deletedAt: deletedAt,
            ),
          );
    }
    if (previousActive != null &&
        spaces.any((s) => s.id == previousActive)) {
      await setActiveSpace(previousActive);
    }
    await reloadFeatures();
    notifyListeners();
    return imported;
  }

  Future<void> closeAll() async {
    for (final db in _dbs.values) {
      try {
        await db.close();
      } catch (_) {}
    }
    _dbs.clear();
    try {
      await _meta?.close();
    } catch (_) {}
    _meta = null;
  }

  // ---------- 内部 ----------

  Future<void> _seedMeta() async {
    final prefs = isTest ? null : await SharedPreferences.getInstance();
    final legacySpaces = prefs == null
        ? const <SpaceMeta>[]
        : _decodeSpaces(prefs.getString(_legacySpacesKey));
    final legacyViews = prefs == null
        ? const <RoostView>[]
        : _decodeViews(prefs.getString(_legacyViewsKey));

    if (legacySpaces.isEmpty) {
      final id = _newId();
      await metaDb.into(metaDb.spaceRecords).insert(
            SpaceRecordsCompanion.insert(
              id: id,
              name: seedUseChinese ? '默认' : 'Default',
              file: isTest ? 'space-default' : 'roost-space-default',
              sortOrder: const Value(0),
              updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );
      await _insertView(RoostView(
        id: 'all',
        name: seedUseChinese ? '全部' : 'All',
        builtin: true,
      ));
      await metaDb.setSetting(_activeSpaceSetting, id);
      await metaDb.setSetting(_activeViewSetting, 'all');
      await _clearLegacyRegistry(prefs);
      return;
    }

    for (var i = 0; i < legacySpaces.length; i++) {
      final sp = legacySpaces[i];
      await metaDb.into(metaDb.spaceRecords).insert(
            SpaceRecordsCompanion.insert(
              id: sp.id,
              name: sp.name,
              file: sp.file,
              color: Value(sp.color),
              icon: Value(sp.icon),
              sortOrder: Value(sp.sortOrder),
              createdAt: sp.createdAt == 0
                  ? const Value.absent()
                  : Value(sp.createdAt),
              updatedAt: Value(sp.createdAt == 0
                  ? DateTime.now().millisecondsSinceEpoch
                  : sp.createdAt),
            ),
          );
    }
    for (final v in legacyViews) {
      await _insertView(v);
    }
    final hasAll = await (metaDb.select(metaDb.viewRecords)
          ..where((v) => v.id.equals('all')))
        .getSingleOrNull();
    if (hasAll == null) {
      await _insertView(RoostView(
        id: 'all',
        name: seedUseChinese ? '全部' : 'All',
        builtin: true,
        sortOrder: legacyViews.length,
      ));
    }
    final legacyActiveSpace = prefs?.getString(_legacyActiveSpaceKey);
    final activeSpaceId = legacySpaces.any((s) => s.id == legacyActiveSpace)
        ? legacyActiveSpace!
        : legacySpaces.first.id;
    await metaDb.setSetting(_activeSpaceSetting, activeSpaceId);
    final legacyActiveView = prefs?.getString(_legacyActiveViewKey);
    await metaDb.setSetting(
      _activeViewSetting,
      legacyViews.any((v) => v.id == legacyActiveView)
          ? legacyActiveView!
          : 'all',
    );
    await _clearLegacyRegistry(prefs);
  }

  /// 迁移完成后删除旧 SharedPreferences 注册表，避免出现第二份真相
  Future<void> _clearLegacyRegistry(SharedPreferences? prefs) async {
    if (prefs == null) return;
    await prefs.remove(_legacySpacesKey);
    await prefs.remove(_legacyViewsKey);
    await prefs.remove(_legacyActiveSpaceKey);
    await prefs.remove(_legacyActiveViewKey);
  }

  Future<void> _insertView(RoostView view) async {
    await metaDb.into(metaDb.viewRecords).insert(
          ViewRecordsCompanion.insert(
            id: view.id,
            name: view.name,
            builtin: Value(view.builtin),
            starredOnly: Value(view.filter.starredOnly),
            keyword: Value(view.filter.keyword),
            fromDay: Value(view.filter.fromDay),
            toDay: Value(view.filter.toDay),
            weekdays: Value(_encodeWeekdays(view.filter.weekdays)),
            sortOrder: Value(view.sortOrder),
            sortMode: Value(view.sort.value),
            createdAt: view.createdAt == 0
                ? const Value.absent()
                : Value(view.createdAt),
            updatedAt: Value(view.updatedAt == 0
                ? (view.createdAt == 0
                    ? DateTime.now().millisecondsSinceEpoch
                    : view.createdAt)
                : view.updatedAt),
          ),
        );
    await _replaceViewLinks(view.id, view.spaceIds);
  }

  Future<void> _replaceViewLinks(String viewId, List<String> spaceIds) async {
    await (metaDb.delete(metaDb.viewSpaceLinks)
          ..where((l) => l.viewId.equals(viewId)))
        .go();
    for (final spaceId in spaceIds) {
      await metaDb.into(metaDb.viewSpaceLinks).insert(
            ViewSpaceLinksCompanion.insert(
              viewId: viewId,
              spaceId: spaceId,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }

  Future<void> _refreshFromMeta() async {
    final spaceRows = await (metaDb.select(metaDb.spaceRecords)..orderBy([
          (s) => OrderingTerm.asc(s.sortOrder),
          (s) => OrderingTerm.asc(s.createdAt),
        ]))
        .get();
    spaces = [
      for (final s in spaceRows)
        SpaceMeta(
          id: s.id,
          name: s.name,
          file: s.file,
          color: s.color,
          icon: s.icon,
          sortOrder: s.sortOrder,
          createdAt: s.createdAt,
          updatedAt: s.updatedAt,
        ),
    ];
    final viewRows = await (metaDb.select(metaDb.viewRecords)..orderBy([
          (v) => OrderingTerm.asc(v.sortOrder),
          (v) => OrderingTerm.asc(v.createdAt),
        ]))
        .get();
    final links = await metaDb.select(metaDb.viewSpaceLinks).get();
    final byView = <String, List<String>>{};
    for (final l in links) {
      byView.putIfAbsent(l.viewId, () => []).add(l.spaceId);
    }
    views = [
      for (final v in viewRows)
        RoostView(
          id: v.id,
          name: v.name,
          spaceIds: byView[v.id] ?? const [],
          filter: ViewFilter(
            weekdays: _parseWeekdays(v.weekdays),
            starredOnly: v.starredOnly,
            keyword: v.keyword,
            fromDay: v.fromDay,
            toDay: v.toDay,
          ),
          sortOrder: v.sortOrder,
          builtin: v.builtin,
          createdAt: v.createdAt,
          updatedAt: v.updatedAt,
          sort: ViewSort.fromValue(v.sortMode),
        ),
    ];
    if (spaces.isEmpty) return;
    if (views.isEmpty) {
      await _insertView(RoostView(
        id: 'all',
        name: seedUseChinese ? '全部' : 'All',
        builtin: true,
      ));
      await _refreshFromMeta();
      return;
    }

    final settingSpace = await metaDb.getSetting(_activeSpaceSetting);
    _activeSpaceId = spaces.any((s) => s.id == settingSpace)
        ? settingSpace
        : spaces.first.id;
    if (settingSpace != _activeSpaceId) {
      await metaDb.setSetting(_activeSpaceSetting, _activeSpaceId!);
    }
    final settingView = await metaDb.getSetting(_activeViewSetting);
    _activeViewId = views.any((v) => v.id == settingView)
        ? settingView
        : views.first.id;
    if (settingView != _activeViewId) {
      await metaDb.setSetting(_activeViewSetting, _activeViewId!);
    }
  }

  String _encodeWeekdays(Set<int> days) {
    final sorted = days.where((d) => d >= 1 && d <= 7).toList()..sort();
    return sorted.join(',');
  }

  Set<int> _parseWeekdays(String raw) {
    final days = <int>{};
    for (final part in raw.split(',')) {
      final day = int.tryParse(part.trim());
      if (day != null && day >= 1 && day <= 7) days.add(day);
    }
    return days;
  }

  /// 读取指定库的周起始日到内存设置
  Future<void> _loadWeekStartFrom(String spaceId) async {
    try {
      final ws = await handleFor(spaceId).db.weekStartIndex;
      if (ws != null && ws >= 0 && ws < WeekStart.values.length) {
        AppSettings.instance.weekStart = WeekStart.values[ws];
      } else {
        await handleFor(spaceId)
            .db
            .setWeekStartIndex(AppSettings.instance.weekStart.index);
      }
    } catch (_) {}
  }

  static List<SpaceMeta> _decodeSpaces(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          SpaceMeta.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    } catch (_) {
      return const [];
    }
  }

  static List<RoostView> _decodeViews(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          RoostView.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// 至少保留一个空间（同步删除最后一库后的兜底）
  Future<void> ensureSpaceExists() async {
    if (spaces.isNotEmpty) return;
    await createSpace(name: seedUseChinese ? '默认' : 'Default');
  }

  /// 同步：重新读取 meta 注册表
  Future<void> reloadFromMeta() async {
    await _refreshFromMeta();
    await reloadFeatures();
    notifyListeners();
  }

  Future<void> setSyncApplying(bool value) => metaDb.setSyncApplying(value);

  /// 同步：确保远端空间的本地注册与数据库句柄存在
  Future<SpaceHandle> ensureSpaceFromSync({
    required String id,
    required String name,
    required String file,
    int? color,
    int? icon,
    int sortOrder = 0,
    int createdAt = 0,
    int updatedAt = 0,
  }) async {
    await metaDb.into(metaDb.spaceRecords).insertOnConflictUpdate(
          SpaceRecordsCompanion.insert(
            id: id,
            name: name,
            file: file,
            color: Value(color),
            icon: Value(icon),
            sortOrder: Value(sortOrder),
            createdAt: createdAt == 0
                ? const Value.absent()
                : Value(createdAt),
            updatedAt: Value(updatedAt == 0
                ? DateTime.now().millisecondsSinceEpoch
                : updatedAt),
          ),
        );
    await _refreshFromMeta();
    final handle = handleFor(id);
    await handle.db.isHealthy();
    await reloadFeatures(spaceId: id);
    notifyListeners();
    return handle;
  }

  /// 同步：应用远端空间删除（不限制必须保留一个，由同步流程兜底）
  Future<void> removeSpaceForSync(String id) async {
    final meta = spaces.where((s) => s.id == id).firstOrNull;
    await (metaDb.delete(metaDb.spaceRecords)..where((s) => s.id.equals(id)))
        .go();
    final db = _dbs.remove(id);
    _featureCache.remove(id);
    try {
      await db?.close();
    } catch (_) {}
    if (meta != null) {
      try {
        if (!kIsWeb) await deleteDataFiles(meta.file);
      } catch (_) {}
    }
    if (_activeSpaceId == id) _epoch++;
    await _refreshFromMeta();
    if (spaces.isEmpty) {
      // 同步删除最后一库时兜底，避免界面处于“没有库”的非法状态
      await createSpace(name: seedUseChinese ? '默认' : 'Default');
    } else {
      await reloadFeatures();
      notifyListeners();
    }
  }

  static String _newId() {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '$time-${_random.nextInt(0x7fffffff).toRadixString(36)}';
  }
}

/// 当前空间的思绪库（写操作默认目标）
ThoughtsDb get appDb => DataStore.instance.activeDb;
