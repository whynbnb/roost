import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ids.dart';
import '../data/macos_bookmark.dart';

enum ThemeSetting { system, light, dark }

enum LanguageSetting { system, zh, en }

/// 每周起始日：日历与热力图共用
enum WeekStart { sunday, monday }

/// 应用锁方式：无 / PIN 码 / 九宫格图案
enum LockMethod { none, pin, pattern }

/// 默认主题种子色（与首次发布一致）
const int defaultSeedColor = 0xFF5C7C6D;

/// 密码哈希：sha256(盐:密码)，本地校验用
String hashSecret(String salt, String secret) =>
    sha256.convert(utf8.encode('$salt:$secret')).toString();

String _randomSalt() {
  final rnd = Random.secure();
  return List.generate(8, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0'))
      .join();
}

class AppSettings extends ChangeNotifier {
  static final AppSettings instance = AppSettings._();

  AppSettings._();

  ThemeSetting theme = ThemeSetting.system;
  LanguageSetting language = LanguageSetting.system;
  int seedColor = defaultSeedColor;
  WeekStart weekStart = WeekStart.sunday;
  // 应用锁：方式 + 盐 + 哈希（不存明文）
  LockMethod lockMethod = LockMethod.none;
  String lockSalt = '';
  String lockHash = '';

  /// 日历是否显示农历与节气
  bool showLunar = true;

  /// 阅读设置：正文缩放、行距、编辑器宽度
  double fontScale = 1.0;
  double lineHeight = 1.5;
  double editorWidth = 640;

  /// 思绪正文是否按 Markdown 渲染
  bool markdown = true;

  /// 多设备同步：共享目录、设备 id、上次同步时间
  String syncFolder = '';
  String syncBookmark = '';
  String syncDeviceId = '';
  int lastSyncAt = 0;

  /// 最近搜索词（最多 10 条，本地保存）
  List<String> searchHistory = const [];

  static const int _maxSearchHistory = 10;

  /// 是否已配置应用锁
  bool get lockConfigured =>
      lockMethod != LockMethod.none && lockHash.isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getInt('theme') ?? ThemeSetting.system.index;
    theme = (t >= 0 && t < ThemeSetting.values.length)
        ? ThemeSetting.values[t]
        : ThemeSetting.system;
    final lang = prefs.getInt('language') ?? LanguageSetting.system.index;
    language = (lang >= 0 && lang < LanguageSetting.values.length)
        ? LanguageSetting.values[lang]
        : LanguageSetting.system;
    seedColor = prefs.getInt('seedColor') ?? defaultSeedColor;
    final ws = prefs.getInt('weekStart') ?? WeekStart.sunday.index;
    weekStart = (ws >= 0 && ws < WeekStart.values.length)
        ? WeekStart.values[ws]
        : WeekStart.sunday;
    final lm = prefs.getInt('lockMethod') ?? LockMethod.none.index;
    lockMethod = (lm >= 0 && lm < LockMethod.values.length)
        ? LockMethod.values[lm]
        : LockMethod.none;
    lockSalt = prefs.getString('lockSalt') ?? '';
    lockHash = prefs.getString('lockHash') ?? '';
    searchHistory = prefs.getStringList('searchHistory') ?? const [];
    showLunar = prefs.getBool('showLunar') ?? true;
    fontScale = prefs.getDouble('fontScale') ?? 1.0;
    lineHeight = prefs.getDouble('lineHeight') ?? 1.5;
    editorWidth = prefs.getDouble('editorWidth') ?? 640;
    markdown = prefs.getBool('markdown') ?? true;
    syncFolder = prefs.getString('syncFolder') ?? '';
    syncBookmark = prefs.getString('syncBookmark') ?? '';
    syncDeviceId = prefs.getString('syncDeviceId') ?? '';
    lastSyncAt = prefs.getInt('lastSyncAt') ?? 0;
    notifyListeners();
  }

  Future<String> ensureSyncDeviceId() async {
    if (syncDeviceId.isNotEmpty) return syncDeviceId;
    syncDeviceId = newDeviceId();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('syncDeviceId', syncDeviceId);
    notifyListeners();
    return syncDeviceId;
  }

  Future<void> setMarkdown(bool value) async {
    markdown = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('markdown', value);
  }

  Future<void> setSyncFolder(String value) async {
    syncFolder = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('syncFolder', value);
  }

  /// 选择目录后：保存路径 + macOS 安全书签
  Future<void> rememberSyncFolder(String value) async {
    syncFolder = value;
    syncBookmark = await MacosBookmark.create(value) ?? '';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('syncFolder', value);
    if (syncBookmark.isEmpty) {
      await prefs.remove('syncBookmark');
    } else {
      await prefs.setString('syncBookmark', syncBookmark);
    }
  }

  /// 启动/同步前恢复沙盒访问，返回可用目录
  Future<String> effectiveSyncFolder() async {
    if (syncBookmark.isEmpty) return syncFolder;
    final resolved = await MacosBookmark.resolve(syncBookmark);
    if (resolved == null) return syncFolder;
    if (resolved != syncFolder) {
      syncFolder = resolved;
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('syncFolder', resolved);
    }
    return resolved;
  }

  Future<void> setLastSyncAt(int value) async {
    lastSyncAt = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lastSyncAt', value);
  }

  Future<void> setFontScale(double value) async {
    fontScale = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fontScale', value);
  }

  Future<void> setLineHeight(double value) async {
    lineHeight = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('lineHeight', value);
  }

  Future<void> setEditorWidth(double value) async {
    editorWidth = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('editorWidth', value);
  }

  Future<void> setShowLunar(bool value) async {
    showLunar = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showLunar', value);
  }

  Future<void> addSearchHistory(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    searchHistory = [
      q,
      ...searchHistory.where((e) => e != q),
    ].take(_maxSearchHistory).toList();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('searchHistory', searchHistory);
  }

  Future<void> clearSearchHistory() async {
    searchHistory = const [];
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('searchHistory');
  }

  /// 设置密码（PIN 或图案序列），生成新盐并哈希
  Future<void> setLockSecret(LockMethod method, String secret) async {
    lockMethod = method;
    lockSalt = _randomSalt();
    lockHash = hashSecret(lockSalt, secret);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lockMethod', method.index);
    await prefs.setString('lockSalt', lockSalt);
    await prefs.setString('lockHash', lockHash);
  }

  /// 关闭应用锁（清除方式与哈希）
  Future<void> clearLock() async {
    lockMethod = LockMethod.none;
    lockSalt = '';
    lockHash = '';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lockMethod', LockMethod.none.index);
    await prefs.remove('lockSalt');
    await prefs.remove('lockHash');
  }

  /// 校验密码
  bool matchesLockSecret(String secret) =>
      lockConfigured && lockHash == hashSecret(lockSalt, secret);

  Future<void> setSeedColor(int value) async {
    seedColor = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('seedColor', value);
  }

  Future<void> setTheme(ThemeSetting value) async {
    theme = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme', value.index);
  }

  Future<void> setLanguage(LanguageSetting value) async {
    language = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('language', value.index);
  }

  Future<void> setWeekStart(WeekStart value) async {
    weekStart = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('weekStart', value.index);
  }
}
