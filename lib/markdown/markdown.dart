/// 轻量 Markdown 解析：块级结构 + 行内语法，单遍扫描、带解析缓存。
///
/// 设计目标：
/// - 不引入外部依赖，解析开销 O(n)，同一段文本只解析一次；
/// - 覆盖思绪场景常用语法：标题、段落、粗斜体、行内代码、删除线、
///   高亮、链接、引用、有序/无序/任务列表、围栏代码块、表格、分隔线；
/// - 保留用户输入的换行（日记式内容更符合直觉）。
library;

/// ---------------- 行内节点 ----------------

sealed class MdInline {
  const MdInline();
}

class MdText extends MdInline {
  const MdText(this.text);
  final String text;
}

class MdCodeInline extends MdInline {
  const MdCodeInline(this.code);
  final String code;
}

class MdStrong extends MdInline {
  const MdStrong(this.children);
  final List<MdInline> children;
}

class MdEm extends MdInline {
  const MdEm(this.children);
  final List<MdInline> children;
}

class MdStrike extends MdInline {
  const MdStrike(this.children);
  final List<MdInline> children;
}

class MdMark extends MdInline {
  const MdMark(this.children);
  final List<MdInline> children;
}

class MdLink extends MdInline {
  const MdLink(this.href, this.children);
  final String href;
  final List<MdInline> children;
}

class MdImage extends MdInline {
  const MdImage(this.src, this.alt);
  final String src;
  final String alt;
}

class MdBreak extends MdInline {
  const MdBreak();
}

/// ---------------- 块级节点 ----------------

sealed class MdBlock {
  const MdBlock();
}

class MdParagraph extends MdBlock {
  const MdParagraph(this.text);
  final String text;
}

class MdHeading extends MdBlock {
  const MdHeading(this.level, this.text);
  final int level;
  final String text;
}

class MdCodeBlock extends MdBlock {
  const MdCodeBlock(this.code, this.lang);
  final String code;
  final String? lang;
}

class MdQuote extends MdBlock {
  const MdQuote(this.children);
  final List<MdBlock> children;
}

enum MdAlign { none, left, center, right }

class MdTable extends MdBlock {
  const MdTable(this.header, this.rows, this.aligns);
  final List<String> header;
  final List<List<String>> rows;
  final List<MdAlign> aligns;
}

class MdRule extends MdBlock {
  const MdRule();
}

class MdListItem {
  const MdListItem(this.blocks, {this.checked});
  final List<MdBlock> blocks;
  final bool? checked;
}

class MdListBlock extends MdBlock {
  const MdListBlock({
    required this.ordered,
    required this.start,
    required this.items,
  });
  final bool ordered;
  final int start;
  final List<MdListItem> items;
}

/// ---------------- 文档 ----------------

class MdDocument {
  MdDocument(this.blocks);

  final List<MdBlock> blocks;

  bool get isEmpty => blocks.isEmpty;

  /// 去掉标记后的纯文本（用于摘要、字数统计、搜索）
  String get plainText {
    final out = StringBuffer();
    for (final b in blocks) {
      _plainBlock(b, out);
    }
    return out.toString().trim();
  }

  static void _plainInline(List<MdInline> nodes, StringBuffer out) {
    for (final n in nodes) {
      switch (n) {
        case MdText(:final text):
          out.write(text);
        case MdCodeInline(:final code):
          out.write(code);
        case MdBreak():
          out.write('\n');
        case MdStrong(:final children):
        case MdEm(:final children):
        case MdStrike(:final children):
        case MdMark(:final children):
          _plainInline(children, out);
        case MdLink(:final children):
          _plainInline(children, out);
        case MdImage(:final alt):
          out.write(alt);
      }
    }
  }

