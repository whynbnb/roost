/// 轻量 Markdown 解析：块级结构 + 行内语法，单遍扫描、带解析缓存。
///
/// 语法对齐 CommonMark 0.31.2 与 GFM 0.29 的常用子集：
/// - 块级：ATX/Setext 标题、段落、缩进代码块、围栏代码块、引用、有序/无序/
///   任务列表（紧/松）、表格、分隔线、链接引用定义；
/// - 行内：强调（CommonMark 分隔符算法）、行内代码、删除线、高亮、链接/
///   图片/引用式链接、自动链接（含 GFM 扩展）、实体、硬换行、转义；
/// - 安全取舍：原始 HTML 按字面文本显示，不执行、不加载远程图片。
library;

import 'entities.dart';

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
  const MdLink(this.href, this.children, {this.title});
  final String href;
  final String? title;
  final List<MdInline> children;
}

class MdImage extends MdInline {
  const MdImage(this.src, this.alt, {this.title});
  final String src;
  final String alt;
  final String? title;
}

class MdBreak extends MdInline {
  const MdBreak({this.hard = false});
  final bool hard;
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
    this.tight = true,
  });
  final bool ordered;
  final int start;
  final List<MdListItem> items;

  /// 紧凑列表：项目之间不额外留白
  final bool tight;
}

/// 链接引用定义
class MdLinkRef {
  const MdLinkRef(this.destination, {this.title});
  final String destination;
  final String? title;
}

/// ---------------- 文档 ----------------

class MdDocument {
  MdDocument(this.blocks, [this.refs = const {}]);

  final List<MdBlock> blocks;
  final Map<String, MdLinkRef> refs;

  bool get isEmpty => blocks.isEmpty;

  /// 去掉标记后的纯文本（用于摘要、字数统计、搜索）
  String get plainText {
    final out = StringBuffer();
    for (final b in blocks) {
      _plainBlock(b, out);
    }
    return out.toString().trim();
  }

