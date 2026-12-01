import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/export_formats.dart';

void main() {
  final data = {
    'exportedAt': '2026-12-01T10:00:00',
    'spaces': [
      {
        'meta': {'name': '默认'},
        'data': {
          'thoughts': [
            {
              'content': '第一行\n第二行',
              'day': '2026-12-01',
              'createdAt': 1764570000000,
              'locked': false,
              'starred': true,
              'pinnedAt': 1764570000000,
            },
            {
              'content': '秘密',
              'day': '2026-12-02',
              'createdAt': 1764656400000,
              'locked': true,
              'starred': false,
              'pinnedAt': null,
            },
          ],
          'tags': [],
          'links': [
            {'thought': 0, 'tag': '旅行'},
          ],
          'comments': [
            {'thought': 0, 'content': '不错'},
          ],
          'attachments': [
            {'thought': 0, 'name': '照片.jpg'},
          ],
        },
      },
    ],
  };

  test('Markdown 导出包含空间、标签、评论、附件并跳过私密正文', () {
    final md = buildMarkdownExport(Map<String, dynamic>.from(data));
    expect(md.contains('# 思栖 Roost 导出'), isTrue);
    expect(md.contains('## 默认'), isTrue);
    expect(md.contains('### 2026-12-01 ⭐📌'), isTrue);
    expect(md.contains('#旅行'), isTrue);
    expect(md.contains('💬 不错'), isTrue);
    expect(md.contains('📎 照片.jpg'), isTrue);
    expect(md.contains('[私密思绪，未导出正文]'), isTrue);
  });

  test('导入预览统计空间与内容数量', () {
    final summary = summarizeExport(Map<String, dynamic>.from(data));
    expect(summary['spaces'], 1);
    expect(summary['thoughts'], 2);
    expect(summary['comments'], 1);
    expect(summary['attachments'], 1);
  });

  test('CSV 导出字段转义与 BOM', () {
    final csv = csvWithBom(buildCsvExport(Map<String, dynamic>.from(data)));
    expect(csv.startsWith('\uFEFFspace,day,time'), isTrue);
    expect(csv.contains('"第一行 第二行"'), isTrue);
    expect(csv.contains('"旅行"'), isTrue);
    expect(csv.contains('"[私密思绪]"'), isTrue);
  });
}