  static void _plainBlock(MdBlock b, StringBuffer out) {
    switch (b) {
      case MdParagraph(:final text):
        _plainInline(Markdown.parseInline(text), out);
        out.write('\n');
      case MdHeading(:final text):
        _plainInline(Markdown.parseInline(text), out);
        out.write('\n');
      case MdCodeBlock(:final code):
        out.write(code);
        out.write('\n');
      case MdQuote(:final children):
        children.forEach((c) => _plainBlock(c, out));
      case MdTable(:final header, :final rows):
        out.write(header.join(' '));
        out.write('\n');
        for (final r in rows) {
          out.write(r.join(' '));
          out.write('\n');
        }
      case MdListBlock(:final items):
        for (final item in items) {
          item.blocks.forEach((c) => _plainBlock(c, out));
        }
      case MdRule():
        break;
    }
  }
}

/// ---------------- 解析器 ----------------

class Markdown {
  Markdown._();

  static const int _cacheLimit = 256;
  static final Map<String, MdDocument> _cache = {};

  /// 解析整段文档（带缓存）。超过 [limit] 字符的文本不缓存，避免内存膨胀。
  static MdDocument parse(String source, {int cacheLimit = _cacheLimit}) {
    if (source.isEmpty) return MdDocument(const []);
    final hit = _cache[source];
    if (hit != null) return hit;
    final doc = _Parser(source).parse();
    if (cacheLimit > 0) {
      if (_cache.length >= cacheLimit) {
        _cache.remove(_cache.keys.first);
      }
      _cache[source] = doc;
    }
    return doc;
  }

  /// 清空缓存（测试或切换数据源时使用）
  static void clearCache() => _cache.clear();

  static int get cacheSize => _cache.length;

  /// 只解析行内语法
  static List<MdInline> parseInline(String source) =>
      _InlineParser(source).parse();
}

final RegExp _headingRe = RegExp(r'^(#{1,6})(?:[ \t]+(.*))?$');
final RegExp _fenceRe = RegExp(r'^ {0,3}(`{3,}|~{3,})\s*([^`\s]*)\s*$');
final RegExp _ruleRe =
    RegExp(r'^ {0,3}(?:(?:\*[ \t]*){3,}|(?:-[ \t]*){3,}|(?:_[ \t]*){3,})$');
final RegExp _quoteRe = RegExp(r'^ {0,3}>[ \t]?(.*)$');
final RegExp _listRe =
    RegExp(r'^( *)([-+*]|\d{1,9}[.)])[ \t]+(.*)$');
final RegExp _taskRe = RegExp(r'^\[([ xX])\][ \t]+(.*)$');
final RegExp _tableSepRe =
    RegExp(r'^ *\|?\s*:?-{1,}:?\s*(\|\s*:?-{1,}:?\s*)*\|?\s*$');
final RegExp _blankRe = RegExp(r'^\s*$');

bool _isBlockStart(String line) {
  return _headingRe.hasMatch(line) ||
      _fenceRe.hasMatch(line) ||
      _ruleRe.hasMatch(line) ||
      _quoteRe.hasMatch(line) ||
      _listRe.hasMatch(line);
}

class _Parser {
  _Parser(String source) : lines = source.replaceAll('\r\n', '\n').split('\n');

  final List<String> lines;
  int i = 0;

  MdDocument parse() {
    final blocks = _parseBlocks();
    return MdDocument(blocks);
  }

  List<MdBlock> _parseBlocks() {
    final blocks = <MdBlock>[];
    while (i < lines.length) {
      final line = lines[i];
      if (_blankRe.hasMatch(line)) {
        i++;
        continue;
      }
      final fence = _fenceRe.firstMatch(line);
      if (fence != null) {
        blocks.add(_parseFence(fence));
        continue;
      }
      final heading = _headingRe.firstMatch(line);
      if (heading != null) {
        blocks.add(
          MdHeading(
            heading.group(1)!.length,
            (heading.group(2) ?? '').trim(),
          ),
        );
        i++;
        continue;
      }
      if (_ruleRe.hasMatch(line)) {
        blocks.add(const MdRule());
        i++;
        continue;
      }
      if (_quoteRe.hasMatch(line)) {
        blocks.add(_parseQuote());
        continue;
      }
      if (_isTableStart()) {
        blocks.add(_parseTable());
        continue;
      }
      final list = _listRe.firstMatch(line);
      if (list != null) {
        blocks.add(_parseList(list));
        continue;
      }
      blocks.add(_parseParagraph());
    }
    return blocks;
  }

