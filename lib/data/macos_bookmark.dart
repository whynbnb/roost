import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// macOS 沙盒下长期访问用户选择目录：通过原生 bookmark 保存/恢复授权
class MacosBookmark {
  static const MethodChannel _channel = MethodChannel('roost/bookmarks');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static Future<String?> create(String path) async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('create', path);
    } catch (_) {
      return null;
    }
  }

  /// 返回恢复后的真实路径；失败返回 null
  static Future<String?> resolve(String bookmark) async {
    if (!supported || bookmark.isEmpty) return null;
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'resolve',
        bookmark,
      );
      final path = map?['path'];
      return path is String && path.isNotEmpty ? path : null;
    } catch (_) {
      return null;
    }
  }
}
