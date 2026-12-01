import 'dart:convert';

/// 把 exportAll() 的 JSON 转成便于阅读/分享的 Markdown 与 CSV。
/// 私密思绪不输出正文（Markdown 标注跳过，CSV 以占位符表示）。

String buildMarkdownExport(Map<String, dynamic> data) {
  final buffer = StringBuffer();
  final exportedAt = DateTime.tryParse((data['exportedAt'] ?? '') as String) ??
      DateTime.now();
  buffer.writeln('# 思栖 Roost 导出');
  buffer.writeln();
  buffer.writeln('- 导出时间：${_fmtDateTime(exportedAt)}');
  buffer.writeln();

  final spaces = (data['spaces'] as List?) ?? const [];
  for (final raw in spaces) {
    final m = raw as Map;
    final meta = (m['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    final d = (m['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final name = (meta['name'] ?? '空间') as String;
    buffer.writeln('## $name');
    buffer.writeln();

    final thoughts = ((d['thoughts'] as List?) ?? const [])
        .cast<Map>()
        .where((t) => t['deletedAt'] == null)
        .toList();
    final comments = <int, List<Map>>{};
    for (final c in ((d['comments'] as List?) ?? const []).cast<Map>()) {
      final idx = (c['thought'] as num?)?.toInt() ?? -1;
      comments.putIfAbsent(idx, () => []).add(c);
    }
    final attachments = <int, List<Map>>{};
    for (final a in ((d['attachments'] as List?) ?? const []).cast<Map>()) {
      final idx = (a['thought'] as num?)?.toInt() ?? -1;
      attachments.putIfAbsent(idx, () => []).add(a);
    }
    final tagsByThought = <int, List<String>>{};
    for (final l in ((d['links'] as List?) ?? const []).cast<Map>()) {
      final idx = (l['thought'] as num?)?.toInt() ?? -1;
      final tag = (l['tag'] ?? '') as String;
      if (tag.isNotEmpty) {
        tagsByThought.putIfAbsent(idx, () => []).add(tag);
      }
    }

    final sorted = thoughts.asMap().entries.toList()
      ..sort((a, b) {
        final byDay =
            ((b.value['day'] ?? '') as String).compareTo(
          (a.value['day'] ?? '') as String,
        );
        if (byDay != 0) return byDay;
        return ((b.value['createdAt'] as num?)?.toInt() ?? 0)
            .compareTo((a.value['createdAt'] as num?)?.toInt() ?? 0);
      });

    if (sorted.isEmpty) {
      buffer.writeln('_（没有思绪）_');
      buffer.writeln();
    }
    for (final item in sorted) {
      final idx = item.key;
      final t = item.value;
      final day = (t['day'] ?? '') as String;
      final content = (t['content'] ?? '') as String;
      final locked = (t['locked'] as bool?) ?? false;
      final starred = (t['starred'] as bool?) ?? false;
      final pinned = t['pinnedAt'] != null;
      final flags = [
        if (starred) '⭐',
        if (pinned) '📌',
      ].join();
      buffer.writeln(
        '### $day${flags.isEmpty ? '' : ' $flags'}',
      );
      buffer.writeln();
      if (locked) {
        buffer.writeln('> _[私密思绪，未导出正文]_');
      } else {
        buffer.writeln(content);
        final tags = tagsByThought[idx] ?? const [];
        if (tags.isNotEmpty) {
          buffer.writeln();
          buffer.writeln(tags.map((t) => '#$t').join(' '));
        }
      }
      for (final c in comments[idx] ?? const <Map>[]) {
        buffer.writeln('> 💬 ${c['content'] ?? ''}');
      }
      for (final a in attachments[idx] ?? const <Map>[]) {
        final name = (a['name'] ?? a['mime'] ?? '附件') as String;
        buffer.writeln('> 📎 $name');
      }
      buffer.writeln();
    }
  }
  return buffer.toString();
}

String buildCsvExport(Map<String, dynamic> data) {
  final buffer = StringBuffer();
  buffer.writeln('space,day,time,content,tags,starred,pinned,archived,locked');
  final spaces = (data['spaces'] as List?) ?? const [];
  for (final raw in spaces) {
    final m = raw as Map;
    final meta = (m['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    final d = (m['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final spaceName = (meta['name'] ?? '') as String;
    final tagsByThought = <int, List<String>>{};
    for (final l in ((d['links'] as List?) ?? const []).cast<Map>()) {
      final idx = (l['thought'] as num?)?.toInt() ?? -1;
      final tag = (l['tag'] ?? '') as String;
      if (tag.isNotEmpty) tagsByThought.putIfAbsent(idx, () => []).add(tag);
    }
    final thoughts = ((d['thoughts'] as List?) ?? const []).cast<Map>();
    for (var i = 0; i < thoughts.length; i++) {
      final t = thoughts[i];
      final locked = (t['locked'] as bool?) ?? false;
      final createdAt = (t['createdAt'] as num?)?.toInt() ?? 0;
      final time = DateTime.fromMillisecondsSinceEpoch(createdAt);
      final content = locked
          ? '[私密思绪]'
          : ((t['content'] ?? '') as String).replaceAll('\n', ' ');
      final cells = [
        spaceName,
        (t['day'] ?? '') as String,
        _fmtTime(time),
        content,
        (tagsByThought[i] ?? const []).join(';'),
        '${(t['starred'] as bool?) ?? false}',
        '${t['pinnedAt'] != null}',
        '${t['archivedAt'] != null}',
        '$locked',
      ];
      buffer.writeln(cells.map(_csvCell).join(','));
    }
  }
  return buffer.toString();
}

/// 导入前的规模预览
Map<String, int> summarizeExport(Map<String, dynamic> data) {
  final spaces = (data['spaces'] as List?) ?? const [];
  var thoughts = 0;
  var attachments = 0;
  var comments = 0;
  var events = 0;
  for (final raw in spaces) {
    final d = ((raw as Map)['data'] as Map?) ?? const {};
    thoughts += ((d['thoughts'] as List?) ?? const []).length;
    attachments += ((d['attachments'] as List?) ?? const []).length;
    comments += ((d['comments'] as List?) ?? const []).length;
    events += ((d['calendarEvents'] as List?) ?? const []).length;
  }
  if (spaces.isEmpty) {
    // 单库导出的 JSON
    thoughts = ((data['thoughts'] as List?) ?? const []).length;
    attachments = ((data['attachments'] as List?) ?? const []).length;
    comments = ((data['comments'] as List?) ?? const []).length;
    events = ((data['calendarEvents'] as List?) ?? const []).length;
  }
  return {
    'spaces': spaces.isEmpty ? (thoughts > 0 ? 1 : 0) : spaces.length,
    'thoughts': thoughts,
    'attachments': attachments,
    'comments': comments,
    'events': events,
  };
}

String _csvCell(String value) =>
    '"${value.replaceAll('"', '""')}"';

String _fmtTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String _fmtDateTime(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')} ${_fmtTime(t)}';

/// 预留：把导出的 JSON 转成 CSV 时用到的 UTF-8 BOM，便于 Excel 打开
String csvWithBom(String csv) => '\uFEFF$csv';

String encodeJsonPretty(Map<String, dynamic> data) =>
    const JsonEncoder.withIndent('  ').convert(data);
