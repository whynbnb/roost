/// 日期工具：全应用统一的 yyyy-MM-dd 表达
String formatDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String today() => formatDay(DateTime.now());
