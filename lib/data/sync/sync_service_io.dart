import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../database_provider.dart';
import '../meta_db.dart';
import '../spaces.dart';
import 'space_sync.dart';
import 'sync_report.dart';

/// 基于共享目录的多设备同步：
/// - 每个设备把自己的完整快照写到 `meta/<device>/` 与 `spaces/<space>/<device>/`
/// - 附件二进制按 sha256 写入 `blobs/`
/// - 读取其他设备尚未应用的快照，按 uid + updatedAt 做 LWW 合并
/// - 删除由 sync_tombstones / meta_tombstones 传播
class SyncService {
  SyncService({
    required this.store,
    required this.deviceId,
    required this.rootPath,
    this.onProgress,
  });

  final DataStore store;
  final String deviceId;
  final String rootPath;
  final void Function(String message)? onProgress;

  static const int _keepSnapshots = 12;
  static const int _maxApplied = 5000;
  static bool _running = false;

  /// 远端空间 id → 本地空间 id（内置默认库跨设备合并为同一个逻辑库）
  final Map<String, String> _spaceAliases = {};

  final Random _rnd = Random();

  Future<SyncReport> syncNow() async {
    final report = SyncReport();
    if (_running) {
      report.errors.add('busy');
      return report;
    }
    _running = true;
    try {
      _spaceAliases.clear();
      final root = Directory(rootPath);
      await root.create(recursive: true);
      final applied = await _loadApplied(root);

      // 1. 先吸收其他设备的快照
      await _importMeta(root, applied, report);
      await _importSpaces(root, applied, report);

      await store.ensureSpaceExists();
      await store.reloadFeatures();

      // 2. 再把合并后的本地状态写成新快照（这样中转设备也能传播别人的修改）
      await _exportMeta(root, report);
      for (final space in store.spaces) {
        await _exportSpace(root, space, report);
      }

      await _saveApplied(root, applied);
    } finally {
      _running = false;
    }
    return report;
  }

  // ---------- 导出 ----------

  Future<void> _exportMeta(Directory root, SyncReport report) async {
    final meta = store.metaDb;
    final spaces = await meta.select(meta.spaceRecords).get();
    final views = await meta.select(meta.viewRecords).get();
    final links = await meta.select(meta.viewSpaceLinks).get();
    final tombstones = await meta.select(meta.metaTombstones).get();
    final snapshot = {
      'kind': 'roost-meta-snapshot',
      'version': 1,
      'deviceId': deviceId,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'spaces': [
        for (final s in spaces)
          {
            'id': s.id,
            'name': s.name,
            'file': s.file,
            'color': s.color,
            'icon': s.icon,
            'sortOrder': s.sortOrder,
            'createdAt': s.createdAt,
            'updatedAt': s.updatedAt,
          },
      ],
      'views': [
        for (final v in views)
          {
            'id': v.id,
            'name': v.name,
            'builtin': v.builtin,
            'starredOnly': v.starredOnly,
            'keyword': v.keyword,
            'fromDay': v.fromDay,
            'toDay': v.toDay,
            'weekdays': v.weekdays.isEmpty
                ? const <int>[]
                : [
                    for (final d in v.weekdays.split(','))
                      if (int.tryParse(d) != null) int.parse(d),
                  ],
            'sortOrder': v.sortOrder,
            'sortMode': v.sortMode,
            'createdAt': v.createdAt,
            'updatedAt': v.updatedAt,
          },
      ],
      'links': [
        for (final l in links)
          {'viewId': l.viewId, 'spaceId': l.spaceId},
      ],
      'tombstones': [
        for (final t in tombstones)
          {'kind': t.kind, 'id': t.id, 'deletedAt': t.deletedAt},
      ],
    };
    final dir = Directory(p.join(root.path, 'meta', deviceId));
    final file = await _writeSnapshot(dir, snapshot);
    report.filesWritten++;
    await _prune(dir);
    onProgress?.call('meta -> ${p.basename(file.path)}');
  }

