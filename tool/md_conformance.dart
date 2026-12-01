/// 粗略一致性统计：把规范示例的期望 HTML 去掉标签/解码实体后，
/// 与当前解析器的纯文本对比，按章节输出通过率。
///
/// 用法：dart run tool/md_conformance.dart <spec.txt> [--verbose]
import 'dart:io';

import 'package:roost/markdown/markdown.dart';

final _exampleRe = RegExp(r'^`{32} example(?:\s+\S+)?$');
final _sectionRe = RegExp(r'^#{2,3} (.+)$');

String _unescapeHtml(String html) {
  const named = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': '\u00A0',
    'copy': '\u00A9',
    'ouml': '\u00F6',
    'hellip': '\u2026',
    'mdash': '\u2014',
    'ndash': '\u2013',
    'rsquo': '\u2019',
    'lsquo': '\u2018',
    'ldquo': '\u201C',
    'rdquo': '\u201D',
  };
  return html.replaceAllMapped(
    RegExp(r'&(#x?[0-9A-Fa-f]+|[A-Za-z][A-Za-z0-9]*);'),
    (m) {
      final v = m.group(1)!;
      if (v.startsWith('#x') || v.startsWith('#X')) {
        return String.fromCharCode(int.parse(v.substring(2), radix: 16));
      }
      if (v.startsWith('#')) {
        return String.fromCharCode(int.parse(v.substring(1)));
      }
      return named[v] ?? m.group(0)!;
    },
  );
}

String _plainFromHtml(String html) {
  var s = html
      // 图片的可见文本来自 alt
      .replaceAllMapped(
        RegExp(r'<img\b[^>]*\balt="([^"]*)"[^>]*>', caseSensitive: false),
        (m) => m.group(1)!,
      )
      .replaceAllMapped(
        RegExp(r"<img\b[^>]*\balt='([^']*)'[^>]*>", caseSensitive: false),
        (m) => m.group(1)!,
      )
      .replaceAll(RegExp(r'<pre><code[^>]*>'), '')
      .replaceAll('<pre>', '')
      .replaceAll('</code></pre>', '')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  s = _unescapeHtml(s);
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _normalize(String text) =>
    text.replaceAll('\u00A0', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

void main(List<String> args) {
  final specPath = args.isNotEmpty ? args.first : 'spec.txt';
  final verbose = args.contains('--verbose');
  final lines = File(specPath).readAsLinesSync();
  var section = '(intro)';
  var total = 0;
  var passed = 0;
  var nonHtmlTotal = 0;
  var nonHtmlPassed = 0;
  final bySection = <String, List<int>>{};
  final failures = <String>[];

  for (var i = 0; i < lines.length; i++) {
    final sec = _sectionRe.firstMatch(lines[i]);
    if (sec != null) {
      section = sec.group(1)!.trim();
      continue;
    }
    if (!_exampleRe.hasMatch(lines[i])) continue;
    // 收集 markdown
    final md = <String>[];
    i++;
    while (i < lines.length && lines[i] != '.') {
      md.add(lines[i]);
      i++;
    }
    if (i >= lines.length) break;
    i++; // skip '.'
    final html = <String>[];
    while (i < lines.length && !lines[i].startsWith('`' * 32)) {
      html.add(lines[i]);
      i++;
    }
    // 规范用 → 表示制表符
    final source = md.join('\n').replaceAll('\u2192', '\t');
    final expected = _plainFromHtml(
      html.join('\n').replaceAll('\u2192', '\t'),
    );
    final actual = _normalize(Markdown.parse(source).plainText);
    total++;
    final isHtml = section.toLowerCase().contains('html');
    if (!isHtml) nonHtmlTotal++;
    final stats = bySection.putIfAbsent(section, () => [0, 0]);
    stats[1]++;
    if (expected == actual) {
      passed++;
      stats[0]++;
      if (!isHtml) nonHtmlPassed++;
    } else if (verbose) {
      failures.add(
        '[${section}] input=${source.replaceAll('\n', r'\n')}\n'
        '  expected: $expected\n  actual:   $actual',
      );
    }
  }

  bySection.forEach((name, s) {
    final pct = s[1] == 0 ? 0 : (s[0] * 100 / s[1]).round();
    stdout.writeln('${s[0].toString().padLeft(3)}/${s[1].toString().padRight(3)} '
        '${pct.toString().padLeft(3)}%  $name');
  });
  stdout.writeln('---');
  final pct = total == 0 ? 0 : (passed * 100 / total).round();
  stdout.writeln('plain-text: $passed/$total ($pct%)');
  final nonHtmlPct =
      nonHtmlTotal == 0 ? 0 : (nonHtmlPassed * 100 / nonHtmlTotal).round();
  stdout.writeln(
      'excluding HTML: $nonHtmlPassed/$nonHtmlTotal ($nonHtmlPct%)');
  if (verbose && failures.isNotEmpty) {
    stdout.writeln('\n${failures.length} failures (first 40):');
    failures.forEach(stdout.writeln);
  }
}
