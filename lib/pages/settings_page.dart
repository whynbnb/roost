import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/backup.dart';
import '../data/sync/sync_service.dart';
import '../data/database_provider.dart';
import '../data/data_io.dart';
import '../data/export_formats.dart';
import '../data/reminders.dart';
import '../data/tag_presets.dart';
import '../app_info.dart';
import '../settings/app_settings.dart';
import '../settings/lock_session.dart';
import '../ui/lock_widgets.dart';
import '../ui/vault_switcher.dart';
import 'about_page.dart';
import 'archive_trash_page.dart';
import 'feature_flags_panel.dart';
import 'spaces_page.dart';
import 'templates_page.dart';

import '../l10n/app_localizations.dart';

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

/// 主题种子色圆点：统一尺寸圆形，选中带描边+对勾；默认项带“默”字标识与 Tooltip
Widget _seedSwatch(
  BuildContext context, {
  required Color color,
  required bool selected,
  required VoidCallback onTap,
  bool isDefault = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  Widget dot = InkWell(
    customBorder: const CircleBorder(),
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          width: 2,
          color: selected ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
        child: selected
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : isDefault
                ? Text(
                    '默',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                  )
                : null,
      ),
    ),
  );
  // Tooltip 要求 message 非空，仅默认项包裹
  if (isDefault) {
    dot = Tooltip(
      message: AppLocalizations.of(context)!.defaultColor,
      child: dot,
    );
  }
  return dot;
}

Future<void> _exportData(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  try {
    final content = jsonEncode(await DataStore.instance.exportAll());
    final ok = await saveJsonToFile(content);
    if (!context.mounted) return;
    _snack(context, ok ? l.exportDone : l.exportUnsupported);
  } catch (_) {
    if (context.mounted) _snack(context, l.opFailed);
  }
}

Future<void> _cleanOrphans(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.cleanOrphans),
      content: Text(l.cleanOrphansBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.cleanOrphans),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    final count = await DataStore.instance.cleanupOrphanAttachments();
    if (context.mounted) _snack(context, l.cleanOrphansDone(count));
  } catch (_) {
    if (context.mounted) _snack(context, l.opFailed);
  }
}

Future<void> _exportFormatted(BuildContext context, {required bool csv}) async {
  final l = AppLocalizations.of(context)!;
  try {
    final data = await DataStore.instance.exportAll();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final content = csv
        ? csvWithBom(buildCsvExport(data))
        : buildMarkdownExport(data);
    final ok = await saveTextToFile(
      content,
      'roost-$stamp.${csv ? 'csv' : 'md'}',
    );
    if (!context.mounted) return;
    _snack(context, ok ? l.exportDone : l.exportUnsupported);
  } catch (_) {
    if (context.mounted) _snack(context, l.opFailed);
  }
}

Future<void> _importData(BuildContext context) async {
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
    if (context.mounted) _snack(context, l.importInvalid);
    return;
  }
  final summary = summarizeExport(data);
  final preview = [
    l.importPreviewSpaces(summary['spaces']!),
    l.importPreviewThoughts(summary['thoughts']!),
    l.importPreviewAttachments(summary['attachments']!),
    l.importPreviewComments(summary['comments']!),
    l.importPreviewEvents(summary['events']!),
  ].join('\n');
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.importPreviewTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(preview),
          const SizedBox(height: 12),
          Text(
            l.importMergeBody,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.importData),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    final count = await DataStore.instance.importAll(data);
    if (!context.mounted) return;
    _snack(context, l.importDone(count));
  } catch (_) {
    if (context.mounted) _snack(context, l.opFailed);
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  String? confirmLabel,
  bool danger = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: scheme.error)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel ?? AppLocalizations.of(context)!.confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

Future<void> _resetMoodTags(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  if (!await _confirm(context, title: l.resetMoodTags, body: l.resetMoodBody)) {
    return;
  }
  try {
    await DataStore.instance.activeDb.resetMoodTags();
    if (context.mounted) _snack(context, l.resetDone);
  } catch (_) {
    if (context.mounted) _snack(context, l.opFailed);
  }
}

