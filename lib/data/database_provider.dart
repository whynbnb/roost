import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'attachment_io.dart';
import 'data_io.dart';
import '../settings/app_settings.dart';
import 'spaces.dart';
import 'tag_presets.dart';
import 'thoughts_db.dart';
import 'views.dart';

/// 全局数据编排：
/// - 每个库（空间）是一个完整、对等的 SQLite 文件：
///   思绪 + 标签 + 模板 + 附件 + 评论 + 反应 + 日历；
/// - 库与库之间硬隔离，没有任何跨库外键；
/// - 视图只在读取层跨库聚合，不复制数据。
class DataStore extends ChangeNotifier {
  DataStore._() : _openSpaceFn = null;

  static final DataStore instance = DataStore._();

  @visibleForTesting
  DataStore.forTest({
    required ThoughtsDb Function(String name) openSpace,
  }) : _openSpaceFn = openSpace;

  final ThoughtsDb Function(String name)? _openSpaceFn;

  ThoughtsDb Function(String name) get _openSpace =>
      _openSpaceFn ?? ((name) => ThoughtsDb(name: name));

  bool get isTest => _openSpaceFn != null;

  static const _spacesKey = 'spaces';
  static const _activeSpaceKey = 'activeSpace';
  static const _viewsKey = 'views';
  static const _activeViewKey = 'activeView';

  static final _random = Random();

  final Map<String, ThoughtsDb> _dbs = {};

  List<SpaceMeta> spaces = const [];
  List<RoostView> views = const [];
  String? _activeSpaceId;
  String? _activeViewId;

  int _epoch = 0;
  bool corrupted = false;
  bool ready = false;

