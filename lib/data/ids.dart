import 'dart:math';

final Random _rnd = Random.secure();

/// 全局唯一 id：时间戳 + 随机十六进制，用于跨设备同步的稳定标识
String newUid() {
  final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final buf = StringBuffer();
  for (var i = 0; i < 16; i++) {
    buf.write(_rnd.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return '$ts-${buf.toString()}';
}

/// 设备 id：首次启动生成并保存在 SharedPreferences
String newDeviceId() => 'dev-${newUid()}';
