import 'package:lunar/lunar.dart';

/// 农历信息：短标签用于日历格子，完整标签用于日面板与提示
class LunarLabel {
  const LunarLabel({
    required this.short,
    required this.full,
    required this.special,
  });

  /// 初一 / 正月 / 春节 / 立春
  final String short;

  /// 农历正月初一 · 春节
  final String full;

  /// 当天是节气或农历节日
  final bool special;
}

LunarLabel? lunarLabelFor(DateTime date) {
  try {
    final lunar = Lunar.fromDate(date);
    final jieQi = lunar.getJieQi();
    final festivals = lunar.getFestivals();
    final others = lunar.getOtherFestivals();
    final special = jieQi.isNotEmpty
        ? jieQi
        : (festivals.isNotEmpty
            ? festivals.first
            : (others.isNotEmpty ? others.first : ''));
    final month = lunar.getMonthInChinese();
    final day = lunar.getDayInChinese();
    final dayText = lunar.getDay() == 1 ? '$month月' : day;
    final short = special.isNotEmpty ? special : dayText;
    final full = '农历$month月$day'
        '${special.isNotEmpty ? ' · $special' : ''}';
    return LunarLabel(
      short: short,
      full: full,
      special: special.isNotEmpty,
    );
  } catch (_) {
    return null;
  }
}
