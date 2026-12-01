import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database_provider.dart';

/// 一份本地备份（JSON 全文导出）
class BackupEntry {
  const BackupEntry({
    required this.path,
    required this.time,
    required this.bytes,
  });

  final String path;
  final DateTime time;
  final int bytes;

  String get name => path.split(Platform.pathSeparator).last;
}

/// 本地备份：把 exportAll() 的 JSON 写到应用文档目录下的 roost-backups。
/// 自动备份在启动时触发（距上次超过 24 小时），最多保留 10 份。
class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  static const String _prefix = 'roost-backup-';
  static const String _autoKey = 'autoBackup';
  static const int _keep = 10;

  Future<Directory?> _dir({bool create = false}) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/roost-backups');
      if (create && !await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<String?> directoryPath() async => (await _dir())?.path;

  Future<bool> autoBackupEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoKey) ?? true;
  }

  Future<void> setAutoBackup(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoKey, value);
  }

  Future<List<BackupEntry>> list() async {
    final dir = await _dir();
    if (dir == null || !await dir.exists()) return const [];
    final entries = <BackupEntry>[];
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.path.split(Platform.pathSeparator).last;
      if (!name.startsWith(_prefix) || !name.endsWith('.json')) continue;
      try {
        final stat = await entity.stat();
        entries.add(BackupEntry(
          path: entity.path,
          time: stat.modified,
          bytes: stat.size,
        ));
      } catch (_) {}
    }
    entries.sort((a, b) => b.time.compareTo(a.time));
    return entries;
  }

  Future<BackupEntry?> create() async {
    final dir = await _dir(create: true);
    if (dir == null) return null;
    final content = jsonEncode(await DataStore.instance.exportAll());
    final now = DateTime.now();
    final file = File('${dir.path}/$_prefix${_stamp(now)}.json');
    await file.writeAsString(content);
    await _prune(dir);
    return BackupEntry(path: file.path, time: now, bytes: content.length);
  }

  Future<BackupEntry?> maybeAutoBackup() async {
    try {
      if (!await autoBackupEnabled()) return null;
      final backups = await list();
      if (backups.isNotEmpty &&
          DateTime.now().difference(backups.first.time) <
              const Duration(hours: 24)) {
        return null;
      }
      return await create();
    } catch (_) {
      return null;
    }
  }

  Future<int> restore(BackupEntry entry) async {
    final raw = await File(entry.path).readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['app'] != 'roost') {
      throw const FormatException('not a roost backup');
    }
    return DataStore.instance.importAll(Map<String, dynamic>.from(decoded));
  }

  Future<void> delete(BackupEntry entry) async {
    try {
      final file = File(entry.path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> _prune(Directory dir) async {
    final backups = await list();
    for (var i = _keep; i < backups.length; i++) {
      try {
        await File(backups[i].path).delete();
      } catch (_) {}
    }
  }

  static String _stamp(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}-'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}';
  }
}
