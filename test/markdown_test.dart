import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/markdown/markdown.dart';
import 'package:roost/markdown/markdown_view.dart';

void main() {
  setUp(Markdown.clearCache);

  group('块级解析', () {
    test('标题与段落', () {
      final doc = Markdown.parse('# 标题\n\n正文第一行\n正文第二行');
      expect(doc.blocks, hasLength(2));
      expect((doc.blocks[0] as MdHeading).level, 1);
      expect((doc.blocks[0] as MdHeading).text, '标题');
      expect((doc.blocks[1] as MdParagraph).text, '正文第一行\n正文第二行');
    });

    test('无序/有序/任务列表', () {
      final doc = Markdown.parse('- 一\n- 二\n\n1. 甲\n2. 乙\n\n- [ ] 待办\n- [x] 完成');
      final lists = doc.blocks.whereType<MdListBlock>().toList();
      expect(lists, hasLength(3));
      expect(lists[0].ordered, isFalse);
      expect(lists[0].items, hasLength(2));
      expect(lists[1].ordered, isTrue);
      expect(lists[1].start, 1);
      expect(lists[2].items[0].checked, isFalse);
      expect(lists[2].items[1].checked, isTrue);
    });

    test('围栏代码块保留内容与语言', () {
      final doc = Markdown.parse('```dart\nvoid main() {\n  print(1);\n}\n```');
      final code = doc.blocks.single as MdCodeBlock;
      expect(code.lang, 'dart');
      expect(code.code, 'void main() {\n  print(1);\n}');
    });

    test('引用与分隔线', () {
      final doc = Markdown.parse('> 引用一行\n> 引用二行\n\n---');
      expect(doc.blocks[0], isA<MdQuote>());
      final quote = doc.blocks[0] as MdQuote;
      expect((quote.children.single as MdParagraph).text, '引用一行\n引用二行');
      expect(doc.blocks[1], isA<MdRule>());
    });

    test('表格对齐与单元格', () {
      final doc = Markdown.parse('| 名称 | 数量 |\n| :--- | ---: |\n| 苹果 | 3 |');
      final table = doc.blocks.single as MdTable;
      expect(table.header, ['名称', '数量']);
      expect(table.rows, [
        ['苹果', '3'],
      ]);
      expect(table.aligns, [MdAlign.left, MdAlign.right]);
    });

    test('中文段落里的 # 不误判为标题', () {
      final doc = Markdown.parse('C# 很好用\n#标签不是标题');
      expect(doc.blocks, hasLength(1));
      expect(doc.blocks.single, isA<MdParagraph>());
    });
  });

  group('行内解析', () {
    test('粗体、斜体、粗斜体、删除线、高亮', () {
      final nodes = Markdown.parseInline('**粗** *斜* ***都*** ~~删~~ ==亮==');
      final types = nodes.whereType<Object>().map((n) => n.runtimeType).toList();
      expect(types.contains(MdStrong), isTrue);
      expect(types.contains(MdEm), isTrue);
      expect(types.contains(MdStrike), isTrue);
      expect(types.contains(MdMark), isTrue);
      // ***text*** → 强调里套粗体（CommonMark 的嵌套顺序）
      final em = nodes.whereType<MdEm>().last;
      expect(em.children.single, isA<MdStrong>());
    });

    test('行内代码与转义', () {
      final nodes = Markdown.parseInline(r'`a * b` 和 \*不斜\*');
      expect(nodes[0], isA<MdCodeInline>());
      expect((nodes[0] as MdCodeInline).code, 'a * b');
      expect(nodes.whereType<MdText>().map((t) => t.text).join(), contains('*不斜*'));
    });

    test('链接、图片、自动链接与裸链', () {
      final nodes = Markdown.parseInline(
        '[思栖](https://example.com) ![图](https://a.png) <https://b.com> https://c.com/x',
      );
      final links = nodes.whereType<MdLink>().toList();
      expect(links, hasLength(3));
      expect(links[0].href, 'https://example.com');
      expect(nodes.whereType<MdImage>().single.src, 'https://a.png');
      expect(links[1].href, 'https://b.com');
      expect(links[2].href, 'https://c.com/x');
    });

    test('蛇形命名不会被当成斜体', () {
      final nodes = Markdown.parseInline('some_snake_case_name');
      expect(nodes.single, isA<MdText>());
    });
  });

  group('CommonMark 对齐', () {
    test('Setext 标题与分隔线的优先级', () {
      final doc = Markdown.parse('标题\n=====\n\n二级\n---\n\n***');
      expect((doc.blocks[0] as MdHeading).level, 1);
      expect((doc.blocks[0] as MdHeading).text, '标题');
      expect((doc.blocks[1] as MdHeading).level, 2);
      expect(doc.blocks[2], isA<MdRule>());
    });

    test('缩进代码块', () {
      final doc = Markdown.parse('    code\n    more');
      final code = doc.blocks.single as MdCodeBlock;
      expect(code.code, 'code\nmore');
      expect(code.lang, isNull);
    });

    test('围栏代码块按等长或更长的围栏闭合', () {
      final doc = Markdown.parse('````\n```\ncode\n`````');
      final code = doc.blocks.single as MdCodeBlock;
      expect(code.code, '```\ncode');
    });

    test('代码块内容保留空格与语言', () {
      final doc = Markdown.parse('~~~dart\n  x\n~~~');
      final code = doc.blocks.single as MdCodeBlock;
      expect(code.lang, 'dart');
      expect(code.code, '  x');
    });

    test('行内代码的空白与多反引号', () {
      expect((Markdown.parseInline('` a `').single as MdCodeInline).code, 'a');
      expect((Markdown.parseInline('`  `').single as MdCodeInline).code, '  ');
      final multi = Markdown.parseInline('``a ` b``').single as MdCodeInline;
      expect(multi.code, 'a ` b');
    });

    test('硬换行：反斜杠与两个空格', () {
      for (final src in ['a\\\nb', 'a  \nb']) {
        final nodes = Markdown.parseInline(src);
        final br = nodes.whereType<MdBreak>().single;
        expect(br.hard, isTrue);
      }
    });

    test('命名/数字实体与非法实体', () {
      final nodes = Markdown.parseInline('&amp; &copy; &#65; &#x1F600; &#0; &#99999999;');
      final text = nodes.whereType<MdText>().map((t) => t.text).join();
      expect(text, contains('& © A 😀 \uFFFD'));
      expect(text, contains('&#99999999;'));
    });

    test('引用式链接：完整、折叠、简写与跨行定义', () {
      const src = '[foo][bar] [foo][] [foo]\n\n[bar]: /a\n'
          '[foo]: /b "标题"';
      final nodes = Markdown.parseInline(
        src.split('\n\n').first,
        refs: Markdown.parse(src).refs,
      );
      final links = nodes.whereType<MdLink>().toList();
      expect(links, hasLength(3));
      expect(links[0].href, '/a');
      expect(links[1].href, '/b');
      expect(links[2].href, '/b');
      expect(links[1].title, '标题');
      expect((Markdown.parse(src).blocks.first as MdParagraph).text,
          '[foo][bar] [foo][] [foo]');
    });

    test('跨行标签的引用定义', () {
      final doc = Markdown.parse('[Foo\n bar]: /url\n\n[Baz][foo bar]');
      expect(doc.refs['foo bar']?.destination, '/url');
    });

    test('链接目标里的括号与标题', () {
      final nodes = Markdown.parseInline('[x](https://e.com/a_(b) "t")');
      final link = nodes.single as MdLink;
      expect(link.href, 'https://e.com/a_(b)');
      expect(link.title, 't');
    });

    test('链接文字里不能再嵌套链接', () {
      final nodes = Markdown.parseInline('[foo [bar](/inner)](/outer)');
      final links = nodes.whereType<MdLink>();
      expect(links.single.href, '/inner');
    });

    test('强调的嵌套与行内下划线', () {
      final nodes = Markdown.parseInline('*a **b** c* foo_bar_baz');
      final em = nodes.first as MdEm;
      expect(em.children.whereType<MdStrong>(), hasLength(1));
      final text = nodes.whereType<MdText>().map((t) => t.text).join();
      expect(text, contains('foo_bar_baz'));
    });

    test('GFM 自动链接：www 与邮箱', () {
      final nodes = Markdown.parseInline('看 www.example.com 和 a@b.com');
      final links = nodes.whereType<MdLink>().toList();
      expect(links, hasLength(2));
      expect(links[0].href, 'http://www.example.com');
      expect(links[1].href, 'mailto:a@b.com');
    });

    test('表格单元格里的转义管道与行内语法', () {
      final doc = Markdown.parse(
        '| f\\|oo |\n| --- |\n| b `\\|` az |\n| b **\\|** im |',
      );
      final table = doc.blocks.single as MdTable;
      expect(table.header, ['f|oo']);
      expect(table.rows[0].single, 'b `|` az');
      expect(doc.plainText, contains('b | az'));
      expect(doc.plainText, contains('b | im'));
    });

    test('松散列表与紧凑列表', () {
      final tight = Markdown.parse('- a\n- b').blocks.single as MdListBlock;
      expect(tight.tight, isTrue);
      final loose = Markdown.parse('- a\n\n- b').blocks.single as MdListBlock;
      expect(loose.tight, isFalse);
      expect(loose.items, hasLength(2));
    });

    test('HTML 注释不可见但不执行 HTML', () {
      final doc = Markdown.parse('前 <!-- 注释 --> 后\n\n<!-- 块注释 -->\n\n正文');
      expect(doc.plainText, contains('前  后'));
      expect(doc.plainText, contains('正文'));
      expect(doc.plainText, isNot(contains('注释')));
    });

    test('空列表项不打断段落', () {
      final doc = Markdown.parse('foo\n*\n\nfoo\n1.');
      expect((doc.blocks.first as MdParagraph).text, 'foo\n*');
    });

    test('表格纯文本去掉单元格行内标记', () {
      final doc = Markdown.parse('| **A** | `B` |\n| --- | --- |\n| 1 | 2 |');
      expect(doc.plainText, contains('A B'));
    });
  });

  group('缓存与纯文本', () {
    test('同一段文本只解析一次', () {
      final a = Markdown.parse('# 缓存');
      final b = Markdown.parse('# 缓存');
      expect(identical(a, b), isTrue);
      expect(Markdown.cacheSize, 1);
    });

    test('缓存上限淘汰最早条目', () {
      for (var i = 0; i < 5; i++) {
        Markdown.parse('第 $i 条', cacheLimit: 3);
      }
      expect(Markdown.cacheSize <= 3, isTrue);
    });

    test('plainText 去掉标记', () {
      final doc = Markdown.parse('# 标题\n\n**粗体**与`代码`\n\n- 项目');
      expect(doc.plainText, contains('标题'));
      expect(doc.plainText, contains('粗体与代码'));
      expect(doc.plainText, isNot(contains('**')));
      expect(doc.plainText, isNot(contains('# ')));
    });
  });

  group('渲染', () {
    testWidgets('完整语法渲染不抛异常', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MarkdownView(
                data: '# 标题\n\n正文 **粗体** 和 `code`\n\n'
                    '- 列表\n- [x] 完成\n\n> 引用\n\n'
                    '```dart\nprint(1);\n```\n\n| A | B |\n| --- | --- |\n| 1 | 2 |\n\n---',
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('标题', findRichText: true), findsWidgets);
      expect(find.textContaining('print(1)', findRichText: true), findsOneWidget);
    });

    testWidgets('危险协议不注册点击，正常链接可点击', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MarkdownView(
              data: '[危险](javascript:alert(1)) [安全](https://example.com)',
            ),
          ),
        ),
      );
      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(MarkdownView),
          matching: find.byType(RichText),
        ).first,
      );
      final recognizers = <GestureRecognizer>[];
      void walk(InlineSpan span) {
        if (span is TextSpan) {
          if (span.recognizer != null) recognizers.add(span.recognizer!);
          for (final c in span.children ?? const <InlineSpan>[]) {
            walk(c);
          }
        }
      }

      walk(rich.text);
      expect(recognizers, hasLength(1));
    });

    testWidgets('关键词高亮命中粗体文本', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MarkdownView(data: '**思栖**很好用', highlight: '思栖'),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(MarkdownView),
          matching: find.byType(RichText),
        ).first,
      );
      final spans = <TextSpan>[];
      void walk(InlineSpan span) {
        if (span is TextSpan) {
          spans.add(span);
          for (final c in span.children ?? const <InlineSpan>[]) {
            walk(c);
          }
        }
      }

      walk(rich.text);
      expect(
        spans.any((s) =>
            s.text == '思栖' &&
            s.style?.backgroundColor != null),
        isTrue,
      );
    });
  });
}