  MdCodeBlock _parseFence(RegExpMatch fence) {
    final marker = fence.group(1)!;
    final lang = (fence.group(2) ?? '').trim();
    final code = StringBuffer();
    i++;
    while (i < lines.length) {
      final line = lines[i];
      if (line.trimLeft().startsWith(marker)) {
        i++;
        break;
      }
      if (code.isNotEmpty) code.write('\n');
      code.write(line);
      i++;
    }
    return MdCodeBlock(code.toString(), lang.isEmpty ? null : lang);
  }

  MdQuote _parseQuote() {
    final inner = <String>[];
    while (i < lines.length) {
      final m = _quoteRe.firstMatch(lines[i]);
      if (m != null) {
        inner.add(m.group(1) ?? '');
        i++;
      } else if (_blankRe.hasMatch(lines[i]) &&
          i + 1 < lines.length &&
          _quoteRe.hasMatch(lines[i + 1])) {
        inner.add('');
        i++;
      } else {
        break;
      }
    }
    final sub = _Parser(inner.join('\n'));
    return MdQuote(sub.parse().blocks);
  }

  MdListBlock _parseList(RegExpMatch first) {
    final ordered = RegExp(r'\d').hasMatch(first.group(2)!);
    final start = ordered
        ? int.tryParse(first.group(2)!.replaceAll(RegExp(r'[.)]$'), '')) ?? 1
        : 1;
    final items = <MdListItem>[];
    while (i < lines.length) {
      final m = _listRe.firstMatch(lines[i]);
      if (m == null) break;
      final sameKind = RegExp(r'\d').hasMatch(m.group(2)!) == ordered;
      if (!sameKind) break;
      final indent = m.group(1)!.length;
      var body = m.group(3) ?? '';
      bool? checked;
      if (!ordered) {
        final task = _taskRe.firstMatch(body);
        if (task != null) {
          checked = task.group(1)!.toLowerCase() == 'x';
          body = task.group(2)!;
        }
      }
      i++;
      // 缩进续行（列表项内的换行/嵌套内容）
      final rest = <String>[body];
      final baseIndent = indent + m.group(2)!.length + 1;
      while (i < lines.length) {
        final next = lines[i];
        if (_blankRe.hasMatch(next)) {
          // 空行后仍是缩进内容才继续
          var j = i + 1;
          if (j < lines.length &&
              _leadingSpaces(lines[j]) > indent &&
              !_listRe.hasMatch(lines[j])) {
            rest.add('');
            i++;
            continue;
          }
          break;
        }
        final spaces = _leadingSpaces(next);
        if (spaces <= indent && _listRe.hasMatch(next)) break;
        if (spaces <= indent && !_listRe.hasMatch(next)) {
          // 顶格的普通行：作为该列表项的续行
          if (_isBlockStart(next)) break;
          rest.add(next.trimLeft());
          i++;
          continue;
        }
        final strip = spaces > baseIndent ? baseIndent : spaces;
        rest.add(next.length > strip ? next.substring(strip) : '');
        i++;
      }
      final sub = _Parser(rest.join('\n'));
      items.add(MdListItem(sub.parse().blocks, checked: checked));
    }
    return MdListBlock(ordered: ordered, start: start, items: items);
  }

  bool _isTableStart() {
    if (i + 1 >= lines.length) return false;
    if (!lines[i].contains('|')) return false;
    return _tableSepRe.hasMatch(lines[i + 1]);
  }

  MdTable _parseTable() {
    final header = _splitRow(lines[i]);
    i++;
    final aligns = <MdAlign>[];
    for (final cell in _splitRow(lines[i])) {
      final left = cell.startsWith(':');
      final right = cell.endsWith(':');
      aligns.add(left && right
          ? MdAlign.center
          : right
              ? MdAlign.right
              : left
                  ? MdAlign.left
                  : MdAlign.none);
    }
    i++;
    final rows = <List<String>>[];
    while (i < lines.length &&
        !_blankRe.hasMatch(lines[i]) &&
        lines[i].contains('|')) {
      rows.add(_splitRow(lines[i]));
      i++;
    }
    while (aligns.length < header.length) {
      aligns.add(MdAlign.none);
    }
    return MdTable(header, rows, aligns);
  }