  Future<void> _exportSpace(
    Directory root,
    SpaceMeta space,
    SyncReport report,
  ) async {
    try {
      final db = store.handleFor(space.id).db;
      final snapshot = await SpaceSync.export(
        db,
        deviceId: deviceId,
        ensureBlob: (sha, bytes) => _ensureBlob(root, sha, bytes),
      );
      snapshot['spaceId'] = space.id;
      snapshot['spaceName'] = space.name;
      final dir = Directory(p.join(root.path, 'spaces', space.id, deviceId));
      final file = await _writeSnapshot(dir, snapshot);
      report.filesWritten++;
      report.blobs += (snapshot['blobShas'] as List).length;
      await _prune(dir);
      onProgress?.call('space ${space.name} -> ${p.basename(file.path)}');
    } catch (e) {
      report.errors.add('export ${space.name}: $e');
    }
  }

  Future<File> _writeSnapshot(
    Directory dir,
    Map<String, dynamic> snapshot,
  ) async {
    await dir.create(recursive: true);
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp = '${now.year}${two(now.month)}${two(now.day)}'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}'
        '${now.millisecond.toString().padLeft(3, '0')}';
    final rand = _rnd.nextInt(0x10000).toRadixString(16).padLeft(4, '0');
    final file = File(p.join(dir.path, '$stamp-$rand.json'));
    await _atomicWrite(file, const JsonEncoder.withIndent(' ').convert(snapshot));
    return file;
  }

  Future<void> _atomicWrite(File file, String content) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    await tmp.rename(file.path);
  }

  Future<void> _ensureBlob(
    Directory root,
    String sha,
    List<int> bytes,
  ) async {
    final dir = Directory(p.join(root.path, 'blobs'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, sha));
    if (await file.exists()) return;
    final tmp = File('${file.path}.tmp-${_rnd.nextInt(999999)}');
    await tmp.writeAsBytes(bytes, flush: true);
    try {
      await tmp.rename(file.path);
    } catch (_) {
      if (await tmp.exists()) await tmp.delete();
    }
  }

  Future<List<int>?> _readBlob(Directory root, String sha) async {
    try {
      final file = File(p.join(root.path, 'blobs', sha));
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _prune(Directory dir) async {
    try {
      final files = <File>[];
      await for (final e in dir.list()) {
        if (e is File && e.path.endsWith('.json')) files.add(e);
      }
      if (files.length <= _keepSnapshots) return;
      files.sort((a, b) => a.path.compareTo(b.path));
      for (var i = 0; i < files.length - _keepSnapshots; i++) {
        await files[i].delete();
      }
    } catch (_) {}
  }

  // ---------- 导入 ----------

  Future<void> _importMeta(
    Directory root,
    Set<String> applied,
    SyncReport report,
  ) async {
    final dir = Directory(p.join(root.path, 'meta'));
    if (!await dir.exists()) return;
    final files = <File>[];
    await for (final deviceDir in dir.list()) {
      if (deviceDir is! Directory) continue;
      if (p.basename(deviceDir.path) == deviceId) continue;
      await for (final e in deviceDir.list()) {
        if (e is File && e.path.endsWith('.json')) files.add(e);
      }
    }
    files.sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final rel = p.relative(file.path, from: root.path);
      if (applied.contains(rel)) continue;
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map && decoded['kind'] == 'roost-meta-snapshot') {
          await _applyMeta(decoded.cast<String, dynamic>());
          applied.add(rel);
          report.filesApplied++;
        }
      } catch (e) {
        report.errors.add('meta ${p.basename(file.path)}: $e');
        applied.add(rel);
      }
    }
  }

  Future<void> _applyMeta(Map<String, dynamic> data) async {
    final meta = store.metaDb;
    await meta.setSyncApplying(true);
    try {
      final localSpaces = {
        for (final s in await meta.select(meta.spaceRecords).get()) s.id: s,
      };
      final usedFiles = {
        for (final s in localSpaces.values) s.file,
      };
      for (final raw in (data['spaces'] as List?) ?? const []) {
        final m = (raw as Map).cast<String, dynamic>();
        final id = m['id'] as String?;
        if (id == null || id.isEmpty) continue;
        final local = localSpaces[id];
        final updated = (m['updatedAt'] as num?)?.toInt() ?? 0;
        if (local == null) {
          final remoteFile = m['file'] as String? ?? 'roost-space-$id';
          // 内置默认库：各设备首次启动各有一份，按文件身份合并
          if (remoteFile == 'roost-space-default' ||
              remoteFile == 'space-default') {
            SpaceRecord? localDefault;
            for (final s in localSpaces.values) {
              if (s.file == 'roost-space-default' ||
                  s.file == 'space-default') {
                localDefault = s;
                break;
              }
            }
            if (localDefault != null) {
              _spaceAliases[id] = localDefault.id;
              continue;
            }
          }
          var file = remoteFile;
          if (usedFiles.contains(file)) {
            file = store.isTest ? 'space-$id' : 'roost-space-$id';
          }
          await meta.into(meta.spaceRecords).insert(
                SpaceRecordsCompanion.insert(
                  id: id,
                  name: m['name'] as String? ?? id,
                  file: file,
                  color: Value((m['color'] as num?)?.toInt()),
                  icon: Value((m['icon'] as num?)?.toInt()),
                  sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                  createdAt: Value((m['createdAt'] as num?)?.toInt() ?? 0),
                  updatedAt: Value(updated),
                ),
              );
          usedFiles.add(file);
        } else if (_wins(
          local.updatedAt,
          updated,
          _spaceJson(local),
          m,
        )) {
          await (meta.update(meta.spaceRecords)
                ..where((s) => s.id.equals(id)))
              .write(
            SpaceRecordsCompanion(
              name: Value(m['name'] as String? ?? local.name),
              color: Value((m['color'] as num?)?.toInt()),
              icon: Value((m['icon'] as num?)?.toInt()),
              sortOrder:
                  Value((m['sortOrder'] as num?)?.toInt() ?? local.sortOrder),
              updatedAt: Value(updated),
            ),
          );
        }
      }

      // 视图 + 关系
      final localViews = {
        for (final v in await meta.select(meta.viewRecords).get()) v.id: v,
      };
      for (final raw in (data['views'] as List?) ?? const []) {
        final m = (raw as Map).cast<String, dynamic>();
        final id = m['id'] as String?;
        if (id == null || id.isEmpty) continue;
        final local = localViews[id];
        final updated = (m['updatedAt'] as num?)?.toInt() ?? 0;
        var takeLinks = false;
        if (local == null) {
          await meta.into(meta.viewRecords).insert(
                ViewRecordsCompanion.insert(
                  id: id,
                  name: m['name'] as String? ?? id,
                  builtin: Value((m['builtin'] as bool?) ?? false),
                  starredOnly: Value((m['starredOnly'] as bool?) ?? false),
                  keyword: Value(m['keyword'] as String? ?? ''),
                  fromDay: Value(m['fromDay'] as String?),
                  toDay: Value(m['toDay'] as String?),
                  weekdays: Value(_weekdays(m['weekdays'])),
                  sortOrder: Value((m['sortOrder'] as num?)?.toInt() ?? 0),
                  sortMode: Value((m['sortMode'] as num?)?.toInt() ?? 0),
                  createdAt: Value((m['createdAt'] as num?)?.toInt() ?? 0),
                  updatedAt: Value(updated),
                ),
              );
          takeLinks = true;
        } else if (_wins(local.updatedAt, updated, _viewJson(local), m)) {
          await (meta.update(meta.viewRecords)
                ..where((v) => v.id.equals(id)))
              .write(
            ViewRecordsCompanion(
              name: Value(m['name'] as String? ?? local.name),
              builtin: Value((m['builtin'] as bool?) ?? local.builtin),
              starredOnly:
                  Value((m['starredOnly'] as bool?) ?? local.starredOnly),
              keyword: Value(m['keyword'] as String? ?? local.keyword),
              fromDay: Value(m['fromDay'] as String?),
              toDay: Value(m['toDay'] as String?),
              weekdays: Value(_weekdays(m['weekdays'])),
              sortOrder:
                  Value((m['sortOrder'] as num?)?.toInt() ?? local.sortOrder),
              sortMode:
                  Value((m['sortMode'] as num?)?.toInt() ?? local.sortMode),
              updatedAt: Value(updated),
            ),
          );
          takeLinks = true;
        }
        if (!takeLinks) continue;
        final links = [
          for (final rawLink in (data['links'] as List?) ?? const [])
            if ((rawLink as Map)['viewId'] == id)
              rawLink['spaceId'] as String?,
        ].whereType<String>().toSet();
        await (meta.delete(meta.viewSpaceLinks)
              ..where((l) => l.viewId.equals(id)))
            .go();
        for (final spaceId in links) {
          final localSpaceId = _spaceAliases[spaceId] ?? spaceId;
          await meta.into(meta.viewSpaceLinks).insert(
                ViewSpaceLinksCompanion.insert(
                  viewId: id,
                  spaceId: localSpaceId,
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }

      // 墓碑
      for (final raw in (data['tombstones'] as List?) ?? const []) {
        final m = (raw as Map).cast<String, dynamic>();
        final kind = m['kind'] as String?;
        final id = m['id'] as String?;
        final deletedAt = (m['deletedAt'] as num?)?.toInt() ?? 0;
        if (kind == null || id == null) continue;
        final existing = await (meta.select(meta.metaTombstones)
              ..where((t) => t.kind.equals(kind) & t.id.equals(id)))
            .getSingleOrNull();
        if (existing == null || existing.deletedAt < deletedAt) {
          await meta.into(meta.metaTombstones).insertOnConflictUpdate(
                MetaTombstonesCompanion.insert(
                  kind: kind,
                  id: id,
                  deletedAt: deletedAt,
                ),
              );
        }
        if (kind == 'space') {
          if (_spaceAliases.containsKey(id)) continue;
          final local = localSpaces[id];
          if (local != null && local.updatedAt <= deletedAt) {
            await store.removeSpaceForSync(id);
          }
        } else if (kind == 'view') {
          final local = localViews[id];
          if (local != null && local.updatedAt <= deletedAt) {
            await (meta.delete(meta.viewRecords)
                  ..where((v) => v.id.equals(id)))
                .go();
          }
        }
      }
    } finally {
      await meta.setSyncApplying(false);
      await store.reloadFromMeta();
    }
  }

  Future<void> _importSpaces(
    Directory root,
    Set<String> applied,
    SyncReport report,
  ) async {
    final dir = Directory(p.join(root.path, 'spaces'));
    if (!await dir.exists()) return;
    final files = <File>[];
    await for (final spaceDir in dir.list()) {
      if (spaceDir is! Directory) continue;
      final remoteSpaceId = p.basename(spaceDir.path);
      final spaceId = _spaceAliases[remoteSpaceId] ?? remoteSpaceId;
      await for (final deviceDir in spaceDir.list()) {
        if (deviceDir is! Directory) continue;
        if (p.basename(deviceDir.path) == deviceId) continue;
        await for (final e in deviceDir.list()) {
          if (e is File && e.path.endsWith('.json')) files.add(e);
        }
      }
      // 确保目录名对应的空间已注册（meta 快照可能尚未到达）
      if (!store.spaces.any((s) => s.id == spaceId)) {
        final first = Directory(
          p.join(spaceDir.path),
        );
        await for (final deviceDir in first.list()) {
          if (deviceDir is! Directory) continue;
          await for (final e in deviceDir.list()) {
            if (e is File && e.path.endsWith('.json')) {
              try {
                final decoded = jsonDecode(await e.readAsString());
                if (decoded is Map && decoded['spaceId'] == spaceId) {
                  await store.ensureSpaceFromSync(
                    id: spaceId,
                    name: (decoded['spaceName'] as String?) ?? spaceId,
                    file: store.isTest
                        ? 'space-$spaceId'
                        : 'roost-space-$spaceId',
                  );
                }
              } catch (_) {}
              if (store.spaces.any((s) => s.id == spaceId)) break;
            }
          }
          if (store.spaces.any((s) => s.id == spaceId)) break;
        }
      }
    }
    files.sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final rel = p.relative(file.path, from: root.path);
      if (applied.contains(rel)) continue;
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is! Map || decoded['kind'] != 'roost-space-snapshot') {
          applied.add(rel);
          continue;
        }
        final snapshot = decoded.cast<String, dynamic>();
        final remoteSpaceId = snapshot['spaceId'] as String? ??
            p.basename(p.dirname(p.dirname(file.path)));
        final spaceId = _spaceAliases[remoteSpaceId] ?? remoteSpaceId;
        if (!store.spaces.any((s) => s.id == spaceId)) {
          await store.ensureSpaceFromSync(
            id: spaceId,
            name: (snapshot['spaceName'] as String?) ?? spaceId,
            file: store.isTest ? 'space-$spaceId' : 'roost-space-$spaceId',
          );
        }
        final db = store.handleFor(spaceId).db;
        final result = await SpaceSync.import(
          db,
          snapshot,
          readBlob: (sha) => _readBlob(root, sha),
        );
        report.recordsMerged += result.total;
        report.deleted += result.deleted;
        // blob 尚未就位的快照不标记已应用，下次同步重试
        if (result.missingBlobs == 0) {
          applied.add(rel);
          report.filesApplied++;
        }
      } catch (e) {
        report.errors.add('space ${p.basename(file.path)}: $e');
        applied.add(rel);
      }
    }
  }

  // ---------- applied 记录 ----------

  File _appliedFile(Directory root) => File(
        p.join(root.path, '.sync', '$deviceId-applied.json'),
      );

  Future<Set<String>> _loadApplied(Directory root) async {
    try {
      final file = _appliedFile(root);
      if (!await file.exists()) return {};
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        return {for (final e in decoded) if (e is String) e};
      }
    } catch (_) {}
    return {};
  }

  Future<void> _saveApplied(Directory root, Set<String> applied) async {
    try {
      final file = _appliedFile(root);
      await file.parent.create(recursive: true);
      final list = applied.toList()
        ..sort();
      final trimmed = list.length <= _maxApplied
          ? list
          : list.sublist(list.length - _maxApplied);
      await _atomicWrite(file, jsonEncode(trimmed));
    } catch (_) {}
  }

  // ---------- 工具 ----------

  static bool _wins(
    int localUpdated,
    int remoteUpdated,
    Map<String, dynamic> localJson,
    Map<String, dynamic> remoteJson,
  ) {
    if (remoteUpdated != localUpdated) return remoteUpdated > localUpdated;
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

  static String _weekdays(Object? raw) {
    if (raw is! List) return '';
    final days = <int>[];
    for (final v in raw) {
      final d = (v as num?)?.toInt();
      if (d != null && d >= 1 && d <= 7) days.add(d);
    }
    days.sort();
    return days.join(',');
  }

  static Map<String, dynamic> _spaceJson(SpaceRecord s) => {
        'name': s.name,
        'color': s.color,
        'icon': s.icon,
        'sortOrder': s.sortOrder,
        'updatedAt': s.updatedAt,
      };

  static Map<String, dynamic> _viewJson(ViewRecord v) => {
        'name': v.name,
        'builtin': v.builtin,
        'starredOnly': v.starredOnly,
        'keyword': v.keyword,
        'fromDay': v.fromDay,
        'toDay': v.toDay,
        'weekdays': v.weekdays,
        'sortOrder': v.sortOrder,
        'sortMode': v.sortMode,
        'updatedAt': v.updatedAt,
      };
}
