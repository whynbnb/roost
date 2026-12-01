/// Markdown 渲染：把 [MdDocument] 转成 Flutter 控件与 TextSpan。
///
/// 性能要点：
/// - 解析结果由 [Markdown.parse] 缓存，同一段文本重复构建只解析一次；
/// - 行内节点直接映射成 TextSpan，段落/标题走单个 Text.rich，
///   避免为每一小段文字创建控件；
/// - 链接手势识别器按 URL 复用，控件销毁时统一释放。
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/url_open.dart';
import 'markdown.dart';

class MarkdownView extends StatefulWidget {
  const MarkdownView({
    super.key,
    required this.data,
    this.style,
    this.compact = false,
    this.highlight,
    this.textAlign = TextAlign.start,
    this.onLinkTap,
  });

  /// Markdown 源文本
  final String data;

  /// 正文基础样式（标题在此基础上放大）
  final TextStyle? style;

  /// 卡片摘要模式：更紧的段间距、更小的标题
  final bool compact;

  /// 搜索关键词：命中处加粗并着色
  final String? highlight;

  final TextAlign textAlign;

  /// 自定义链接点击；为空时尝试打开系统浏览器，失败则复制链接
  final ValueChanged<String>? onLinkTap;

  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends State<MarkdownView> {
  final Map<String, TapGestureRecognizer> _recognizers = {};

  @override
  void dispose() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    super.dispose();
  }

  void _handleLink(String url) {
    final custom = widget.onLinkTap;
    if (custom != null) {
      custom(url);
      return;
    }
    openExternalUrl(url).then((ok) async {
      if (ok) return;
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('已复制链接：$url')),
      );
    });
  }

  TapGestureRecognizer _recognizerFor(String url) {
    final existing = _recognizers[url];
    if (existing != null) return existing;
    final r = TapGestureRecognizer()..onTap = () => _handleLink(url);
    _recognizers[url] = r;
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final doc = Markdown.parse(widget.data);
    if (doc.isEmpty) {
      // 空白内容也占位，避免卡片高度跳动
      return Text('', style: _baseStyle(context));
    }
    final builder = _RenderContext(
      context: context,
      base: _baseStyle(context),
      compact: widget.compact,
      highlight: (widget.highlight ?? '').trim(),
      refs: doc.refs,
      recognizer: _recognizerFor,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: builder.blocks(doc.blocks),
    );
  }

  TextStyle _baseStyle(BuildContext context) {
    return widget.style ??
        Theme.of(context).textTheme.bodyLarge ??
        const TextStyle(fontSize: 16, height: 1.5);
  }
}

/// 单段行内 Markdown（用于需要自行控制布局的场景）
class MarkdownInlineText extends StatefulWidget {
  const MarkdownInlineText(
    this.data, {
    super.key,
    this.style,
    this.highlight,
    this.onLinkTap,
  });

  final String data;
  final TextStyle? style;
  final String? highlight;
  final ValueChanged<String>? onLinkTap;

  @override
  State<MarkdownInlineText> createState() => _MarkdownInlineTextState();
}

class _MarkdownInlineTextState extends State<MarkdownInlineText> {
  final Map<String, TapGestureRecognizer> _recognizers = {};

  @override
  void dispose() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer _recognizerFor(String url) {
    final existing = _recognizers[url];
    if (existing != null) return existing;
    final r = TapGestureRecognizer()
      ..onTap = () {
        final custom = widget.onLinkTap;
        if (custom != null) {
          custom(url);
        } else {
          openExternalUrl(url);
        }
      };
    _recognizers[url] = r;
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.style ??
        Theme.of(context).textTheme.bodyLarge ??
        const TextStyle(fontSize: 16, height: 1.5);
    final rc = _RenderContext(
      context: context,
      base: base,
      compact: false,
      highlight: (widget.highlight ?? '').trim(),
      refs: const {},
      recognizer: _recognizerFor,
    );
    return Text.rich(
      TextSpan(children: rc.inline(Markdown.parseInline(widget.data), base)),
      style: base,
    );
  }
}

/// 渲染上下文：统一处理样式、关键词高亮与链接识别器
class _RenderContext {
  _RenderContext({
    required this.context,
    required this.base,
    required this.compact,
    required this.highlight,
    required this.refs,
    required this.recognizer,
    double? gap,
  }) : gap = gap ?? (compact ? 4 : 10);

  final BuildContext context;
  final TextStyle base;
  final bool compact;
  final String highlight;
  final Map<String, MdLinkRef> refs;
  final TapGestureRecognizer Function(String url) recognizer;
  final double gap;