  List<String> _splitRow(String line) {
    var s = line.trim();
    if (s.startsWith('|')) s = s.substring(1);
    if (s.endsWith('|')) s = s.substring(0, s.length - 1);
    final cells = <String>[];
    final buf = StringBuffer();
    var escaped = false;
    for (var k = 0; k < s.length; k++) {
      final ch = s[k];
      if (escaped) {
        buf.write(ch);
        escaped = false;
        continue;
      }
      if (ch == r'\' && k + 1 < s.length && s[k + 1] == '|') {
        escaped = true;
        continue;
      }
      if (ch == '|') {
        cells.add(buf.toString().trim());
        buf.clear();
        continue;
      }
      buf.write(ch);
    }
    cells.add(buf.toString().trim());
    return cells;
  }

  MdParagraph _parseParagraph() {
    final buf = StringBuffer();
    while (i < lines.length) {
      final line = lines[i];
      if (_blankRe.hasMatch(line)) break;
      if (buf.isNotEmpty && _isBlockStart(line)) break;
      if (buf.isNotEmpty) buf.write('\n');
      buf.write(line.trimRight());
      i++;
    }
    return MdParagraph(buf.toString());
  }
}

int _leadingSpaces(String s) {
  var n = 0;
  while (n < s.length && (s[n] == ' ' || s[n] == '\t')) {
    n += s[n] == '\t' ? 4 : 1;
  }
  return n;
}

/// ---------------- 行内解析 ----------------

class _InlineParser {
  _InlineParser(this.src);

  final String src;
  int i = 0;

  List<MdInline> parse() {
    final nodes = _scan();
    return nodes;
  }

  List<MdInline> _scan() {
    final nodes = <MdInline>[];
    final buf = StringBuffer();
    void flush() {
      if (buf.isEmpty) return;
      nodes.add(MdText(buf.toString()));
      buf.clear();
    }

    while (i < src.length) {
      final ch = src[i];
      if (ch == r'\') {
        if (i + 1 < src.length) {
          buf.write(src[i + 1]);
          i += 2;
        } else {
          buf.write(ch);
          i++;
        }
        continue;
      }
      if (ch == '\n') {
        flush();
        nodes.add(const MdBreak());
        i++;
        continue;
      }
      if (ch == '`') {
        final run = _runLength(i, '`');
        final close = src.indexOf('`' * run, i + run);
        if (close > i) {
          flush();
          nodes.add(MdCodeInline(src.substring(i + run, close)));
          i = close + run;
          continue;
        }
      }
      if (ch == '*' || ch == '_') {
        final run = _runLength(i, ch);
        // `_` 出现在单词内部（如 snake_case）时按字面处理
        final inWord = ch == '_' &&
            i > 0 &&
            RegExp(r'[A-Za-z0-9]').hasMatch(src[i - 1]);
        if (!inWord) {
          // ***text***：粗体 + 斜体
          if (run >= 3) {
            final close3 = _findClose(ch * 3, i + 3);
            if (close3 > i + 3) {
              flush();
              nodes.add(
                MdStrong([
                  MdEm(_InlineParser(src.substring(i + 3, close3)).parse()),
                ]),
              );
              i = close3 + 3;
              continue;
            }
          }
          final used = run >= 2 ? 2 : 1;
          final marker = ch * used;
          final close = _findClose(marker, i + used);
          if (close > i + used) {
            flush();
            final inner = _InlineParser(
              src.substring(i + used, close),
            ).parse();
            final node = used == 2 ? MdStrong(inner) : MdEm(inner);
            nodes.add(node);
            i = close + used;
            continue;
          }
        }
      }
      if (ch == '~' && i + 1 < src.length && src[i + 1] == '~') {
        final close = _findClose('~~', i + 2);
        if (close > i + 2) {
          flush();
          nodes.add(MdStrike(_InlineParser(src.substring(i + 2, close)).parse()));
          i = close + 2;
          continue;
        }
      }
      if (ch == '=' && i + 1 < src.length && src[i + 1] == '=') {
        final close = _findClose('==', i + 2);
        if (close > i + 2) {
          flush();
          nodes.add(MdMark(_InlineParser(src.substring(i + 2, close)).parse()));
          i = close + 2;
          continue;
        }
      }
      if (ch == '[') {
        final link = _tryLink();
        if (link != null) {
          flush();
          nodes.add(link);
          continue;
        }
      }
      if (ch == '!' && i + 1 < src.length && src[i + 1] == '[') {
        final image = _tryImage();
        if (image != null) {
          flush();
          nodes.add(image);
          continue;
        }
      }
      if (ch == '<') {
        final auto = _tryAutolink();
        if (auto != null) {
          flush();
          nodes.add(auto);
          continue;
        }
      }
      if ((ch == 'h' || ch == 'w') && _atWordBoundary(i)) {
        final url = _tryBareUrl();
        if (url != null) {
          flush();
          nodes.add(url);
          continue;
        }
      }
      buf.write(ch);
      i++;
    }
    flush();
    return nodes;
  }