Future<void> _resetAllData(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  // 二次确认
  final first = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.resetAllData),
      content: Text(l.resetAllBody1),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.keepGoing),
        ),
      ],
    ),
  );
  if (first != true || !context.mounted) return;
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
  try {
    await DataStore.instance.resetAllData();
    if (context.mounted) _snack(context, l.resetDone);
  } catch (_) {
    if (context.mounted) _snack(context, l.opFailed);
  }
}

/// 开启应用锁：先选方式（PIN / 图案），再设置并确认密码
Future<void> _enableLock(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final method = await showLockMethodPicker(context);
  if (method == null || !context.mounted) return;
  final ok = await showLockSetup(context, method);
  if (ok && context.mounted) _snack(context, l.saved);
}

/// 更换密码：先验证（会话已解锁则直接通过）
Future<void> _changeLock(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  if (!await showLockVerify(context) || !context.mounted) return;
  final ok = await showLockSetup(context, AppSettings.instance.lockMethod);
  if (ok && context.mounted) _snack(context, l.saved);
}

/// 关闭应用锁：验证 + 二次确认后清除密码
Future<void> _turnOffLock(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  if (!await showLockVerify(context) || !context.mounted) return;
  if (!await _confirm(
    context,
    title: l.lockTurnOff,
    body: l.lockTurnOffBody,
    confirmLabel: l.lockTurnOff,
    danger: true,
  )) {
    return;
  }
  await AppSettings.instance.clearLock();
  LockSession.instance.reset();
  if (context.mounted) _snack(context, l.saved);
}

