import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';

const _jsonType = XTypeGroup(label: 'JSON', extensions: ['json']);

/// 打开 JSON 文件并读取文本（取消返回 null）
Future<String?> pickAndReadJson() async {
  final file = await openFile(acceptedTypeGroups: [_jsonType]);
  if (file == null) return null;
  return File(file.path).readAsString();
}

/// 保存文本为 JSON 文件（取消返回 false）
Future<bool> saveJsonToFile(String content) async {
  final location = await getSaveLocation(
    suggestedName:
        'roost-${DateTime.now().toIso8601String().substring(0, 10)}.json',
    acceptedTypeGroups: [_jsonType],
  );
  if (location == null) return false;
  await File(location.path).writeAsString(content);
  return true;
}

/// 某个库的磁盘占用（sqlite + wal + shm），无法读取返回 0
Future<int> dataFileSize(String dbName) async {
  var total = 0;
  final dirs = <Directory?>[
    await _safe(() => getApplicationDocumentsDirectory()),
    await _safe(() => getApplicationSupportDirectory()),
  ];
  for (final dir in dirs) {
    if (dir == null) continue;
    for (final suffix in ['', '-wal', '-shm']) {
      try {
        final f = File('${dir.path}/$dbName.sqlite$suffix');
        if (await f.exists()) total += await f.length();
      } catch (_) {}
    }
  }
  return total;
}

/// 保存任意文本文件（取消返回 false）
Future<bool> saveTextToFile(String content, String suggestedName) async {
  final location = await getSaveLocation(suggestedName: suggestedName);
  if (location == null) return false;
  await File(location.path).writeAsString(content);
  return true;
}

/// 把附件字节另存为文件（取消返回 false）
Future<bool> saveBytesToFile(List<int> bytes, String suggestedName) async {
  final location = await getSaveLocation(suggestedName: suggestedName);
  if (location == null) return false;
  await File(location.path).writeAsBytes(bytes);
  return true;
}

/// 删除指定库的本地数据库文件（尽力而为；用于删除 vault 或无法修复的损坏数据）
Future<bool> deleteDataFiles(String dbName) async {
  var deleted = false;
  final dirs = <Directory?>[
    await _safe(() => getApplicationDocumentsDirectory()),
    await _safe(() => getApplicationSupportDirectory()),
  ];
  for (final dir in dirs) {
    if (dir == null) continue;
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      try {
        final f = File('${dir.path}/$dbName.sqlite$suffix');
        if (await f.exists()) {
          await f.delete();
          deleted = true;
        }
      } catch (_) {}
    }
  }
  return deleted;
}

/// 列出本机存在的子库文件名（不含 .sqlite 后缀），用于重建管理库
Future<List<String>> listDataFiles({String prefix = 'roost-space-'}) async {
  final names = <String>{};
  final dirs = <Directory?>[
    await _safe(() => getApplicationDocumentsDirectory()),
    await _safe(() => getApplicationSupportDirectory()),
  ];
  for (final dir in dirs) {
    if (dir == null) continue;
    try {
      if (!await dir.exists()) continue;
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.path.split(Platform.pathSeparator).last;
        if (!name.startsWith(prefix) || !name.endsWith('.sqlite')) continue;
        names.add(name.substring(0, name.length - '.sqlite'.length));
      }
    } catch (_) {}
  }
  return names.toList()..sort();
}

Future<Directory?> _safe(Future<Directory?> Function() fn) async {
  try {
    return await fn();
  } catch (_) {
    return null;
  }
}