  int _runLength(int start, String ch) {
    var n = 0;
    while (start + n < src.length && src[start + n] == ch) {
      n++;
    }
    return n;
  }

  int _findClose(String marker, int from) {
    var idx = src.indexOf(marker, from);
    while (idx > 0) {
      if (src[idx - 1] != r'\') return idx;
      idx = src.indexOf(marker, idx + marker.length);
    }
    return -1;
  }

  MdInline? _tryLink() {
    final close = src.indexOf(']', i + 1);
    if (close < 0 || close + 1 >= src.length || src[close + 1] != '(') {
      return null;
    }
    final paren = src.indexOf(')', close + 2);
    if (paren < 0) return null;
    final label = src.substring(i + 1, close);
    var href = src.substring(close + 2, paren).trim();
    // 去掉可选的 title：url "title"
    final space = href.indexOf(RegExp(r'\s'));
    if (space > 0) href = href.substring(0, space);
    if (href.isEmpty) return null;
    i = paren + 1;
    return MdLink(href, _InlineParser(label).parse());
  }

  MdInline? _tryImage() {
    final save = i;
    i++; // skip '!'
    final close = src.indexOf(']', i + 1);
    if (close < 0 || close + 1 >= src.length || src[close + 1] != '(') {
      i = save;
      return null;
    }
    final paren = src.indexOf(')', close + 2);
    if (paren < 0) {
      i = save;
      return null;
    }
    final alt = src.substring(i + 1, close);
    final href = src.substring(close + 2, paren).trim();
    i = paren + 1;
    return MdImage(href, alt);
  }

  MdInline? _tryAutolink() {
    final close = src.indexOf('>', i + 1);
    if (close < 0) return null;
    final inner = src.substring(i + 1, close);
    if (!inner.contains('://') &&
        !inner.startsWith('mailto:') &&
        !inner.contains('@')) {
      return null;
    }
    final href = inner.contains('://') || inner.startsWith('mailto:')
        ? inner
        : 'mailto:$inner';
    i = close + 1;
    return MdLink(href, [MdText(inner)]);
  }

  bool _atWordBoundary(int at) {
    if (at == 0) return true;
    final prev = src[at - 1];
    return !RegExp(r'[A-Za-z0-9/]').hasMatch(prev);
  }

  MdInline? _tryBareUrl() {
    final m = RegExp(r'^(https?://|www\.)[^\s<>()]+').firstMatch(
      src.substring(i),
    );
    if (m == null) return null;
    var url = m.group(0)!;
    while (url.isNotEmpty) {
      final last = url[url.length - 1];
      if (',.;:!?'.contains(last) || last == ')') {
        url = url.substring(0, url.length - 1);
      } else {
        break;
      }
    }
    if (url.length < 5) return null;
    i += url.length;
    final href = url.startsWith('www.') ? 'https://$url' : url;
    return MdLink(href, [MdText(url)]);
  }
}