/// 设置页：分 5 个 tab（外观 / 通用 / 写作 / 安全 / 数据）。
/// 宽屏左侧竖排导航 + 右侧内容，窄屏顶部 TabBar
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage>
    with SingleTickerProviderStateMixin {
  static const _tabCount = 6;

  late final TabController _tab = TabController(length: _tabCount, vsync: this)
    ..addListener(_onTabChanged);

  void _onTabChanged() => setState(() {});

  void _onSettingsChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    AppSettings.instance.addListener(_onSettingsChanged);
    DataStore.instance.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_onSettingsChanged);
    DataStore.instance.removeListener(_onSettingsChanged);
    _tab.removeListener(_onTabChanged);
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    final tabs = <({IconData icon, IconData selected, String label})>[
      (
        icon: Icons.palette_outlined,
        selected: Icons.palette,
        label: l.settingsTabAppearance,
      ),
      (
        icon: Icons.tune_outlined,
        selected: Icons.tune,
        label: l.settingsTabGeneral,
      ),
      (
        icon: Icons.toggle_on_outlined,
        selected: Icons.toggle_on,
        label: l.settingsTabFeatures,
      ),
      (
        icon: Icons.edit_note_outlined,
        selected: Icons.edit_note,
        label: l.settingsTabWriting,
      ),
      (
        icon: Icons.lock_outline,
        selected: Icons.lock,
        label: l.settingsTabSecurity,
      ),
      (
        icon: Icons.storage_outlined,
        selected: Icons.storage,
        label: l.settingsTabData,
      ),
    ];

    final pages = [
      _appearanceTab(context),
      _generalTab(context),
      const FeatureFlagsPanel(),
      _writingTab(context),
      _securityTab(context),
      _dataTab(context),
    ];

    return Scaffold(
      appBar: AppBar(
        // 桌面端内嵌为根页时展示保险库切换；移动端经路由推入时保留默认返回键
        leading: (ModalRoute.of(context)?.canPop ?? false)
            ? null
            : appBarSpaceSwitcher(context),
        title: Text(l.settingsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: l.aboutTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutPage()),
            ),
          ),
        ],
        bottom: wide
            ? null
            : TabBar(
                controller: _tab,
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                tabs: [
                  for (final t in tabs)
                    Tab(icon: Icon(t.icon), text: t.label),
                ],
              ),
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _tab.index,
                  onDestinationSelected: (i) => _tab.animateTo(i),
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final t in tabs)
                      NavigationRailDestination(
                        icon: Icon(t.icon),
                        selectedIcon: Icon(t.selected),
                        label: Text(t.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: TabBarView(controller: _tab, children: pages),
                ),
              ],
            )
          : TabBarView(controller: _tab, children: pages),
    );
  }

  /// 单个 tab：居中限宽 + 纵向列表
  Widget _panel(BuildContext context, List<Widget> children) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: children,
        ),
      ),
    );
  }

  // ---------- 外观 ----------

  Widget _appearanceTab(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = AppSettings.instance;
    return _panel(context, [
      Text(l.themeTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<ThemeSetting>(
        segments: [
          ButtonSegment(
            value: ThemeSetting.system,
            label: Text(l.themeSystem),
            icon: const Icon(Icons.brightness_auto_outlined),
          ),
          ButtonSegment(
            value: ThemeSetting.light,
            label: Text(l.themeLight),
            icon: const Icon(Icons.light_mode_outlined),
          ),
          ButtonSegment(
            value: ThemeSetting.dark,
            label: Text(l.themeDark),
            icon: const Icon(Icons.dark_mode_outlined),
          ),
        ],
        selected: {settings.theme},
        onSelectionChanged: (s) => settings.setTheme(s.first),
      ),
      const SizedBox(height: 24),
      Text(l.themeColorTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      // 圆形色点自动换行，窄屏也不溢出
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _seedSwatch(
            context,
            color: const Color(defaultSeedColor),
            selected: settings.seedColor == defaultSeedColor,
            isDefault: true,
            onTap: () => settings.setSeedColor(defaultSeedColor),
          ),
          for (final c in tagColorChoices)
            _seedSwatch(
              context,
              color: Color(c),
              selected: settings.seedColor == c,
              onTap: () => settings.setSeedColor(c),
            ),
        ],
      ),
      const SizedBox(height: 24),
      Text(l.readingSection, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Text(l.fontScaleLabel, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      SegmentedButton<double>(
        segments: [
          ButtonSegment(value: 0.9, label: Text(l.scaleSmall)),
          ButtonSegment(value: 1.0, label: Text(l.scaleNormal)),
          ButtonSegment(value: 1.15, label: Text(l.scaleLarge)),
          ButtonSegment(value: 1.3, label: Text(l.scaleXLarge)),
        ],
        selected: {settings.fontScale},
        onSelectionChanged: (s) => settings.setFontScale(s.first),
      ),
      const SizedBox(height: 16),
      Text(l.lineHeightLabel, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      SegmentedButton<double>(
        segments: const [
          ButtonSegment(value: 1.4, label: Text('1.4')),
          ButtonSegment(value: 1.6, label: Text('1.6')),
          ButtonSegment(value: 1.8, label: Text('1.8')),
        ],
        selected: {settings.lineHeight},
        onSelectionChanged: (s) => settings.setLineHeight(s.first),
      ),
      const SizedBox(height: 16),
      Text(l.editorWidthLabel,
          style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      SegmentedButton<double>(
        segments: [
          ButtonSegment(value: 560, label: Text(l.widthNarrow)),
          ButtonSegment(value: 720, label: Text(l.widthMedium)),
          ButtonSegment(value: 900, label: Text(l.widthWide)),
        ],
        selected: {settings.editorWidth},
        onSelectionChanged: (s) => settings.setEditorWidth(s.first),
      ),
      if (DataStore.instance.feature('thought.markdown')) ...[
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l.markdownLabel),
          subtitle: Text(l.markdownHint),
          value: settings.markdown,
          onChanged: (v) => settings.setMarkdown(v),
        ),
      ],
    ]);
  }

  // ---------- 通用 ----------

  Widget _generalTab(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = AppSettings.instance;
    return _panel(context, [
      Text(l.languageTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<LanguageSetting>(
        segments: [
          ButtonSegment(
            value: LanguageSetting.system,
            label: Text(l.languageSystem),
            icon: const Icon(Icons.public),
          ),
          ButtonSegment(
            value: LanguageSetting.zh,
            label: Text(l.languageZh),
          ),
          ButtonSegment(
            value: LanguageSetting.en,
            label: Text(l.languageEn),
          ),
        ],
        selected: {settings.language},
        onSelectionChanged: (s) => settings.setLanguage(s.first),
      ),
      if (DataStore.instance.feature('module.calendar')) ...[
        const SizedBox(height: 24),
        Text(l.weekStartTitle,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<WeekStart>(
          segments: [
            ButtonSegment(
              value: WeekStart.sunday,
              label: Text(l.weekStartSunday),
            ),
            ButtonSegment(
              value: WeekStart.monday,
              label: Text(l.weekStartMonday),
            ),
          ],
          selected: {settings.weekStart},
          onSelectionChanged: (s) {
            settings.setWeekStart(s.first);
            // 日期设置随日历库存放
            DataStore.instance.activeDb.setWeekStartIndex(s.first.index);
          },
        ),
      ],
      if (DataStore.instance.feature('module.calendar') &&
          DataStore.instance.feature('calendar.lunar')) ...[
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.showLunar),
          subtitle: Text(l.showLunarHint),
          value: settings.showLunar,
          onChanged: settings.setShowLunar,
        ),
      ],
      const SizedBox(height: 24),
      Text(l.aboutTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Card(
        child: ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(l.aboutTitle),
          subtitle: Text('Roost · ${AppInfo.versionLabel} · ${AppInfo.license}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AboutPage()),
          ),
        ),
      ),
    ]);
  }

  // ---------- 写作 ----------

  Widget _writingTab(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (!DataStore.instance.feature('thought.templates')) {
      return _panel(context, [
        Text(l.templatesTitle, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          l.featuresHint(DataStore.instance.activeSpace?.name ?? ''),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ]);
    }
    return _panel(context, [
      Text(l.templatesTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(l.templatesHint, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      Card(
        child: ListTile(
          leading: const Icon(Icons.article_outlined),
          title: Text(l.manageTemplates),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TemplatesPage()),
          ),
        ),
      ),
    ]);
  }

  // ---------- 安全 ----------

  Widget _securityTab(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = AppSettings.instance;
    if (!DataStore.instance.feature('security.lock')) {
      return _panel(context, [
        Text(l.featuresGroupSecurity,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: Text(l.fSecurityLock),
            subtitle: Text(l.fSecurityLockDesc),
            value: false,
            onChanged: (v) => DataStore.instance.setFeature('security.lock', v),
          ),
        ),
      ]);
    }
    return _panel(context, [
      Text(l.lockTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(l.lockSectionHint, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      Card(
        child: Column(
          children: [
            if (!settings.lockConfigured)
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(l.lockTitle),
                subtitle: Text(l.lockProtectedHint),
                onTap: () => _enableLock(context),
              )
            else ...[
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(l.lockTitle),
                trailing: Text(
                  settings.lockMethod == LockMethod.pin
                      ? l.lockPin
                      : l.lockPattern,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.password),
                title: Text(l.lockChange),
                onTap: () => _changeLock(context),
              ),
              ListTile(
                leading: const Icon(Icons.lock_clock),
                title: Text(l.lockLockNow),
                onTap: () => LockSession.instance.lock(),
              ),
              ListTile(
                leading: Icon(
                  Icons.lock_open_outlined,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  l.lockTurnOff,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => _turnOffLock(context),
              ),
            ],
          ],
        ),
      ),
    ]);
  }

  // ---------- 数据 ----------

  Widget _dataTab(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return _panel(context, [
      Text(l.spacesTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(l.viewsTitle, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(l.manageSpaces),
              subtitle: Text(
                DataStore.instance.spaces.map((s) => s.name).join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SpacesPage()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.filter_alt_outlined),
              title: Text(l.manageViews),
              subtitle: Text(
                DataStore.instance.views.map((v) => v.name).join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SpacesPage()),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Text(l.dataSection, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Card(
        child: Column(
          children: [
            if (DataStore.instance.feature('thought.archive') ||
                DataStore.instance.feature('thought.trash'))
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(l.archiveTrashTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ArchiveTrashPage()),
                ),
              ),
            if (DataStore.instance.feature('data.sync')) const _SyncSection(),
            if (DataStore.instance.feature('data.backup'))
              const _BackupSection(),
            if (DataStore.instance.feature('data.export')) ...[
              ListTile(
                leading: const Icon(Icons.save_alt_outlined),
                title: Text(l.exportData),
                onTap: () => _exportData(context),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(l.exportMarkdown),
                onTap: () => _exportFormatted(context, csv: false),
              ),
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: Text(l.exportCsv),
                onTap: () => _exportFormatted(context, csv: true),
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: Text(l.importData),
                onTap: () => _importData(context),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.cleaning_services_outlined),
              title: Text(l.cleanOrphans),
              onTap: () => _cleanOrphans(context),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_outlined),
              title: Text(l.resetMoodTags),
              onTap: () => _resetMoodTags(context),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                l.resetAllData,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              onTap: () => _resetAllData(context),
            ),
          ],
        ),
      ),
    ]);
  }
}

/// 备份与恢复：自动备份开关、立即备份、备份列表（恢复/删除/位置）
class _BackupSection extends StatefulWidget {
  const _BackupSection();

  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<_BackupSection> {
  bool _auto = true;
  bool _busy = false;
  List<BackupEntry> _backups = const [];
  String? _dir;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auto = await BackupService.instance.autoBackupEnabled();
    final backups = await BackupService.instance.list();
    final dir = await BackupService.instance.directoryPath();
    if (!mounted) return;
    setState(() {
      _auto = auto;
      _backups = backups;
      _dir = dir;
    });
  }

  String _time(BuildContext context, DateTime t) => DateFormat.yMMMd(
        Localizations.localeOf(context).toString(),
      ).add_Hm().format(t);

  String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _backupNow(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    final entry = await BackupService.instance.create();
    if (!mounted) return;
    setState(() => _busy = false);
    if (entry == null) {
      _snack(context, l.backupFailed);
      return;
    }
    await _load();
    if (mounted) _snack(context, l.backupDone);
  }

  Future<void> _showRestoreList(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    await _load();
    if (!mounted) return;
    if (_backups.isEmpty) {
      _snack(context, l.noBackups);
      return;
    }
    final picked = await showModalBottomSheet<BackupEntry>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l.backupListTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final b in _backups)
                    ListTile(
                      leading: const Icon(Icons.archive_outlined),
                      title: Text(_time(context, b.time)),
                      subtitle: Text(
                        '${_size(b.bytes)} · ${b.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: l.backupDelete,
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(l.backupDelete),
                              content: Text(l.backupDeleteBody),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: Text(l.cancel),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: Text(l.backupDelete),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await BackupService.instance.delete(b);
                            if (context.mounted) Navigator.pop(context);
                          }
                        },
                      ),
                      onTap: () => Navigator.pop(context, b),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.backupRestore),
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
      final count = await BackupService.instance.restore(picked);
      if (context.mounted) {
        _snack(context, l.backupRestored(count));
      }
    } catch (_) {
      if (context.mounted) _snack(context, l.opFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.backup_outlined),
          title: Text(l.backupAuto),
          subtitle: Text(
            _backups.isEmpty
                ? l.backupAutoHint
                : l.lastBackup(_time(context, _backups.first.time)),
          ),
          value: _auto,
          onChanged: (v) async {
            setState(() => _auto = v);
            await BackupService.instance.setAutoBackup(v);
          },
        ),
        ListTile(
          leading: const Icon(Icons.cloud_upload_outlined),
          title: Text(l.backupNow),
          trailing: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _busy ? null : () => _backupNow(context),
        ),
        ListTile(
          leading: const Icon(Icons.restore_outlined),
          title: Text(l.backupRestore),
          subtitle: Text(l.backupKeepHint),
          trailing: _backups.isEmpty
              ? null
              : Text('${_backups.length}'),
          onTap: () => _showRestoreList(context),
        ),
        if (_dir != null)
          ListTile(
            leading: const Icon(Icons.folder_open_outlined),
            title: Text(l.backupFolder),
            subtitle: Text(
              _dir!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

/// 多设备同步：共享目录、设备标识、立即同步
class _SyncSection extends StatefulWidget {
  const _SyncSection();

  @override
  State<_SyncSection> createState() => _SyncSectionState();
}

class _SyncSectionState extends State<_SyncSection> {
  bool get _supportsFolderSync =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;

  String _folder = '';
  String _device = '';
  int _last = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = AppSettings.instance;
    final device = await s.ensureSyncDeviceId();
    if (!mounted) return;
    setState(() {
      _folder = s.syncFolder;
      _device = device;
      _last = s.lastSyncAt;
    });
  }

  String _time(BuildContext context, int ms) => DateFormat.yMMMd(
        Localizations.localeOf(context).toString(),
      ).add_Hm().format(DateTime.fromMillisecondsSinceEpoch(ms));

  Future<void> _chooseFolder() async {
    final l = AppLocalizations.of(context)!;
    if (kIsWeb || !_supportsFolderSync) {
      _snack(context, l.syncUnsupported);
      return;
    }
    try {
      final path = await getDirectoryPath();
      if (path == null) return;
      await AppSettings.instance.rememberSyncFolder(path);
      if (mounted) setState(() => _folder = path);
    } catch (_) {
      if (mounted) _snack(context, l.syncFailed);
    }
  }

  Future<void> _syncNow() async {
    final l = AppLocalizations.of(context)!;
    if (kIsWeb || !_supportsFolderSync) {
      _snack(context, l.syncUnsupported);
      return;
    }
    if (_folder.isEmpty) {
      _snack(context, l.syncNeedFolder);
      return;
    }
    setState(() => _busy = true);
    try {
      final device = await AppSettings.instance.ensureSyncDeviceId();
      final folder = await AppSettings.instance.effectiveSyncFolder();
      final service = SyncService(
        store: DataStore.instance,
        deviceId: device,
        rootPath: folder,
      );
      final report = await service.syncNow();
      if (!mounted) return;
      if (report.ok) {
        final now = DateTime.now().millisecondsSinceEpoch;
        await AppSettings.instance.setLastSyncAt(now);
        await ReminderService.instance.syncAll();
        setState(() {
          _last = now;
          _device = device;
          _folder = folder;
        });
        _snack(
          context,
          l.syncDone(report.filesWritten, report.recordsMerged, report.deleted),
        );
      } else {
        _snack(context, l.syncFailed);
      }
    } catch (_) {
      if (mounted) _snack(context, l.syncFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.sync_outlined),
          title: Text(l.syncSection),
          subtitle: Text(l.syncHint),
        ),
        ListTile(
          leading: const Icon(Icons.folder_shared_outlined),
          title: Text(l.syncFolderLabel),
          subtitle: Text(
            _folder.isEmpty ? l.syncNoFolder : _folder,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: TextButton(
            onPressed: _chooseFolder,
            child: Text(l.syncChooseFolder),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.devices_outlined),
          title: Text(l.syncDevice),
          subtitle: Text(
            _device,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.history),
          title: Text(
            _last == 0 ? l.syncNever : l.syncLast(_time(context, _last)),
          ),
          subtitle: Text(
            l.syncConflictHint,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          trailing: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : TextButton.icon(
                  onPressed: _syncNow,
                  icon: const Icon(Icons.sync, size: 18),
                  label: Text(l.syncNow),
                ),
        ),
      ],
    );
  }
}
