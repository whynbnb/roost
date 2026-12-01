import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/lunar_info.dart';

void main() {
  test('农历节日与节气标签', () {
    // 2026-02-17 春节（正月初一）
    final spring = lunarLabelFor(DateTime(2026, 2, 17));
    expect(spring, isNotNull);
    expect(spring!.short, '春节');
    expect(spring.special, isTrue);
    expect(spring.full.contains('正月初一'), isTrue);

    // 普通日子显示农历日
    final normal = lunarLabelFor(DateTime(2026, 6, 10));
    expect(normal, isNotNull);
    expect(normal!.short.isNotEmpty, isTrue);

    // 节气日优先显示节气名
    final rain = lunarLabelFor(DateTime(2026, 2, 18));
    expect(rain, isNotNull);
    expect(rain!.special, isTrue);
    expect(rain.short, '雨水');
  });
}