  /// 数据库代数：切换空间/重建实例时自增，UI 以此整体重建
  int get epoch => _epoch;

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
      final prefs = await SharedPreferences.getInstance();
      spaces = _decodeSpaces(prefs.getString(_spacesKey));
      if (spaces.isEmpty) {
        spaces = _defaultSpaces();
        await _persistSpaces();
      }
      views = _decodeViews(prefs.getString(_viewsKey));
      _ensureDefaultViews();
      _activeSpaceId = prefs.getString(_activeSpaceKey);
      if (activeSpace == null) _activeSpaceId = spaces.first.id;
      _activeViewId = prefs.getString(_activeViewKey);
      if (activeView == null) _activeViewId = views.first.id;
      // 预打开当前空间，尽早暴露损坏问题
      await activeDb.isHealthy();
      // 日期设置属于每个库自己的日历表：以当前库为准
      await _loadWeekStartFrom(activeSpace!.id);
      await _persistMeta();
      ready = true;
    } catch (_) {
      ready = true;
      setCorrupted(true);
    }
    notifyListeners();
  }

  /// 当前空间 + 日历健康检查
  Future<void> checkHealth() async {
    if (corrupted || !ready) return;
    try {
      final ok = await activeDb.isHealthy();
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
    await _loadWeekStartFrom(id);
    await _persistMeta();
    notifyListeners();
  }

  Future<String> createSpace({
    required String name,
    int? color,
    int? icon,
  }) async {
    final id = _newId();
    final meta = SpaceMeta(
      id: id,
      name: name.trim().isEmpty ? (seedUseChinese ? '新空间' : 'New space') : name.trim(),
      file: isTest ? 'space-$id' : 'roost-space-$id',
      color: color,
      icon: icon,
      sortOrder: spaces.length,
    );
    spaces = [...spaces, meta];
    _activeSpaceId = id;
    _epoch++;
    await handleFor(id).db.isHealthy();
    await _loadWeekStartFrom(id);
    await _persistMeta();
    notifyListeners();
    return id;
  }

  Future<void> renameSpace(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    spaces = [
      for (final s in spaces) s.id == id ? s.copyWith(name: trimmed) : s,
    ];
    await _persistMeta();
    notifyListeners();
  }

  Future<void> updateSpaceAppearance(
    String id, {
    int? color,
    int? icon,
  }) async {
    spaces = [
      for (final s in spaces)
        s.id == id ? s.copyWith(color: color, icon: icon) : s,
    ];
    await _persistMeta();
    notifyListeners();
  }

  /// 删除空间（至少保留一个）；库文件一并删除
  Future<void> deleteSpace(String id) async {
    if (spaces.length <= 1) return;
    final meta = spaces.firstWhere((s) => s.id == id, orElse: () => spaces.first);
    if (meta.id != id) return;
    spaces = spaces.where((s) => s.id != id).toList();
    // 视图只引用被删空间时一并删除；多空间视图移除该 id
    views = [
      for (final v in views)
        if (!v.spaceIds.contains(id))
          v
        else if (v.spaceIds.length > 1)
          v.copyWith(spaceIds: v.spaceIds.where((x) => x != id).toList()),
    ];
    if (!views.any((v) => v.id == _activeViewId)) {
      _activeViewId = views.first.id;
    }
    if (_activeSpaceId == id) {
      _activeSpaceId = spaces.first.id;
      _epoch++;
      await _loadWeekStartFrom(_activeSpaceId!);
    }
    final db = _dbs.remove(id);
    try {
      await db?.close();
    } catch (_) {}
    try {
      if (kIsWeb) {
        // Web 无文件系统：清空该库业务表
        final target = _openSpace(meta.file);
        await target.resetAllData();
        await target.close();
      } else {
        await deleteDataFiles(meta.file);
        await clearAttachmentCache();
      }
    } catch (_) {}
    await _persistMeta();
    notifyListeners();
  }

  // ---------- 视图 ----------

  Future<void> setActiveView(String id) async {
    if (id == _activeViewId || !views.any((v) => v.id == id)) return;
    _activeViewId = id;
    await _persistMeta();
    notifyListeners();
  }

  Future<RoostView> createView({
    required String name,
    required List<String> spaceIds,
    ViewFilter filter = const ViewFilter(),
  }) async {
    final view = RoostView(
      id: _newId(),
      name: name.trim().isEmpty ? (seedUseChinese ? '新视图' : 'New view') : name.trim(),
      spaceIds: spaceIds,
      filter: filter,
      sortOrder: views.length,
    );
    views = [...views, view];
    await _persistMeta();
    notifyListeners();
    return view;
  }

  Future<void> updateView(RoostView view) async {
    views = [for (final v in views) v.id == view.id ? view : v];
    await _persistMeta();
    notifyListeners();
  }

  Future<void> deleteView(String id) async {
    final target = views.where((v) => v.id == id).firstOrNull;
    if (target == null || target.builtin) return;
    views = views.where((v) => v.id != id).toList();
    if (_activeViewId == id) {
      _activeViewId = views.first.id;
    }
    await _persistMeta();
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
        ..sort(_byDayThenCreated);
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

  static int _byDayThenCreated(EntryRef a, EntryRef b) {
    final byDay = b.entry.day.compareTo(a.entry.day);
    return byDay != 0 ? byDay : b.entry.createdAt.compareTo(a.entry.createdAt);
  }

  static int _byCreatedDesc(EntryRef a, EntryRef b) =>
      b.entry.createdAt.compareTo(a.entry.createdAt);

  // ---------- 维护 ----------

  /// 清理所有空间回收站中超期的思绪
  Future<void> purgeExpiredTrash() async {
    for (final meta in spaces) {
      try {
        await handleFor(meta.id).db.purgeExpiredTrash();
      } catch (_) {}
    }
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
      var meta = spaces.where((s) => s.name == name).firstOrNull;
      if (meta == null) {
        final id = await createSpace(name: name);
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
      views = [
        ...views,
        RoostView(
          id: _newId(),
          name: v.name,
          spaceIds: mapped,
          filter: v.filter,
          sortOrder: views.length,
        ),
      ];
    }
    if (previousActive != null &&
        spaces.any((s) => s.id == previousActive)) {
      _activeSpaceId = previousActive;
    }
    await _persistMeta();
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
  }

  // ---------- 内部 ----------

  List<SpaceMeta> _defaultSpaces() {
    return [
      SpaceMeta(
        id: _newId(),
        name: seedUseChinese ? '默认' : 'Default',
        file: isTest ? 'space-default' : 'roost-space-default',
        sortOrder: 0,
      ),
    ];
  }

  void _ensureDefaultViews() {
    if (views.any((v) => v.id == 'all')) {
      views = [...views]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return;
    }
    views = [
      RoostView(
        id: 'all',
        name: seedUseChinese ? '全部' : 'All',
        builtin: true,
        sortOrder: 0,
      ),
      ...views,
    ];
    views = [...views]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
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

  Future<void> _persistSpaces() async {
    if (isTest) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _spacesKey, jsonEncode([for (final s in spaces) s.toJson()]));
  }

  Future<void> _persistMeta() async {
    if (isTest) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _spacesKey, jsonEncode([for (final s in spaces) s.toJson()]));
    await prefs.setString(
        _viewsKey, jsonEncode([for (final v in views) v.toJson()]));
    await prefs.setString(_activeSpaceKey, activeSpace?.id ?? '');
    await prefs.setString(_activeViewKey, activeView?.id ?? '');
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

  static String _newId() {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '$time-${_random.nextInt(0x7fffffff).toRadixString(36)}';
  }
}

/// 当前空间的思绪库（写操作默认目标）
ThoughtsDb get appDb => DataStore.instance.activeDb;
