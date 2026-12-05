import 'package:flutter/material.dart';

import '../data/database_provider.dart';
import '../data/features.dart';
import '../data/reminders.dart';
import '../l10n/app_localizations.dart';

/// 功能开关面板：只作用于当前数据库（空间）。
///
/// 存储是每个子库自己的 key-value 表，目录只是 UI 元数据；
/// 目录之外的键也会列在「自定义开关」里，可继续增删。
class FeatureFlagsPanel extends StatelessWidget {
  const FeatureFlagsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final space = store.activeSpace;
        if (space == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final values = store.featureValuesFor(space.id);
        final known = {for (final f in featureCatalog) f.key};
        final custom = [
          for (final e in values.entries)
            if (!known.contains(e.key)) e,
        ]..sort((a, b) => a.key.compareTo(b.key));

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l.featuresTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  l.featuresHint(space.name),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                for (final group in FeatureGroup.values) ...[
                  _GroupSection(
                    group: group,
                    spaceId: space.id,
                    values: values,
                  ),
                  const SizedBox(height: 16),
                ],
                _CustomSection(spaceId: space.id, entries: custom),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GroupSection extends StatelessWidget {
  const _GroupSection({
    required this.group,
    required this.spaceId,
    required this.values,
  });

  final FeatureGroup group;
  final String spaceId;
  final Map<String, String> values;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final items = featureCatalog.where((f) => f.group == group).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(_groupIcon(group), size: 18),
            const SizedBox(width: 6),
            Text(_groupTitle(l, group),
                style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 6),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _FeatureSwitch(
                  def: items[i],
                  spaceId: spaceId,
                  value: parseFeatureValue(
                    values[items[i].key],
                    items[i].key,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureSwitch extends StatelessWidget {
  const _FeatureSwitch({
    required this.def,
    required this.spaceId,
    required this.value,
  });

  final FeatureDef def;
  final String spaceId;
  final bool value;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final (title, desc) = _featureText(l, def.key);
    return SwitchListTile(
      dense: true,
      title: Text(title),
      subtitle: Text(desc),
      value: value,
      onChanged: def.core
          ? null
          : (v) async {
              await DataStore.instance.setFeature(
                def.key,
                v,
                spaceId: spaceId,
              );
              // 日历/提醒开关变化后立刻重排通知
              if (def.key == 'calendar.reminders' ||
                  def.key == 'module.calendar') {
                await ReminderService.instance.syncAll();
              }
            },
    );
  }
}

class _CustomSection extends StatelessWidget {
  const _CustomSection({required this.spaceId, required this.entries});

  final String spaceId;
  final List<MapEntry<String, String>> entries;

  Future<void> _add(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final key = TextEditingController();
    final value = TextEditingController(text: '1');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.featuresAddCustom),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: key,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l.featuresCustomKey,
                hintText: l.featuresCustomKeyHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: value,
              decoration: InputDecoration(
                labelText: l.featuresCustomValue,
                hintText: l.featuresCustomValueHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (key.text.trim().isEmpty || value.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(context, true);
            },
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (saved == true) {
      await DataStore.instance.setFeatureValue(
        key.text.trim(),
        value.text.trim(),
        spaceId: spaceId,
      );
    }
    key.dispose();
    value.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.code, size: 18),
            const SizedBox(width: 6),
            Text(l.featuresCustomTitle,
                style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l.featuresCustomHint,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 6),
        Card(
          child: Column(
            children: [
              for (final e in entries) ...[
                SwitchListTile(
                  dense: true,
                  title: Text(e.key),
                  subtitle: Text(e.value),
                  value: parseFeatureValue(e.value, e.key),
                  onChanged: (v) => DataStore.instance.setFeatureValue(
                    e.key,
                    v ? '1' : '0',
                    spaceId: spaceId,
                  ),
                  secondary: IconButton(
                    tooltip: l.featuresDeleteCustom,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => DataStore.instance.removeFeature(
                      e.key,
                      spaceId: spaceId,
                    ),
                  ),
                ),
                const Divider(height: 1),
              ],
              ListTile(
                dense: true,
                leading: const Icon(Icons.add),
                title: Text(l.featuresAddCustom),
                onTap: () => _add(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _groupTitle(AppLocalizations l, FeatureGroup group) => switch (group) {
      FeatureGroup.navigation => l.featuresGroupNavigation,
      FeatureGroup.thoughts => l.featuresGroupThoughts,
      FeatureGroup.organize => l.featuresGroupOrganize,
      FeatureGroup.calendar => l.featuresGroupCalendar,
      FeatureGroup.insights => l.featuresGroupInsights,
      FeatureGroup.data => l.featuresGroupData,
      FeatureGroup.security => l.featuresGroupSecurity,
    };

IconData _groupIcon(FeatureGroup group) => switch (group) {
      FeatureGroup.navigation => Icons.explore_outlined,
      FeatureGroup.thoughts => Icons.psychology_alt_outlined,
      FeatureGroup.organize => Icons.sell_outlined,
      FeatureGroup.calendar => Icons.calendar_month_outlined,
      FeatureGroup.insights => Icons.insights_outlined,
      FeatureGroup.data => Icons.storage_outlined,
      FeatureGroup.security => Icons.lock_outline,
    };

(String, String) _featureText(AppLocalizations l, String key) =>
    switch (key) {
      'module.timeline' => (l.fModuleTimeline, l.fModuleTimelineDesc),
      'module.todos' => (l.fModuleTodos, l.fModuleTodosDesc),
      'module.tags' => (l.fModuleTags, l.fModuleTagsDesc),
      'module.calendar' => (l.fModuleCalendar, l.fModuleCalendarDesc),
      'module.insights' => (l.fModuleInsights, l.fModuleInsightsDesc),
      'module.wander' => (l.fModuleWander, l.fModuleWanderDesc),
      'thought.search' => (l.fThoughtSearch, l.fThoughtSearchDesc),
      'thought.favorites' => (l.fThoughtFavorites, l.fThoughtFavoritesDesc),
      'thought.pin' => (l.fThoughtPin, l.fThoughtPinDesc),
      'thought.batch' => (l.fThoughtBatch, l.fThoughtBatchDesc),
      'thought.attachments' =>
        (l.fThoughtAttachments, l.fThoughtAttachmentsDesc),
      'thought.comments' => (l.fThoughtComments, l.fThoughtCommentsDesc),
      'thought.reactions' => (l.fThoughtReactions, l.fThoughtReactionsDesc),
      'thought.templates' => (l.fThoughtTemplates, l.fThoughtTemplatesDesc),
      'thought.markdown' => (l.fThoughtMarkdown, l.fThoughtMarkdownDesc),
      'thought.drafts' => (l.fThoughtDrafts, l.fThoughtDraftsDesc),
      'thought.lock' => (l.fThoughtLock, l.fThoughtLockDesc),
      'thought.archive' => (l.fThoughtArchive, l.fThoughtArchiveDesc),
      'thought.trash' => (l.fThoughtTrash, l.fThoughtTrashDesc),
      'thought.move' => (l.fThoughtMove, l.fThoughtMoveDesc),
      'thought.timeline' =>
        (l.fThoughtTimeline, l.fThoughtTimelineDesc),
      'tags.advanced' => (l.fTagsAdvanced, l.fTagsAdvancedDesc),
      'views.smart' => (l.fViewsSmart, l.fViewsSmartDesc),
      'views.cross_space' => (l.fViewsCrossSpace, l.fViewsCrossSpaceDesc),
      'calendar.reminders' =>
        (l.fCalendarReminders, l.fCalendarRemindersDesc),
      'calendar.lunar' => (l.fCalendarLunar, l.fCalendarLunarDesc),
      'calendar.recurring' =>
        (l.fCalendarRecurring, l.fCalendarRecurringDesc),
      'review.yearly' => (l.fReviewYearly, l.fReviewYearlyDesc),
      'data.export' => (l.fDataExport, l.fDataExportDesc),
      'data.backup' => (l.fDataBackup, l.fDataBackupDesc),
      'data.sync' => (l.fDataSync, l.fDataSyncDesc),
      'security.lock' => (l.fSecurityLock, l.fSecurityLockDesc),
      _ => (key, key),
    };