  ColorScheme get scheme => Theme.of(context).colorScheme;

  double get _bodySize => base.fontSize ?? 16;

  // ---------------- 块级 ----------------

  List<Widget> blocks(List<MdBlock> items) {
    final out = <Widget>[];
    for (final b in items) {
      final w = block(b);
      if (w == null) continue;
      if (out.isNotEmpty) out.add(SizedBox(height: gap));
      out.add(w);
    }
    return out;
  }

  Widget? block(MdBlock b) {
    switch (b) {
      case MdParagraph(:final text):
        return paragraph(text, base);
      case MdHeading(:final level, :final text):
        return heading(level, text);
      case MdCodeBlock(:final code, :final lang):
        return codeBlock(code, lang);
      case MdQuote(:final children):
        return quote(children);
      case MdTable(:final header, :final rows, :final aligns):
        return table(header, rows, aligns);
      case MdListBlock():
        return list(b);
      case MdRule():
        return Container(
          height: 1,
          margin: EdgeInsets.symmetric(vertical: compact ? 2 : 6),
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        );
    }
  }

  Widget paragraph(String text, TextStyle style) {
    return Text.rich(
      TextSpan(children: inline(Markdown.parseInline(text, refs: refs), style)),
      style: style,
    );
  }

  Widget heading(int level, String text) {
    final scale = compact
        ? switch (level) {
            1 => 1.28,
            2 => 1.16,
            3 => 1.08,
            _ => 1.0,
          }
        : switch (level) {
            1 => 1.5,
            2 => 1.32,
            3 => 1.18,
            4 => 1.08,
            5 => 1.02,
            _ => 0.96,
          };
    final style = base.copyWith(
      fontSize: _bodySize * scale,
      fontWeight: FontWeight.w700,
      height: compact ? (base.height ?? 1.5) : 1.3,
      color: level <= 2 ? scheme.onSurface : scheme.onSurfaceVariant,
    );
    return Text.rich(
      TextSpan(children: inline(Markdown.parseInline(text, refs: refs), style)),
      style: style,
    );
  }

