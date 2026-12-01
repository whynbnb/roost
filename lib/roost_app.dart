import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/backup.dart';
import 'data/data_io.dart';
import 'data/database_provider.dart';
import 'data/reminders.dart';
import 'data/sync/sync_service.dart';
import 'l10n/app_localizations.dart';
import 'pages/calendar_page.dart';
import 'pages/home_page.dart';
import 'pages/insights_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'pages/tags_page.dart';
import 'pages/wander_page.dart';
import 'settings/app_settings.dart';
import 'ui/entry_widgets.dart';
import 'ui/vault_switcher.dart';

class RoostApp extends StatefulWidget {
  const RoostApp({super.key});

  @override
  State<RoostApp> createState() => _RoostAppState();
}

class _RoostAppState extends State<RoostApp> {
  @override
  void initState() {
    super.initState();
    AppSettings.instance.addListener(_onChanged);
    DataStore.instance.addListener(_onChanged);
    _bootstrap();
  }

  void _onChanged() => setState(() {});

  /// 启动引导：加载保险库注册表并打开当前库，随后健康检查；
  /// 顺带清理回收站中超过保留期的思绪
  Future<void> _bootstrap() async {
    await DataStore.instance.init();
    await DataStore.instance.checkHealth();
    try {
      await appDb.purgeExpiredTrash();
    } catch (_) {
      // 清理失败不阻塞启动
    }
    if (!DataStore.instance.corrupted) {
      // 每日自动备份：失败不阻塞启动
      await BackupService.instance.maybeAutoBackup();
      // 重新排布日历提醒（失败不阻塞启动）
      await ReminderService.instance.syncAll();
      // 已配置共享目录时，启动后自动同步一次
      final folder = await AppSettings.instance.effectiveSyncFolder();
      if (folder.isNotEmpty) {
        try {
          final device = await AppSettings.instance.ensureSyncDeviceId();
          final report = await SyncService(
            store: DataStore.instance,
            deviceId: device,
            rootPath: folder,
          ).syncNow();
          if (report.ok) {
            await AppSettings.instance
                .setLastSyncAt(DateTime.now().millisecondsSinceEpoch);
            await ReminderService.instance.syncAll();
          }
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_onChanged);
    DataStore.instance.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return MaterialApp(
      title: '思栖 Roost',
      debugShowCheckedModeBanner: false,
      themeMode: switch (settings.theme) {
        ThemeSetting.system => ThemeMode.system,
        ThemeSetting.light => ThemeMode.light,
        ThemeSetting.dark => ThemeMode.dark,
      },
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      locale: switch (settings.language) {
        LanguageSetting.system => null,
        LanguageSetting.zh => const Locale('zh'),
        LanguageSetting.en => const Locale('en'),
      },
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(AppSettings.instance.fontScale),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // 数据库实例被替换（切换保险库/清理/重置）时以 epoch 为 key 强制整树重建
      home: !DataStore.instance.ready
          ? const SizedBox.shrink()
          : DataStore.instance.corrupted
              ? const _CorruptedDataView()
              : KeyedSubtree(
                  key: ValueKey('db-epoch-${DataStore.instance.epoch}'),
                  child: const ResponsiveShell(),
                ),
    );
  }

  ThemeData _theme(Brightness brightness) {
    final seed = Color(AppSettings.instance.seedColor);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
      // 选中态靠底色与头像表达；勾选图标与头像重叠显乱
      chipTheme: const ChipThemeData(showCheckmark: false),
    );
  }
}

class ResponsiveShell extends StatefulWidget {
  const ResponsiveShell({super.key});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  // 切换空间会以 epoch 重建整棵树；记住当前 tab，避免跳回首页
  static int _lastIndex = 0;
  int _index = _lastIndex;

  static const _pages = [
    HomePage(),
    TagsPage(),
    CalendarPage(),
    InsightsPage(),
    WanderPage(),
    SettingsPage(),
  ];

  bool get _apple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  SingleActivator _mod(LogicalKeyboardKey key) => SingleActivator(
        key,
        meta: _apple,
        control: !_apple,
      );

  void _go(int index) {
    setState(() {
      _index = index;
      _lastIndex = index;
    });
  }