  void _plainInline(List<MdInline> nodes, StringBuffer out) {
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

  void _plainBlock(MdBlock b, StringBuffer out) {
    switch (b) {
      case MdParagraph(:final text):
        _plainInline(Markdown.parseInline(text, refs: refs), out);
        out.write('\n');
      case MdHeading(:final text):
        _plainInline(Markdown.parseInline(text, refs: refs), out);
        out.write('\n');
      case MdCodeBlock(:final code):
        out.write(code);
        out.write('\n');
      case MdQuote(:final children):
        children.forEach((c) => _plainBlock(c, out));
      case MdTable(:final header, :final rows):
        String cell(String raw) {
          final buf = StringBuffer();
          _plainInline(Markdown.parseInline(raw, refs: refs), buf);
          return buf.toString();
        }

        out.write(header.map(cell).join(' '));
        out.write('\n');
        for (final r in rows) {
          out.write(r.map(cell).join(' '));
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

bool _containsLink(List<MdInline> nodes) {
  for (final n in nodes) {
    switch (n) {
      case MdLink():
        return true;
      case MdStrong(:final children):
      case MdEm(:final children):
      case MdStrike(:final children):
      case MdMark(:final children):
        if (_containsLink(children)) return true;
      default:
        break;
    }
  }
  return false;
}

/// ---------------- 解析器入口 ----------------

class Markdown {
  Markdown._();

  static const int _cacheLimit = 256;
  static final Map<String, MdDocument> _cache = {};

  /// 解析整段文档（带缓存）。超过 [cacheLimit] 条后淘汰最早条目。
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

  /// 只解析行内语法。[refs] 用于解析引用式链接。
  static List<MdInline> parseInline(
    String source, {
    Map<String, MdLinkRef> refs = const {},
  }) =>
      _InlineParser(source, refs).parse();
}

/// ---------------- 正则 ----------------

final RegExp _headingRe = RegExp(r'^ {0,3}(#{1,6})(?:[ \t]+(.*))?$');
final RegExp _setextRe = RegExp(r'^ {0,3}(=+|-+)[ \t]*$');
final RegExp _fenceRe = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');
final RegExp _ruleRe =
    RegExp(r'^ {0,3}(?:(?:\*[ \t]*){3,}|(?:-[ \t]*){3,}|(?:_[ \t]*){3,})$');
final RegExp _quoteRe = RegExp(r'^ {0,3}>[ \t]?(.*)$');
final RegExp _listRe =
    RegExp(r'^( {0,3})([-+*]|\d{1,9}[.)])([ \t]+|$)(.*)$');
final RegExp _taskRe = RegExp(r'^\[([ xX])\][ \t]+(.*)$');
final RegExp _tableSepRe =
    RegExp(r'^ *\|?\s*:?-{1,}:?\s*(\|\s*:?-{1,}:?\s*)*\|?\s*$');
final RegExp _blankRe = RegExp(r'^[ \t]*$');
final RegExp _defRe = RegExp(r'^ {0,3}\[((?:[^\\\[\]]|\\.)+)\]:[ \t]*(.*)$');

bool _isBlank(String line) => _blankRe.hasMatch(line);

int _indentOf(String line) {
  var n = 0;
  while (n < line.length && line[n] == ' ') {
    n++;
  }
  return n;
}

/// 去掉最多 [n] 个前导空格
String _stripIndent(String line, int n) {
  var k = 0;
  while (k < n && k < line.length && line[k] == ' ') {
    k++;
  }
  return line.substring(k);
}

/// 把制表符按 4 列制表位展开（CommonMark 的近似处理）
String _expandTabs(String input) {
  if (!input.contains('\t')) return input;
  final out = StringBuffer();
  var col = 0;
  for (final rune in input.runes) {
    if (rune == 0x09) {
      final spaces = 4 - (col % 4);
      out.write(' ' * spaces);
      col += spaces;
    } else if (rune == 0x0A) {
      out.write('\n');
      col = 0;
    } else {
      out.writeCharCode(rune == 0 ? 0xFFFD : rune);
      col++;
    }
  }
  return out.toString();
}

class _Parser {
  _Parser(String source, [Map<String, MdLinkRef>? refs])
      : lines = _expandTabs(source.replaceAll('\r\n', '\n')).split('\n'),
        refs = refs ?? {};

  final List<String> lines;
  final Map<String, MdLinkRef> refs;
  int i = 0;

  MdDocument parse() => MdDocument(_parseBlocks(), refs);

  List<MdBlock> _parseBlocks() {
    final blocks = <MdBlock>[];
    while (i < lines.length) {
      final line = lines[i];
      if (_isBlank(line)) {
        i++;
        continue;
      }
      // HTML 注释：不可见内容，直接跳过（不执行任何 HTML）
      if (line.trimLeft().startsWith('<!--')) {
        while (i < lines.length) {
          final done = lines[i].contains('-->');
          i++;
          if (done) break;
        }
        continue;
      }
      // 缩进代码块
      if (_indentOf(line) >= 4) {
        blocks.add(_parseIndentedCode());
        continue;
      }
      final fence = _fenceRe.firstMatch(line);
      if (fence != null && !_isClosingFenceOnly(fence, line)) {
        blocks.add(_parseFence(fence));
        continue;
      }
      final heading = _headingRe.firstMatch(line);
      if (heading != null) {
        var text = (heading.group(2) ?? '').trimRight();
        // 去掉可选的结尾 # 序列
        text = text.replaceFirst(RegExp(r'[ \t]+#+[ \t]*$'), '');
        if (text.isNotEmpty && text.replaceAll('#', '').isEmpty) {
          text = '';
        }
        blocks.add(MdHeading(heading.group(1)!.length, text.trim()));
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
      final list = _listRe.firstMatch(line);
      if (list != null && _validListItem(list)) {
        blocks.add(_parseList(list));
        continue;
      }
      // 表格：当前行是表头，下一行是分隔行
      if (_isTableStart()) {
        blocks.add(_parseTable());
        continue;
      }
      // 链接引用定义
      if (_tryDefinition()) {
        continue;
      }
      final paragraph = _parseParagraph();
      if (paragraph != null) blocks.add(paragraph);
    }
    return blocks;
  }

  bool _isClosingFenceOnly(RegExpMatch fence, String line) {
    // 顶层出现只有围栏字符的行，按分隔线/段落处理会误伤；这里只用于判定
    // 起始围栏的信息串不能包含反引号（CommonMark 规定）
    final marker = fence.group(1)!;
    final info = fence.group(2) ?? '';
    if (marker.startsWith('`') && info.contains('`')) return true;
    return false;
  }

  MdCodeBlock _parseIndentedCode() {
    final buf = <String>[];
    while (i < lines.length) {
      final line = lines[i];
      if (_isBlank(line)) {
        buf.add('');
        i++;
        continue;
      }
      if (_indentOf(line) < 4) break;
      buf.add(_stripIndent(line, 4));
      i++;
    }
    while (buf.isNotEmpty && buf.last.isEmpty) {
      buf.removeLast();
    }
    return MdCodeBlock(buf.join('\n'), null);
  }

  MdCodeBlock _parseFence(RegExpMatch fence) {
    final marker = fence.group(1)!;
    final ch = marker[0];
    final info = (fence.group(2) ?? '').trim();
    final lang = info.isEmpty ? null : info.split(RegExp(r'\s+')).first;
    final openIndent = _indentOf(lines[i]);
    final buf = <String>[];
    i++;
    while (i < lines.length) {
      final line = lines[i];
      final m = RegExp(
        '^ {0,3}${ch == '`' ? '`' : '~'}{${marker.length},}[ \\t]*\$',
      ).firstMatch(line);
      if (m != null) {
        i++;
        break;
      }
      buf.add(_stripIndent(line, openIndent));
      i++;
    }
    return MdCodeBlock(buf.join('\n'), lang);
  }

  MdQuote _parseQuote() {
    final inner = <String>[];
    while (i < lines.length) {
      final line = lines[i];
      final m = _quoteRe.firstMatch(line);
      if (m != null) {
        inner.add(m.group(1) ?? '');
        i++;
        continue;
      }
      if (_isBlank(line)) {
        // 空行后仍是引用才继续
        var j = i + 1;
        while (j < lines.length && _isBlank(lines[j])) {
          j++;
        }
        if (j < lines.length && _quoteRe.hasMatch(lines[j])) {
          inner.add('');
          i++;
          continue;
        }
        break;
      }
      // 惰性续行：引用段落未结束时，不带 > 的普通文本仍属于引用
      if (inner.isNotEmpty &&
          inner.last.trim().isNotEmpty &&
          !_setextRe.hasMatch(line) &&
          !_interruptsParagraph(line)) {
        inner.add(line);
        i++;
        continue;
      }
      break;
    }
    final sub = _Parser(inner.join('\n'), refs);
    return MdQuote(sub.parse().blocks);
  }

  bool _validListItem(RegExpMatch m) {
    final spaces = m.group(3) ?? '';
    final rest = m.group(4) ?? '';
    // `-foo` 不是列表；`-` 单独成项可以
    if (spaces.isEmpty && rest.isNotEmpty) return false;
    // 有序列表的起始编号为 0 时，CommonMark 允许，但只有 1 能打断段落
    return true;
  }

  String _markerKind(String markup) {
    if (RegExp(r'^\d').hasMatch(markup)) {
      return markup.endsWith(')') ? 'ol)' : 'ol.';
    }
    return 'ul$markup';
  }

  MdListBlock _parseList(RegExpMatch first) {
    final firstMarkup = first.group(2)!;
    final ordered = RegExp(r'^\d').hasMatch(firstMarkup);
    final kind = _markerKind(firstMarkup);
    final baseIndent = first.group(1)!.length;
    final start = ordered
        ? int.tryParse(firstMarkup.replaceAll(RegExp(r'[.)]$'), '')) ?? 1
        : 1;
    final items = <MdListItem>[];
    var loose = false;

    do {
      final m = _listRe.firstMatch(lines[i]);
      if (m == null) break;
      if (m.group(1)!.length != baseIndent) break;
      if (_markerKind(m.group(2)!) != kind) break;
      if (!_validListItem(m)) break;

      final markup = m.group(2)!;
      final spacesRaw = m.group(3) ?? '';
      var rest = m.group(4) ?? '';
      final leadingSpaces = spacesRaw.length;
      final pad = leadingSpaces == 0
          ? 1
          : (leadingSpaces <= 4 ? leadingSpaces : 1);
      if (leadingSpaces > 4) {
        rest = '${' ' * (leadingSpaces - 1)}$rest';
      }
      final contentIndent = baseIndent + markup.length + pad;

      bool? checked;
      if (!ordered) {
        final task = _taskRe.firstMatch(rest);
        if (task != null) {
          checked = task.group(1)!.toLowerCase() == 'x';
          rest = task.group(2)!;
        }
      }

      final body = <String>[rest];
      i++;
      var itemLoose = false;
      while (i < lines.length) {
        final line = lines[i];
        if (_isBlank(line)) {
          final nextIdx = _nextNonBlank(i);
          if (nextIdx >= lines.length) break;
          final next = lines[nextIdx];
          final nextIndent = _indentOf(next);
          final nextMarker = _listMarkerOf(next);
          if (nextMarker != null &&
              _indentOf(next) == baseIndent &&
              _markerKind(nextMarker) == kind) {
            // 项目之间的空行 → 松列表，跳到下一项
            loose = true;
            itemLoose = true;
            i = nextIdx;
            break;
          }
          if (nextIndent >= contentIndent) {
            body.add('');
            i++;
            continue;
          }
          break;
        }
        final indent = _indentOf(line);
        final marker = _listMarkerOf(line);
        if (marker != null && indent <= baseIndent) break;
        if (indent >= contentIndent) {
          body.add(_stripIndent(line, contentIndent));
          i++;
          continue;
        }
        if (indent > baseIndent) {
          // 缩进不足但仍是该项目的续行
          body.add(_stripIndent(line, indent));
          i++;
          continue;
        }
        // 惰性段落续行
        if (_canLazyContinue(body) && !_interruptsParagraph(line)) {
          body.add(line.trimLeft());
          i++;
          continue;
        }
        break;
      }
      // 内部空行也意味着松列表
      if (body.contains('')) {
        final trailing = body.lastIndexOf('');
        final hasContentAfter = body.skip(trailing + 1).any((l) => l.isNotEmpty);
        if (hasContentAfter) itemLoose = true;
      }
      loose = loose || itemLoose;

      final sub = _Parser(body.join('\n'), refs);
      items.add(MdListItem(sub.parse().blocks, checked: checked));
      if (i >= lines.length) break;
      final next = _listRe.firstMatch(lines[i]);
      if (next == null) break;
      if (next.group(1)!.length != baseIndent) break;
      if (_markerKind(next.group(2)!) != kind) break;
    } while (i < lines.length);

    return MdListBlock(
      ordered: ordered,
      start: start,
      items: items,
      tight: !loose,
    );
  }

  int _nextNonBlank(int from) {
    var j = from;
    while (j < lines.length && _isBlank(lines[j])) {
      j++;
    }
    return j;
  }

  String? _listMarkerOf(String line) {
    final m = _listRe.firstMatch(line);
    if (m == null) return null;
    if (!_validListItem(m)) return null;
    return m.group(2);
  }

  bool _canLazyContinue(List<String> body) {
    if (body.isEmpty) return false;
    return body.last.trim().isNotEmpty;
  }

  bool _isTableStart() {
    if (i + 1 >= lines.length) return false;
    final header = lines[i];
    final sep = lines[i + 1];
    if (!_tableSepRe.hasMatch(sep)) return false;
    final headerCells = _splitRow(header);
    final sepCells = _splitRow(sep);
    if (headerCells.length != sepCells.length) return false;
    // 至少需要一行里有未转义的管道，避免把 Setext 误判成表格
    return _hasUnescapedPipe(header) || _hasUnescapedPipe(sep);
  }

  bool _hasUnescapedPipe(String line) {
    var escaped = false;
    for (var k = 0; k < line.length; k++) {
      final ch = line[k];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\') {
        escaped = true;
        continue;
      }
      if (ch == '|') return true;
    }
    return false;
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
    while (i < lines.length) {
      final line = lines[i];
      if (_isBlank(line)) break;
      if (_quoteRe.hasMatch(line) ||
          _ruleRe.hasMatch(line) ||
          _headingRe.hasMatch(line) ||
          _fenceRe.hasMatch(line) ||
          (_listRe.hasMatch(line) && _validListItem(_listRe.firstMatch(line)!))) {
        break;
      }
      final cells = _splitRow(line);
      rows.add([
        for (var c = 0; c < header.length; c++) c < cells.length ? cells[c] : '',
      ]);
      i++;
    }
    while (aligns.length < header.length) {
      aligns.add(MdAlign.none);
    }
    return MdTable(header, rows, aligns);
  }

  /// 拆分表格行：`\|` 表示字面管道（代码/强调里同样成立）
  List<String> _splitRow(String line) {
    var s = line.trim();
    if (s.startsWith('|')) s = s.substring(1);
    if (s.endsWith('|') && !s.endsWith(r'\|')) {
      s = s.substring(0, s.length - 1);
    }
    final cells = <String>[];
    final buf = StringBuffer();
    var escaped = false;
    for (var k = 0; k < s.length; k++) {
      final ch = s[k];
      if (escaped) {
        if (ch == '|') {
          buf.write('|');
        } else {
          buf.write(r'\');
          buf.write(ch);
        }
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

  bool _tryDefinition() {
    var consumed = false;
    while (i < lines.length) {
      final head = _matchDefinitionHead(i);
      if (head == null) return consumed;
      final label = _normalizeLabel(head.$1);
      if (label.isEmpty) return consumed;
      var text = head.$2;
      var extra = head.$3; // 标签跨行已经消费的行数
      (String, String?)? parsed;
      // 目标、标题都可能另起一行；最多向下看 8 行
      for (var attempt = 0; attempt < 9; attempt++) {
        parsed = _parseDefinitionTarget(text);
        if (parsed != null) {
          if (parsed.$2 == null && _looksLikeTitleLine(i + extra + 1)) {
            extra++;
            text = '$text\n${lines[i + extra].trim()}';
            continue;
          }
          break;
        }
        if (i + extra + 1 >= lines.length) return consumed;
        if (_isBlank(lines[i + extra + 1])) return consumed;
        extra++;
        text = '$text\n${lines[i + extra].trim()}';
      }
      if (parsed == null) return consumed;
      refs.putIfAbsent(
        label,
        () => MdLinkRef(parsed!.$1, title: parsed.$2),
      );
      i += extra + 1;
      consumed = true;
    }
    return consumed;
  }

  /// 匹配引用定义的开头：`[label]: rest`，标签允许跨行（不含空行）
  (String, String, int)? _matchDefinitionHead(int at) {
    final single = _defRe.firstMatch(lines[at]);
    if (single != null) {
      return (single.group(1)!, single.group(2) ?? '', 0);
    }
    if (!lines[at].trimLeft().startsWith('[')) return null;
    final buf = StringBuffer();
    for (var k = at; k < lines.length && k < at + 4; k++) {
      if (k > at && _isBlank(lines[k])) return null;
      buf.write(k == at ? lines[k] : '\n${lines[k]}');
      final text = buf.toString();
      final idx = text.indexOf(']:');
      if (idx < 0) continue;
      final open = text.indexOf('[');
      if (open < 0) return null;
      final label = text.substring(open + 1, idx);
      // 标签内不能有未转义的方括号
      if (RegExp(r'(?<!\\)[\[\]]').hasMatch(label)) return null;
      return (label, text.substring(idx + 2).trim(), k - at);
    }
    return null;
  }

  bool _looksLikeTitleLine(int idx) {
    if (idx >= lines.length) return false;
    final t = lines[idx].trim();
    if (t.length < 2) return false;
    final open = t[0];
    final close = open == '(' ? ')' : open;
    if (open != '"' && open != "'" && open != '(') return false;
    return t.endsWith(close);
  }

  /// 解析引用定义的「目标 + 可选标题」，必须整段消费完
  (String, String?)? _parseDefinitionTarget(String text) {
    var pos = 0;
    void skipSpace() {
      while (pos < text.length &&
          (text[pos] == ' ' || text[pos] == '\t' || text[pos] == '\n')) {
        pos++;
      }
    }

    skipSpace();
    if (pos >= text.length) return null;
    String dest;
    if (text[pos] == '<') {
      final close = text.indexOf('>', pos + 1);
      if (close < 0) return null;
      dest = text.substring(pos + 1, close);
      pos = close + 1;
    } else {
      final buf = StringBuffer();
      var depth = 0;
      while (pos < text.length) {
        final ch = text[pos];
        if (ch == r'\' && pos + 1 < text.length) {
          buf.write(text[pos + 1]);
          pos += 2;
          continue;
        }
        if (ch == '(') {
          depth++;
        } else if (ch == ')') {
          if (depth == 0) break;
          depth--;
        } else if (ch == ' ' || ch == '\t' || ch == '\n') {
          break;
        }
        buf.write(ch);
        pos++;
      }
      dest = buf.toString();
      if (dest.isEmpty) return null;
    }
    final destEnd = pos;
    skipSpace();
    if (pos >= text.length) return (dest, null);
    // 标题与目标之间必须有空白
    if (pos == destEnd) return null;
    final open = text[pos];
    if (open != '"' && open != "'" && open != '(') return null;
    final closeChar = open == '(' ? ')' : open;
    var titleEnd = -1;
    for (var k = pos + 1; k < text.length; k++) {
      if (text[k] == r'\') {
        k++;
        continue;
      }
      if (text[k] == closeChar) {
        titleEnd = k;
        break;
      }
    }
    if (titleEnd < 0) return null;
    final title = text.substring(pos + 1, titleEnd);
    pos = titleEnd + 1;
    skipSpace();
    if (pos != text.length) return null;
    return (dest, title);
  }

  MdBlock? _parseParagraph() {
    final collected = <String>[];
    while (i < lines.length) {
      final line = lines[i];
      if (_isBlank(line)) break;
      if (collected.isEmpty) {
        // 链接引用定义可以出现在段落开头，本身不产生块
        if (_tryDefinition()) continue;
        collected.add(line.trimRight());
        i++;
        continue;
      }
      final setext = _setextRe.firstMatch(line);
      if (setext != null) {
        final level = setext.group(1)!.startsWith('=') ? 1 : 2;
        i++;
        return MdHeading(level, collected.join('\n').trim());
      }
      // 表头 + 分隔行：把已收集的一行当作表头
      if (collected.length == 1 &&
          _tableSepRe.hasMatch(line) &&
          _hasUnescapedPipe(line)) {
        final header = _splitRow(collected.single);
        final sepCells = _splitRow(line);
        if (header.length == sepCells.length) {
          final aligns = <MdAlign>[];
          for (final cell in sepCells) {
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
          while (i < lines.length) {
            final row = lines[i];
            if (_isBlank(row) || _startsOtherBlock(row)) break;
            final cells = _splitRow(row);
            rows.add([
              for (var c = 0; c < header.length; c++)
                c < cells.length ? cells[c] : '',
            ]);
            i++;
          }
          while (aligns.length < header.length) {
            aligns.add(MdAlign.none);
          }
          return MdTable(header, rows, aligns);
        }
      }
      if (_interruptsParagraph(line)) break;
      collected.add(line.trimRight());
      i++;
    }
    if (collected.isEmpty) return null;
    return MdParagraph(collected.join('\n'));
  }

  /// 表格数据行之后遇到这些块级结构就结束表格
  bool _startsOtherBlock(String line) =>
      _quoteRe.hasMatch(line) ||
      _ruleRe.hasMatch(line) ||
      _headingRe.hasMatch(line) ||
      _fenceRe.hasMatch(line) ||
      (_listRe.firstMatch(line) != null &&
          _validListItem(_listRe.firstMatch(line)!));

  bool _interruptsParagraph(String line) {
    if (_headingRe.hasMatch(line)) return true;
    if (_fenceRe.hasMatch(line)) return true;
    if (_ruleRe.hasMatch(line)) return true;
    if (_quoteRe.hasMatch(line)) return true;
    final list = _listRe.firstMatch(line);
    if (list != null && _validListItem(list)) {
      // 空的列表项不能打断段落
      if ((list.group(4) ?? '').trim().isEmpty) return false;
      final markup = list.group(2)!;
      if (!RegExp(r'^\d').hasMatch(markup)) return true;
      // 有序列表只有从 1 开始才能打断段落
      return int.tryParse(markup.replaceAll(RegExp(r'[.)]$'), '')) == 1;
    }
    return false;
  }
}

String _normalizeLabel(String label) => label
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ')
    .toLowerCase()
    // Unicode case folding：ß/ẞ 折叠为 ss（CommonMark 的标签比较规则）
    .replaceAll('ß', 'ss');

/// ---------------- 行内解析 ----------------

const String _asciiPunctuation = r'''!"#$%&'()*+,-./:;<=>?@[\]^_`{|}~''';

bool _isAsciiPunct(String ch) => _asciiPunctuation.contains(ch);

final RegExp _unicodePunctRe = RegExp(r'[\p{P}\p{S}]', unicode: true);
final RegExp _unicodeSpaceRe = RegExp(r'\s', unicode: true);

bool _isUnicodeWhitespace(int? rune) {
  if (rune == null) return true;
  return _unicodeSpaceRe.hasMatch(String.fromCharCode(rune));
}

bool _isUnicodePunct(int? rune) {
  if (rune == null) return false;
  return _unicodePunctRe.hasMatch(String.fromCharCode(rune));
}

/// 解析单个实体，返回 (解码文本, 结束位置)；不是实体返回 null
(String, int)? _decodeEntity(String src, int at) {
  final semi = src.indexOf(';', at + 1);
  if (semi < 0 || semi - at > 32) return null;
  final body = src.substring(at + 1, semi);
  if (body.startsWith('#x') || body.startsWith('#X')) {
    final v = int.tryParse(body.substring(2), radix: 16);
    if (v == null || v > 0x10FFFF) return null;
    return (_fromCodePoint(v), semi + 1);
  }
  if (body.startsWith('#')) {
    final v = int.tryParse(body.substring(1));
    if (v == null || v > 0x10FFFF) return null;
    return (_fromCodePoint(v), semi + 1);
  }
  final named = kHtmlEntities[body];
  if (named == null) return null;
  return (named, semi + 1);
}

String _fromCodePoint(int v) {
  if (v <= 0 || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) {
    return '\uFFFD';
  }
  return String.fromCharCode(v);
}

class _InlineParser {
  _InlineParser(this.src, this.refs, {this.allowLinks = true});

  final String src;
  final Map<String, MdLinkRef> refs;
  final bool allowLinks;
  int i = 0;

  List<MdInline> parse() {
    final nodes = _scan();
    _processEmphasis(nodes);
    return _flatten(nodes);
  }

  // ---------- 扫描 ----------

  _Chain _scan() {
    final chain = _Chain();
    final text = StringBuffer();
    void flush() {
      if (text.isEmpty) return;
      chain.add(_TextNode(text.toString()));
      text.clear();
    }

    while (i < src.length) {
      final ch = src[i];
      if (ch == r'\') {
        if (i + 1 >= src.length) {
          text.write(ch);
          i++;
          continue;
        }
        final next = src[i + 1];
        if (next == '\n') {
          flush();
          chain.add(_LeafNode(const MdBreak(hard: true)));
          i += 2;
          continue;
        }
        if (_isAsciiPunct(next)) {
          text.write(next);
          i += 2;
          continue;
        }
        text.write(ch);
        i++;
        continue;
      }
      if (ch == '\n') {
        var hard = false;
        flush();
        // 行尾两个以上空格 → 硬换行
        final last = chain.tail;
        if (last is _TextNode) {
          final trimmed = last.text.replaceFirst(RegExp(r' +$'), '');
          hard = last.text.length - trimmed.length >= 2;
          last.text = trimmed;
          if (last.text.isEmpty) chain.remove(last);
        }
        chain.add(_LeafNode(MdBreak(hard: hard)));
        i++;
        continue;
      }
      if (ch == '`') {
        final run = _runLength(i, '`');
        final close = _findCodeClose(i + run, run);
        if (close >= 0) {
          flush();
          chain.add(_LeafNode(MdCodeInline(_codeSpan(src.substring(i + run, close)))));
          i = close + run;
          continue;
        }
        text.write(src.substring(i, i + run));
        i += run;
        continue;
      }
      if (ch == '*' || ch == '_' || ch == '~') {
        final run = _runLength(i, ch);
        final prev = _runeBefore(src, i);
        final next = _runeAfterRun(src, i + run);
        final prevWs = _isUnicodeWhitespace(prev);
        final nextWs = _isUnicodeWhitespace(next);
        final prevPunct = _isUnicodePunct(prev);
        final nextPunct = _isUnicodePunct(next);
        final leftFlanking =
            !nextWs && (!nextPunct || prevWs || prevPunct);
        final rightFlanking =
            !prevWs && (!prevPunct || nextWs || nextPunct);
        bool canOpen;
        bool canClose;
        if (ch == '_') {
          canOpen = leftFlanking && (!rightFlanking || prevPunct);
          canClose = rightFlanking && (!leftFlanking || nextPunct);
        } else if (ch == '~') {
          // GFM：两个波浪线；单个按字面处理
          canOpen = run >= 2 && leftFlanking;
          canClose = run >= 2 && rightFlanking;
        } else {
          canOpen = leftFlanking;
          canClose = rightFlanking;
        }
        flush();
        chain.add(_DelimNode(ch, run, canOpen: canOpen, canClose: canClose));
        i += run;
        continue;
      }
      if (ch == '=' && i + 1 < src.length && src[i + 1] == '=') {
        final close = _findUnescaped('==', i + 2);
        if (close > i + 2) {
          flush();
          chain.add(
            _LeafNode(
              MdMark(
                _InlineParser(src.substring(i + 2, close), refs,
                        allowLinks: allowLinks)
                    .parse(),
              ),
            ),
          );
          i = close + 2;
          continue;
        }
      }
      if (ch == '&') {
        final entity = _decodeEntity(src, i);
        if (entity != null) {
          text.write(entity.$1);
          i = entity.$2;
          continue;
        }
      }
      if (ch == '!' && i + 1 < src.length && src[i + 1] == '[') {
        final image = _tryImage();
        if (image != null) {
          flush();
          chain.add(_LeafNode(image));
          continue;
        }
      }
      if (ch == '[' && allowLinks) {
        final link = _tryLink();
        if (link != null) {
          flush();
          chain.add(_LeafNode(link));
          continue;
        }
      }
      if (ch == '<' && src.startsWith('<!--', i)) {
        final end = src.indexOf('-->', i + 4);
        if (end >= 0) {
          i = end + 3;
          continue;
        }
      }
      if (ch == '<') {
        final auto = _tryAutolink();
        if (auto != null) {
          flush();
          chain.add(_LeafNode(auto));
          continue;
        }
      }
      if (allowLinks && _canStartBareAutolink(i)) {
        final auto = _tryBareAutolink();
        if (auto != null) {
          flush();
          chain.add(_LeafNode(auto));
          continue;
        }
      }
      text.write(ch);
      i++;
    }
    flush();
    return chain;
  }

  String _codeSpan(String raw) {
    var content = raw.replaceAll('\n', ' ');
    if (content.length >= 2 &&
        content.startsWith(' ') &&
        content.endsWith(' ') &&
        content.trim().isNotEmpty) {
      content = content.substring(1, content.length - 1);
    }
    return content;
  }

  int _runLength(int start, String ch) {
    var n = 0;
    while (start + n < src.length && src[start + n] == ch) {
      n++;
    }
    return n;
  }

  /// 找到与 [run] 长度完全相同的反引号串（CommonMark 要求等长）
  int _findCodeClose(int from, int run) {
    var k = from;
    while (k < src.length) {
      if (src[k] != '`') {
        k++;
        continue;
      }
      var n = 0;
      while (k + n < src.length && src[k + n] == '`') {
        n++;
      }
      if (n == run) return k;
      k += n;
    }
    return -1;
  }

  int _findUnescaped(String needle, int from) {
    var idx = src.indexOf(needle, from);
    while (idx >= 0) {
      var backslashes = 0;
      var k = idx - 1;
      while (k >= 0 && src[k] == r'\') {
        backslashes++;
        k--;
      }
      if (backslashes.isEven) return idx;
      idx = src.indexOf(needle, idx + needle.length);
    }
    return -1;
  }

  int? _runeBefore(String s, int index) {
    if (index <= 0) return null;
    final runes = s.substring(0, index).runes.toList();
    return runes.isEmpty ? null : runes.last;
  }

  int? _runeAfterRun(String s, int index) {
    if (index >= s.length) return null;
    return s.runes.elementAt(s.substring(0, index).runes.length);
  }

  // ---------- 链接与图片 ----------

  int _findClosingBracket(int open) {
    var depth = 0;
    var k = open;
    while (k < src.length) {
      final ch = src[k];
      if (ch == r'\') {
        k += 2;
        continue;
      }
      if (ch == '`') {
        final run = _runLength(k, '`');
        final close = _findCodeClose(k + run, run);
        k = close >= 0 ? close + run : k + run;
        continue;
      }
      if (ch == '[') {
        depth++;
      } else if (ch == ']') {
        depth--;
        if (depth == 0) return k;
      }
      k++;
    }
    return -1;
  }

  MdInline? _tryLink() {
    final open = i;
    final close = _findClosingBracket(open);
    if (close < 0) return null;
    final labelRaw = src.substring(open + 1, close);
    var after = close + 1;

    // 链接文字里不能再嵌套链接（最内层优先）
    List<MdInline>? labelNodes;
    var labelHasLink = false;
    List<MdInline> label() {
      if (labelNodes != null) return labelNodes!;
      final parsed = _InlineParser(labelRaw, refs).parse();
      labelHasLink = _containsLink(parsed);
      return labelNodes = parsed;
    }

    // 行内链接 [text](dest "title")
    if (after < src.length && src[after] == '(') {
      final parsed = _parseInlineDest(after + 1);
      if (parsed != null) {
        final nodes = label();
        if (labelHasLink) return null;
        i = parsed.$3;
        return MdLink(
          parsed.$1,
          nodes,
          title: parsed.$2,
        );
      }
    }

    // 引用式链接 [text][label] / [text][] / [text]
    String? refLabel;
    var end = after;
    if (after < src.length && src[after] == '[') {
      final refClose = _findClosingBracket(after);
      if (refClose > 0) {
        final inside = src.substring(after + 1, refClose);
        refLabel = inside.isEmpty ? labelRaw : inside;
        end = refClose + 1;
        final ref = refs[_normalizeLabel(refLabel)];
        if (ref != null) {
          final nodes = label();
          if (labelHasLink) return null;
          i = end;
          return MdLink(
            ref.destination,
            nodes,
            title: ref.title,
          );
        }
        return null;
      }
    }
    final ref = refs[_normalizeLabel(labelRaw)];
    if (ref != null) {
      final nodes = label();
      if (labelHasLink) return null;
      i = after;
      return MdLink(
        ref.destination,
        nodes,
        title: ref.title,
      );
    }
    return null;
  }

  MdInline? _tryImage() {
    final open = i + 1; // '[' 的位置
    final close = _findClosingBracket(open);
    if (close < 0) return null;
    final altRaw = src.substring(open + 1, close);
    var after = close + 1;
    if (after < src.length && src[after] == '(') {
      final parsed = _parseInlineDest(after + 1);
      if (parsed != null) {
        i = parsed.$3;
        return MdImage(parsed.$1, _altText(altRaw), title: parsed.$2);
      }
    }
    if (after < src.length && src[after] == '[') {
      final refClose = _findClosingBracket(after);
      if (refClose > 0) {
        final inside = src.substring(after + 1, refClose);
        final ref = refs[_normalizeLabel(inside.isEmpty ? altRaw : inside)];
        if (ref != null) {
          i = refClose + 1;
          return MdImage(ref.destination, _altText(altRaw), title: ref.title);
        }
      }
    }
    final ref = refs[_normalizeLabel(altRaw)];
    if (ref != null) {
      i = after;
      return MdImage(ref.destination, _altText(altRaw), title: ref.title);
    }
    return null;
  }

  String _altText(String raw) {
    final plain = MdDocument(
      [MdParagraph(raw)],
      refs,
    ).plainText.replaceAll('\n', ' ');
    return plain;
  }

  (String, String?, int)? _parseInlineDest(int start) {
    var pos = start;
    while (pos < src.length && (src[pos] == ' ' || src[pos] == '\t')) {
      pos++;
    }
    if (pos >= src.length) return null;
    String dest;
    if (src[pos] == '<') {
      var close = -1;
      for (var k = pos + 1; k < src.length; k++) {
        if (src[k] == r'\') {
          k++;
          continue;
        }
        if (src[k] == '>') {
          close = k;
          break;
        }
      }
      if (close < 0) return null;
      dest = src.substring(pos + 1, close);
      if (dest.contains('\n')) return null;
      pos = close + 1;
    } else {
      final buf = StringBuffer();
      var depth = 0;
      while (pos < src.length) {
        final ch = src[pos];
        if (ch == r'\' && pos + 1 < src.length) {
          buf.write(src[pos + 1]);
          pos += 2;
          continue;
        }
        if (ch == '(') {
          depth++;
        } else if (ch == ')') {
          if (depth == 0) break;
          depth--;
        } else if (ch == ' ' || ch == '\t' || ch == '\n') {
          break;
        }
        buf.write(ch);
        pos++;
      }
      dest = buf.toString();
    }
    var titlePos = pos;
    var sawSpace = false;
    while (titlePos < src.length &&
        (src[titlePos] == ' ' || src[titlePos] == '\t' || src[titlePos] == '\n')) {
      sawSpace = true;
      titlePos++;
    }
    String? title;
    int endPos;
    if (sawSpace &&
        titlePos < src.length &&
        (src[titlePos] == '"' ||
            src[titlePos] == "'" ||
            src[titlePos] == '(')) {
      final open = src[titlePos];
      final closeChar = open == '(' ? ')' : open;
      var close = -1;
      for (var k = titlePos + 1; k < src.length; k++) {
        if (src[k] == r'\') {
          k++;
          continue;
        }
        if (src[k] == closeChar) {
          close = k;
          break;
        }
      }
      if (close < 0) return null;
      title = src.substring(titlePos + 1, close);
      titlePos = close + 1;
      while (titlePos < src.length &&
          (src[titlePos] == ' ' || src[titlePos] == '\t')) {
        titlePos++;
      }
      if (titlePos >= src.length || src[titlePos] != ')') return null;
      endPos = titlePos + 1;
    } else {
      if (pos >= src.length || src[pos] != ')') return null;
      endPos = pos + 1;
    }
    return (dest, title, endPos);
  }

  // ---------- 自动链接 ----------

  MdInline? _tryAutolink() {
    final close = src.indexOf('>', i + 1);
    if (close < 0) return null;
    final inner = src.substring(i + 1, close);
    if (RegExp(r'^[A-Za-z][A-Za-z0-9+.\-]{1,31}:[^\s<>]*$').hasMatch(inner)) {
      i = close + 1;
      return MdLink(inner, [MdText(inner)]);
    }
    if (RegExp(
      r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~\-]+@[A-Za-z0-9]([A-Za-z0-9\-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9\-]{0,61}[A-Za-z0-9])?)+$",
    ).hasMatch(inner)) {
      i = close + 1;
      return MdLink('mailto:$inner', [MdText(inner)]);
    }
    return null;
  }

  bool _canStartBareAutolink(int at) {
    if (at > 0) {
      final prev = src[at - 1];
      if (!(prev == ' ' ||
          prev == '\t' ||
          prev == '\n' ||
          prev == '*' ||
          prev == '_' ||
          prev == '~' ||
          prev == '(')) {
        return false;
      }
    }
    final rest = src.substring(at);
    return rest.startsWith('www.') ||
        rest.startsWith('http://') ||
        rest.startsWith('https://') ||
        RegExp(r'^[A-Za-z0-9._+\-]+@').hasMatch(rest);
  }

  MdInline? _tryBareAutolink() {
    final rest = src.substring(i);
    if (rest.startsWith('www.')) {
      final m = RegExp(
        r'^www\.[A-Za-z0-9_\-]+(\.[A-Za-z0-9_\-]+)+[^\s<]*',
      ).firstMatch(rest);
      if (m == null) return null;
      final url = _trimAutolink(m.group(0)!);
      if (url.length <= 4) return null;
      i += url.length;
      return MdLink('http://$url', [MdText(url)]);
    }
    if (rest.startsWith('http://') || rest.startsWith('https://')) {
      final m = RegExp(r'^https?://[^\s<]+').firstMatch(rest);
      if (m == null) return null;
      final url = _trimAutolink(m.group(0)!);
      i += url.length;
      return MdLink(url, [MdText(url)]);
    }
    final mail = RegExp(
      r"^[A-Za-z0-9._+\-]+@[A-Za-z0-9]([A-Za-z0-9\-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9\-]{0,61}[A-Za-z0-9])?)+",
    ).firstMatch(rest);
    if (mail != null) {
      final address = mail.group(0)!;
      i += address.length;
      return MdLink('mailto:$address', [MdText(address)]);
    }
    return null;
  }

  String _trimAutolink(String raw) {
    var url = raw;
    // 尾随标点不属于链接
    while (url.isNotEmpty &&
        '?!.,:*_~'.contains(url[url.length - 1])) {
      url = url.substring(0, url.length - 1);
    }
    // 括号平衡：多余的右括号归还给正文
    var open = 0;
    var close = 0;
    for (final ch in url.split('')) {
      if (ch == '(') open++;
      if (ch == ')') close++;
    }
    while (url.endsWith(')') && close > open) {
      url = url.substring(0, url.length - 1);
      close--;
    }
    return url;
  }
}

// ---------------- 强调处理（分隔符算法） ----------------

abstract class _Node {
  _Node? prev;
  _Node? next;
}

class _TextNode extends _Node {
  _TextNode(this.text);
  String text;
}

class _LeafNode extends _Node {
  _LeafNode(this.value);
  final MdInline value;
}

class _DelimNode extends _Node {
  _DelimNode(this.ch, this.count, {required this.canOpen, required this.canClose});
  final String ch;
  int count;
  final bool canOpen;
  final bool canClose;
}

class _Chain {
  _Node? head;
  _Node? tail;

  void add(_Node node) {
    node.prev = tail;
    node.next = null;
    if (tail != null) {
      tail!.next = node;
    } else {
      head = node;
    }
    tail = node;
  }

  void insertAfter(_Node where, _Node node) {
    node.prev = where;
    node.next = where.next;
    if (where.next != null) {
      where.next!.prev = node;
    } else {
      tail = node;
    }
    where.next = node;
  }

  void remove(_Node node) {
    if (node.prev != null) {
      node.prev!.next = node.next;
    } else {
      head = node.next;
    }
    if (node.next != null) {
      node.next!.prev = node.prev;
    } else {
      tail = node.prev;
    }
    node.prev = null;
    node.next = null;
  }
}

void _processEmphasis(_Chain chain) {
  // 收集分隔符（保持出现顺序）
  final delims = <_DelimNode>[];
  for (var n = chain.head; n != null; n = n.next) {
    if (n is _DelimNode) delims.add(n);
  }
  final removed = <_DelimNode>{};

  bool ruleOfThree(_DelimNode o, _DelimNode c) {
    if (!(o.canClose || c.canOpen)) return true;
    if ((o.count + c.count) % 3 != 0) return true;
    return o.count % 3 == 0 && c.count % 3 == 0;
  }

  for (var ci = 0; ci < delims.length; ci++) {
    final closer = delims[ci];
    if (!closer.canClose || removed.contains(closer) || closer.count <= 0) {
      continue;
    }
    var matched = false;
    for (var oi = ci - 1; oi >= 0; oi--) {
      final opener = delims[oi];
      if (removed.contains(opener) || opener.count <= 0) continue;
      if (opener.ch != closer.ch || !opener.canOpen) continue;
      if (closer.ch == '~') {
        if (opener.count < 2 || closer.count < 2) continue;
      } else if (!ruleOfThree(opener, closer)) {
        continue;
      }
      var use = 1;
      if (closer.ch == '~') {
        use = 2;
      } else if (opener.count >= 2 && closer.count >= 2) {
        use = 2;
      }

      // 中间节点（含未匹配分隔符）移入包装节点
      final inner = <MdInline>[];
      var node = opener.next;
      final stop = closer;
      while (node != null && !identical(node, stop)) {
        final next = node.next;
        if (node is _TextNode) {
          if (node.text.isNotEmpty) inner.add(MdText(node.text));
        } else if (node is _LeafNode) {
          inner.add(node.value);
        } else if (node is _DelimNode) {
          inner.add(MdText(node.ch * node.count));
          removed.add(node);
        }
        chain.remove(node);
        node = next;
      }
      // 中间的分隔符不再参与匹配
      for (var k = oi + 1; k < ci; k++) {
        removed.add(delims[k]);
      }

      final wrapped = switch (closer.ch) {
        '~' => MdStrike(inner),
        _ => use == 2 ? MdStrong(inner) : MdEm(inner),
      };
      chain.insertAfter(opener, _LeafNode(wrapped));

      opener.count -= use;
      closer.count -= use;
      if (opener.count <= 0) {
        chain.remove(opener);
        removed.add(opener);
      }
      if (closer.count <= 0) {
        chain.remove(closer);
        removed.add(closer);
      }
      matched = true;
      break;
    }
    if (matched) {
      ci--; // 同一个 closer 可能还能匹配更早的 opener
    }
  }
}

List<MdInline> _flatten(_Chain chain) {
  final out = <MdInline>[];
  void add(MdInline node) {
    if (node is MdText) {
      if (node.text.isEmpty) return;
      if (out.isNotEmpty && out.last is MdText) {
        final prev = out.removeLast() as MdText;
        out.add(MdText(prev.text + node.text));
        return;
      }
    }
    out.add(node);
  }

  for (var n = chain.head; n != null; n = n.next) {
    if (n is _TextNode) {
      add(MdText(n.text));
    } else if (n is _LeafNode) {
      add(n.value);
    } else if (n is _DelimNode) {
      if (n.count > 0) add(MdText(n.ch * n.count));
    }
  }
  return out;
}