  Widget codeBlock(String code, String? lang) {
    final codeStyle = base.copyWith(
      fontFamily: 'Menlo',
      fontFamilyFallback: const ['Consolas', 'monospace'],
      fontSize: _bodySize * 0.9,
      height: 1.45,
      color: scheme.onSurface,
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lang != null && lang.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                lang,
                style: base.copyWith(
                  fontSize: _bodySize * 0.72,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Text(code, style: codeStyle),
        ],
      ),
    );
  }

  Widget quote(List<MdBlock> children) {
    final inner = _RenderContext(
      context: context,
      base: base.copyWith(color: scheme.onSurfaceVariant),
      compact: compact,
      highlight: highlight,
      refs: refs,
      recognizer: recognizer,
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(compact ? 8 : 12, compact ? 2 : 6, 0, compact ? 2 : 6),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: scheme.primary.withValues(alpha: 0.45),
            width: 3,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: inner.blocks(children),
      ),
    );
  }

  Widget table(List<String> header, List<List<String>> rows, List<MdAlign> aligns) {
    Widget cell(String text, {required bool head, MdAlign align = MdAlign.none}) {
      final style = base.copyWith(
        fontWeight: head ? FontWeight.w700 : null,
        fontSize: _bodySize * 0.94,
      );
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 10,
          vertical: compact ? 3 : 6,
        ),
        child: Text.rich(
          TextSpan(children: inline(Markdown.parseInline(text, refs: refs), style)),
          style: style,
          textAlign: switch (align) {
            MdAlign.center => TextAlign.center,
            MdAlign.right => TextAlign.right,
            _ => TextAlign.left,
          },
        ),
      );
    }

    final tableWidget = Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      border: TableBorder(
        horizontalInside:
            BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      children: [
        TableRow(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          ),
          children: [
            for (var c = 0; c < header.length; c++)
              cell(header[c], head: true, align: aligns[c % aligns.length]),
          ],
        ),
        for (final row in rows)
          TableRow(
            children: [
              for (var c = 0; c < header.length; c++)
                cell(
                  c < row.length ? row[c] : '',
                  head: false,
                  align: aligns[c % aligns.length],
                ),
            ],
          ),
      ],
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: tableWidget,
    );
  }

  Widget list(MdListBlock b) {
    final children = <Widget>[];
    var index = b.start;
    for (final item in b.items) {
      if (children.isNotEmpty) {
        children.add(SizedBox(height: compact ? 2 : 4));
      }
      final marker = b.ordered
          ? '${index++}.'
          : (item.checked == null ? '•' : '');
      final inner = _RenderContext(
        context: context,
        base: base,
        compact: compact,
        highlight: highlight,
        refs: refs,
        recognizer: recognizer,
        gap: b.tight
            ? (compact ? 2 : 3)
            : (compact ? 6 : 10),
      );
      children.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.checked != null)
              Padding(
                padding: EdgeInsets.only(
                  right: 6,
                  top: compact ? 1 : 2,
                ),
                child: Icon(
                  item.checked! ? Icons.check_box : Icons.check_box_outline_blank,
                  size: (_bodySize * (compact ? 0.9 : 1.05)).clamp(14, 22),
                  color: item.checked! ? scheme.primary : scheme.outline,
                ),
              )
            else
              SizedBox(
                width: compact ? 16 : 22,
                child: Text(marker, style: base),
              ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: inner.blocks(item.blocks),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  // ---------------- 行内 ----------------

  List<InlineSpan> inline(List<MdInline> nodes, TextStyle style) {
    final spans = <InlineSpan>[];
    for (final n in nodes) {
      inlineNode(n, style, spans);
    }
    return spans;
  }

  void inlineNode(MdInline n, TextStyle style, List<InlineSpan> spans) {
    switch (n) {
      case MdText(:final text):
        _text(text, style, spans);
      case MdBreak():
        spans.add(TextSpan(text: '\n', style: style));
      case MdCodeInline(:final code):
        spans.add(
          TextSpan(
            text: code,
            style: style.copyWith(
              fontFamily: 'Menlo',
              fontFamilyFallback: const ['Consolas', 'monospace'],
              fontSize: (style.fontSize ?? _bodySize) * 0.92,
              backgroundColor:
                  scheme.surfaceContainerHighest.withValues(alpha: 0.8),
            ),
          ),
        );
      case MdStrong(:final children):
        inline(
          children,
          style.copyWith(fontWeight: FontWeight.w700),
        ).forEach(spans.add);
      case MdEm(:final children):
        inline(children, style.copyWith(fontStyle: FontStyle.italic))
            .forEach(spans.add);
      case MdStrike(:final children):
        inline(children, style.copyWith(decoration: TextDecoration.lineThrough))
            .forEach(spans.add);
      case MdMark(:final children):
        inline(
          children,
          style.copyWith(
            backgroundColor: Colors.amber.withValues(alpha: 0.35),
            fontWeight: FontWeight.w600,
          ),
        ).forEach(spans.add);
      case MdLink(:final href, :final children):
        // 只允许常见安全协议，javascript:/data: 等按普通文本展示
        final safe = _isSafeUrl(href);
        final linkSpans = inline(
          children,
          safe
              ? style.copyWith(
                  color: scheme.primary,
                  decoration: TextDecoration.underline,
                  decorationColor: scheme.primary.withValues(alpha: 0.6),
                )
              : style,
        );
        if (safe) {
          final linkRecognizer = recognizer(href);
          for (var k = 0; k < linkSpans.length; k++) {
            final span = linkSpans[k];
            if (span is TextSpan) {
              linkSpans[k] = TextSpan(
                text: span.text,
                style: span.style,
                children: span.children,
                semanticsLabel: span.semanticsLabel,
                recognizer: linkRecognizer,
              );
            }
          }
        }
        spans.addAll(linkSpans);
      case MdImage(:final src, :final alt):
        spans.add(
          TextSpan(
            text: '🖼 ${alt.isEmpty ? src : alt}',
            style: style.copyWith(
              color: scheme.primary,
              fontStyle: FontStyle.italic,
            ),
          ),
        );
    }
  }

  static final RegExp _schemeRe = RegExp(r'^([a-z][a-z0-9+.\-]*):');

  bool _isSafeUrl(String href) {
    final m = _schemeRe.firstMatch(href.trim().toLowerCase());
    if (m == null) return true;
    return const {'http', 'https', 'mailto'}.contains(m.group(1));
  }

  void _text(String text, TextStyle style, List<InlineSpan> spans) {
    final kw = highlight;
    if (kw.isEmpty) {
      spans.add(TextSpan(text: text, style: style));
      return;
    }
    final lower = text.toLowerCase();
    final needle = kw.toLowerCase();
    var start = 0;
    while (start < text.length) {
      final idx = lower.indexOf(needle, start);
      if (idx < 0) {
        spans.add(TextSpan(text: text.substring(start), style: style));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx), style: style));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + needle.length),
          style: style.copyWith(
            fontWeight: FontWeight.w700,
            backgroundColor: scheme.primary.withValues(alpha: 0.18),
          ),
        ),
      );
      start = idx + needle.length;
    }
  }
}