  void _newThought(BuildContext context) {
    showEntryEditor(context, initialSpace: DataStore.instance.activeSpace);
  }

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SearchPage()),
    );
  }

  List<PlatformMenu> _menus(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final labels = [
      l.navHome,
      l.navTags,
      l.navCalendar,
      l.navInsights,
      l.navWander,
      l.navSettings,
    ];
    return [
      PlatformMenu(
        label: l.appName,
        menus: [
          PlatformMenuItem(
            label: l.newThought,
            shortcut: _mod(LogicalKeyboardKey.keyN),
            onSelected: () => _newThought(context),
          ),
          PlatformMenuItem(
            label: l.searchTitle,
            shortcut: _mod(LogicalKeyboardKey.keyF),
            onSelected: () => _openSearch(context),
          ),
          PlatformMenuItem(
            label: l.navSettings,
            shortcut: _mod(LogicalKeyboardKey.comma),
            onSelected: () => _go(5),
          ),
        ],
      ),
      PlatformMenu(
        label: l.navHome,
        menus: [
          for (var i = 0; i < labels.length; i++)
            PlatformMenuItem(
              label: labels[i],
              shortcut: _mod([
                LogicalKeyboardKey.digit1,
                LogicalKeyboardKey.digit2,
                LogicalKeyboardKey.digit3,
                LogicalKeyboardKey.digit4,
                LogicalKeyboardKey.digit5,
                LogicalKeyboardKey.digit6,
              ][i]),
              onSelected: () => _go(i),
            ),
        ],
      ),
    ];
  }

  Map<ShortcutActivator, VoidCallback> _shortcuts(BuildContext context) => {
        _mod(LogicalKeyboardKey.keyN): () => _newThought(context),
        _mod(LogicalKeyboardKey.keyF): () => _openSearch(context),
        _mod(LogicalKeyboardKey.comma): () => _go(5),
        _mod(LogicalKeyboardKey.digit1): () => _go(0),
        _mod(LogicalKeyboardKey.digit2): () => _go(1),
        _mod(LogicalKeyboardKey.digit3): () => _go(2),
        _mod(LogicalKeyboardKey.digit4): () => _go(3),
        _mod(LogicalKeyboardKey.digit5): () => _go(4),
        _mod(LogicalKeyboardKey.digit6): () => _go(5),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 720;
    // 手机底栏固定 4 个 tab：首页/标签/日历/漫游
    //（洞察在 PC 侧栏与日历相邻；手机从日历页进入）
    const mobileTabs = [0, 1, 2, 4];
    final mobileIndex = mobileTabs.indexOf(_index);
    // 宽屏停留的设置页/洞察页在窄屏回落到首页
    final bodyIndex = wide ? _index : (mobileIndex >= 0 ? _index : 0);

    final destinations = [
      (icon: Icons.psychology_alt_outlined, selected: Icons.psychology_alt, label: l.navHome),
      (icon: Icons.sell_outlined, selected: Icons.sell, label: l.navTags),
      (icon: Icons.calendar_month_outlined, selected: Icons.calendar_month, label: l.navCalendar),
      (icon: Icons.insights_outlined, selected: Icons.insights, label: l.navInsights),
      (icon: Icons.explore_outlined, selected: Icons.explore, label: l.navWander),
      (icon: Icons.settings_outlined, selected: Icons.settings, label: l.navSettings),
    ];

    return CallbackShortcuts(
      bindings: _shortcuts(context),
      child: Focus(
        autofocus: true,
        child: PlatformMenuBar(
          menus: _menus(context),
          child: Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() {
                    _index = i;
                    _lastIndex = i;
                  }),
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      children: [
                        Text(
                          '思栖',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'Roost',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                 destinations: [
                     for (final d in destinations)
                       NavigationRailDestination(
                         icon: Icon(d.icon),
                         selectedIcon: Icon(d.selected),
                         label: Text(d.label),
                       ),
                   ],
                   // 左下角：当前保险库快速切换（底部留出呼吸边距）
                   trailing: const Padding(
                     padding: EdgeInsets.only(bottom: 12),
                     child: SpaceSwitchButton.rail(),
                   ),
                   trailingAtBottom: true,
                 ),
              ),
            Expanded(child: _pages[bodyIndex]),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: mobileIndex >= 0 ? mobileIndex : 0,
              onDestinationSelected: (i) => setState(() {
                _index = mobileTabs[i];
                _lastIndex = mobileTabs[i];
              }),
              destinations: [
                for (final i in mobileTabs)
                  NavigationDestination(
                    icon: Icon(destinations[i].icon),
                    selectedIcon: Icon(destinations[i].selected),
                    label: destinations[i].label,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 数据异常引导页：清理数据（二次确认后执行）
class _CorruptedDataView extends StatelessWidget {
  const _CorruptedDataView();

  Future<void> _clearData(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final first = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.dataCorruptTitle),
        content: Text(l.dataCorruptBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.cleanData),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;
    // 二次确认
    final second = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.doubleConfirmTitle),
        content: Text(l.doubleConfirmClear),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: scheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.confirmClear),
          ),
        ],
      ),
    );
    if (second != true) return;
    // 清空全部空间与日历业务数据，然后恢复内置心情
    try {
      await DataStore.instance.resetAllData();
    } catch (_) {
      try {
        await DataStore.instance.closeAll();
        await DataStore.instance.resetAllData();
      } catch (_) {}
    }
    DataStore.instance.setCorrupted(false);
  }

  Future<void> _rebuildMeta(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.recoverMeta),
        content: Text(l.recoverMetaBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.recoverMeta),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await DataStore.instance.recoverFromFiles();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(DataStore.instance.corrupted
              ? l.opFailed
              : l.recoverMetaDone),
        ),
      );
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final content = await pickAndReadJson();
    if (content == null || !context.mounted) return;
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(content);
      if (decoded is! Map || decoded['app'] != 'roost') {
        throw const FormatException();
      }
      data = Map<String, dynamic>.from(decoded);
    } catch (_) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.importInvalid)));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.recoverFromBackup),
        content: Text(l.backupRestoreBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.restore),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await DataStore.instance.restoreFromBackupData(data);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.recoverDone)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.opFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.appName)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 56, color: scheme.error),
                const SizedBox(height: 16),
                Text(
                  l.dataCorruptTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  l.dataCorruptBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => _rebuildMeta(context),
                  icon: const Icon(Icons.build_outlined),
                  label: Text(l.recoverMeta),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _restoreBackup(context),
                  icon: const Icon(Icons.restore_outlined),
                  label: Text(l.recoverFromBackup),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: scheme.error),
                  onPressed: () => _clearData(context),
                  icon: const Icon(Icons.cleaning_services_outlined),
                  label: Text(l.cleanData),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
