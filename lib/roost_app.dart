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
import 'pages/about_page.dart';
import 'pages/calendar_page.dart';
import 'pages/home_page.dart';
import 'pages/insights_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'pages/tags_page.dart';
import 'pages/timeline_page.dart';
import 'pages/todo_page.dart';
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
      if (DataStore.instance.feature('data.backup')) {
        await BackupService.instance.maybeAutoBackup();
      }
      // 重新排布日历提醒（失败不阻塞启动）
      await ReminderService.instance.syncAll();
      // 已配置共享目录时，启动后自动同步一次
      final folder = await AppSettings.instance.effectiveSyncFolder();
      if (folder.isNotEmpty && DataStore.instance.feature('data.sync')) {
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

class _NavItem {
  const _NavItem({
    required this.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.page,
  });

  final String key;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Widget page;
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  // 切换空间会以 epoch 重建整棵树；记住当前页面 key，避免跳回首页
  static String _lastKey = 'home';
  String _currentKey = _lastKey;

  bool get _apple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  SingleActivator _mod(LogicalKeyboardKey key) => SingleActivator(
        key,
        meta: _apple,
        control: !_apple,
      );

  static const _digitKeys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  void _go(String key) {
    setState(() {
      _currentKey = key;
      _lastKey = key;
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

  void _openAbout(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AboutPage()),
    );
  }

  /// 导航项按当前数据库的功能开关动态生成；首页与设置始终保留
  List<_NavItem> _navItems(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final features = DataStore.instance;
    return [
      _NavItem(
        key: 'home',
        icon: Icons.psychology_alt_outlined,
        selectedIcon: Icons.psychology_alt,
        label: l.navHome,
        page: const HomePage(),
      ),
      if (features.feature('module.timeline'))
        _NavItem(
          key: 'timeline',
          icon: Icons.timeline_outlined,
          selectedIcon: Icons.timeline,
          label: l.navTimeline,
          page: const TimelinePage(),
        ),
      if (features.feature('module.todos'))
        _NavItem(
          key: 'todos',
          icon: Icons.checklist_outlined,
          selectedIcon: Icons.checklist,
          label: l.navTodos,
          page: const TodoPage(),
        ),
      if (features.feature('module.tags'))
        _NavItem(
          key: 'tags',
          icon: Icons.sell_outlined,
          selectedIcon: Icons.sell,
          label: l.navTags,
          page: const TagsPage(),
        ),
      if (features.feature('module.calendar'))
        _NavItem(
          key: 'calendar',
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month,
          label: l.navCalendar,
          page: const CalendarPage(),
        ),
      if (features.feature('module.insights'))
        _NavItem(
          key: 'insights',
          icon: Icons.insights_outlined,
          selectedIcon: Icons.insights,
          label: l.navInsights,
          page: const InsightsPage(),
        ),
      if (features.feature('module.wander'))
        _NavItem(
          key: 'wander',
          icon: Icons.explore_outlined,
          selectedIcon: Icons.explore,
          label: l.navWander,
          page: const WanderPage(),
        ),
      _NavItem(
        key: 'settings',
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        label: l.navSettings,
        page: const SettingsPage(),
      ),
    ];
  }

  List<PlatformMenu> _menus(BuildContext context, List<_NavItem> items) {
    final l = AppLocalizations.of(context)!;
    return [
      PlatformMenu(
        label: l.appName,
        menus: [
          PlatformMenuItem(
            label: l.aboutTitle,
            onSelected: () => _openAbout(context),
          ),
          PlatformMenuItem(
            label: l.newThought,
            shortcut: _mod(LogicalKeyboardKey.keyN),
            onSelected: () => _newThought(context),
          ),
          if (DataStore.instance.feature('thought.search'))
            PlatformMenuItem(
              label: l.searchTitle,
              shortcut: _mod(LogicalKeyboardKey.keyF),
              onSelected: () => _openSearch(context),
            ),
          PlatformMenuItem(
            label: l.navSettings,
            shortcut: _mod(LogicalKeyboardKey.comma),
            onSelected: () => _go('settings'),
          ),
        ],
      ),
      PlatformMenu(
        label: l.navHome,
        menus: [
          for (var i = 0; i < items.length && i < _digitKeys.length; i++)
            PlatformMenuItem(
              label: items[i].label,
              shortcut: _mod(_digitKeys[i]),
              onSelected: () => _go(items[i].key),
            ),
        ],
      ),
    ];
  }

  Map<ShortcutActivator, VoidCallback> _shortcuts(
    BuildContext context,
    List<_NavItem> items,
  ) {
    final map = <ShortcutActivator, VoidCallback>{
      _mod(LogicalKeyboardKey.keyN): () => _newThought(context),
      _mod(LogicalKeyboardKey.comma): () => _go('settings'),
    };
    if (DataStore.instance.feature('thought.search')) {
      map[_mod(LogicalKeyboardKey.keyF)] = () => _openSearch(context);
    }
    for (var i = 0; i < items.length && i < _digitKeys.length; i++) {
      map[_mod(_digitKeys[i])] = () => _go(items[i].key);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final items = _navItems(context);
    var index = items.indexWhere((e) => e.key == _currentKey);
    if (index < 0) index = 0;
    final current = items[index];

    // 手机底栏：首页 + 按功能开关筛出的时间线/待办/标签/日历（最多 5 项）。
    // 漫步与洞察仍保留在桌面导航栏；洞察在窄屏日历右上角也有入口。
    final mobileKeys = <String>[
      'home',
      for (final key in ['timeline', 'todos', 'tags', 'calendar'])
        if (items.any((e) => e.key == key)) key,
    ].take(5).toList();
    final mobileItems = [
      for (final key in mobileKeys) items.firstWhere((e) => e.key == key),
    ];
    final mobileIndex = mobileKeys.indexOf(current.key);
    final bodyPage = wide
        ? current.page
        : (mobileIndex >= 0
            ? current.page
            : items.first.page);

    return CallbackShortcuts(
      bindings: _shortcuts(context, items),
      child: Focus(
        autofocus: true,
        child: PlatformMenuBar(
          menus: _menus(context, items),
          child: Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  if (wide)
                    _RoostRail(
                      items: items,
                      index: index,
                      onSelected: (i) => _go(items[i].key),
                    ),
                  Expanded(child: bodyPage),
                ],
              ),
            ),
            bottomNavigationBar: wide
                ? null
                : NavigationBar(
                    selectedIndex: mobileIndex >= 0 ? mobileIndex : 0,
                    onDestinationSelected: (i) =>
                        _go(mobileItems[i].key),
                    destinations: [
                      for (final item in mobileItems)
                        NavigationDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.selectedIcon),
                          label: item.label,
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

/// 可滚动的桌面导航栏。
///
/// Flutter 自带的 `NavigationRail` 在窗口高度较小时会直接把条目挤出屏幕
/// （条目多、又不能滚动）。这里用同样的视觉语言重做一版：
/// 选中项带圆角指示器，中间区域可滚动，空间切换固定在底部。
class _RoostRail extends StatelessWidget {
  const _RoostRail({
    required this.items,
    required this.index,
    required this.onSelected,
  });

  final List<_NavItem> items;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            Text('思栖', style: Theme.of(context).textTheme.titleMedium),
            Text('Roost', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 12),
            Expanded(
              child: Scrollbar(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final selected = i == index;
                    return _RoostRailTile(
                      icon: selected ? item.selectedIcon : item.icon,
                      label: item.label,
                      selected: selected,
                      onTap: () => onSelected(i),
                    );
                  },
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: SpaceSwitchButton.rail(),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoostRailTile extends StatelessWidget {
  const _RoostRailTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                width: 56,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? scheme.secondaryContainer : null,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
