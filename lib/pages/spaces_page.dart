import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/data_io.dart';
import '../data/database_provider.dart';
import '../data/spaces.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _createdAtText(BuildContext context, int ms) {
  if (ms <= 0) return '';
  final locale = Localizations.localeOf(context).toString();
  final date = DateFormat.yMMMd(locale)
      .add_Hm()
      .format(DateTime.fromMillisecondsSinceEpoch(ms));
  return AppLocalizations.of(context)!.createdAtLabel(date);
}

/// 空间与视图管理：
/// - 空间 = 独立数据库（硬隔离）
/// - 视图 = 跨库聚合 + 过滤（只读层）
class SpacesPage extends StatelessWidget {
  const SpacesPage({super.key});

  static const _palette = [
    0xFF5C7C6D,
    0xFF4A7DC4,
    0xFFB06A4A,
    0xFF8A5CB0,
    0xFFB08A3A,
    0xFF4AA0A8,
  ];

  Future<void> _createSpace(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    final name = await _promptName(
      context,
      title: l.newSpace,
      hint: l.spaceName,
      emptyHint: l.spaceNameEmpty,
    );
    if (name == null) return;
    await store.createSpace(
      name: name,
      color: _palette[store.spaces.length % _palette.length],
    );
  }

  Future<void> _renameSpace(BuildContext context, SpaceMeta space) async {
    final l = AppLocalizations.of(context)!;
    final name = await _promptName(
      context,
      title: l.renameSpace,
      hint: l.spaceName,
      emptyHint: l.spaceNameEmpty,
      initial: space.name,
    );
    if (name == null) return;
    await DataStore.instance.renameSpace(space.id, name);
  }

  Future<void> _deleteSpace(
      BuildContext context, SpaceMeta space) async {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    if (store.spaces.length <= 1) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.keepOneSpace)));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteSpaceTitle),
        content: Text('${space.name}\n\n${l.deleteSpaceBody}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.deleteSpace),
          ),
        ],
      ),
    );
    if (ok == true) await store.deleteSpace(space.id);
  }

  Future<void> _exportSpace(BuildContext context, SpaceMeta space) async {
    final l = AppLocalizations.of(context)!;
    try {
      final db = DataStore.instance.handleFor(space.id).db;
      final content = jsonEncode(await db.exportData());
      final ok = await saveJsonToFile(content);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? l.exportSpaceDone(space.name) : l.exportUnsupported),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.opFailed)));
      }
    }
  }

  Future<void> _showSpaceSize(BuildContext context, SpaceMeta space) async {
    final l = AppLocalizations.of(context)!;
    final bytes = await dataFileSize(space.file);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.storageUsage),
        content: Text(l.storageUsageBody(space.name, _formatBytes(bytes))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _importSpace(BuildContext context, SpaceMeta space) async {
    final l = AppLocalizations.of(context)!;
    final content = await pickAndReadJson();
    if (content == null || !context.mounted) return;
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(content);
      if (decoded is! Map ||
          decoded['app'] != 'roost' ||
          decoded['thoughts'] is! List) {
        throw const FormatException();
      }
      data = Map<String, dynamic>.from(decoded);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.importInvalid)));
      }
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.importSpace),
        content: Text(l.importSpaceBody(space.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.importSpace),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      final count =
          await DataStore.instance.handleFor(space.id).db.importData(data);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.importSpaceDone(count))));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.opFailed)));
      }
    }
  }

  Future<void> _createView(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    final result = await showDialog<_ViewDraft>(
      context: context,
      builder: (context) => _ViewEditorDialog(
        title: l.newView,
        spaces: store.spaces,
        initialName: '',
        initialSpaceIds: DataStore.instance.feature('views.cross_space')
            ? const []
            : [store.activeSpace!.id],
        initialFilter: const ViewFilter(),
        initialSort: ViewSort.day,
      ),
    );
    if (result == null) return;
    await store.createView(
      name: result.name,
      spaceIds: result.spaceIds,
      filter: result.filter,
      sort: result.sort,
    );
  }

  Future<void> _editView(BuildContext context, RoostView view) async {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    final result = await showDialog<_ViewDraft>(
      context: context,
      builder: (context) => _ViewEditorDialog(
        title: l.editView,
        spaces: store.spaces,
        initialName: view.name,
        initialSpaceIds: view.spaceIds,
        initialFilter: view.filter,
        initialSort: view.sort,
      ),
    );
    if (result == null) return;
    await store.updateView(view.copyWith(
      name: result.name,
      spaceIds: result.spaceIds,
      filter: result.filter,
      sort: result.sort,
    ));
  }

  Future<void> _deleteView(BuildContext context, RoostView view) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteViewTitle),
        content: Text(l.deleteViewBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.deleteView),
          ),
        ],
      ),
    );
    if (ok == true) await DataStore.instance.deleteView(view.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(title: Text(l.spacesTitle)),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _sectionHeader(
                    context,
                    l.spacesTitle,
                    l.newSpace,
                    () => _createSpace(context),
                  ),
                  for (final space in store.spaces)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: (space.color == null
                                  ? scheme.primary
                                  : Color(space.color!))
                              .withValues(alpha: 0.15),
                          child: Icon(
                            Icons.folder_outlined,
                            color: space.color == null
                                ? scheme.primary
                                : Color(space.color!),
                          ),
                        ),
                        title: Text(space.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              space.file,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            Text(
                              _createdAtText(context, space.createdAt),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'rename') {
                              _renameSpace(context, space);
                            } else if (value == 'delete') {
                              _deleteSpace(context, space);
                            } else if (value == 'export') {
                              _exportSpace(context, space);
                            } else if (value == 'import') {
                              _importSpace(context, space);
                            } else if (value == 'size') {
                              _showSpaceSize(context, space);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text(l.renameSpace),
                            ),
                            if (DataStore.instance.feature('data.export')) ...[
                              PopupMenuItem(
                                value: 'export',
                                child: Text(l.exportSpace),
                              ),
                              PopupMenuItem(
                                value: 'import',
                                child: Text(l.importSpace),
                              ),
                            ],
                            PopupMenuItem(
                              value: 'size',
                              child: Text(l.storageUsage),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(l.deleteSpace),
                            ),
                          ],
                        ),
                        onTap: () async {
                          await store.setActiveSpace(space.id);
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                    ),
                  if (DataStore.instance.feature('views.smart')) ...[
                  const SizedBox(height: 20),
                  _sectionHeader(
                    context,
                    l.viewsTitle,
                    l.newView,
                    () => _createView(context),
                  ),
                  for (final view in store.views)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          view.builtin
                              ? Icons.all_inclusive
                              : Icons.filter_alt_outlined,
                        ),
                        title: Text(view.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              view.spansAllSpaces
                                  ? l.allSpaces
                                  : view.spaceIds
                                      .map((id) => store.spaces
                                          .where((s) => s.id == id)
                                          .map((s) => s.name)
                                          .firstOrNull)
                                      .whereType<String>()
                                      .join(' · '),
                            ),
                            if (view.filter.isActive)
                              Text(
                                _viewFilterSummary(context, view),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                              ),
                            Text(
                              _createdAtText(context, view.createdAt),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                        onTap: () => _editView(context, view),
                        trailing: view.builtin
                            ? null
                            : PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _editView(context, view);
                                  } else if (value == 'delete') {
                                    _deleteView(context, view);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text(l.editView),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(l.deleteView),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _viewFilterSummary(BuildContext context, RoostView view) {
    final l = AppLocalizations.of(context)!;
    final f = view.filter;
    final parts = <String>[];
    if (f.starredOnly) parts.add(l.filterStarred);
    if (f.weekdays.length == 2 &&
        f.weekdays.contains(6) &&
        f.weekdays.contains(7)) {
      parts.add(l.filterWeekend);
    } else if (f.weekdays.isNotEmpty) {
      final locale = Localizations.localeOf(context).toString();
      parts.add(f.weekdays
          .map((d) => DateFormat.E(locale).format(DateTime(2024, 1, d)))
          .join(' '));
    }
    if (f.keyword.trim().isNotEmpty) parts.add('“${f.keyword.trim()}”');
    if (f.fromDay != null || f.toDay != null) {
      parts.add('${f.fromDay ?? '…'} → ${f.toDay ?? '…'}');
    }
    return l.filterSummary(parts.join(' · '));
  }

  Widget _sectionHeader(
    BuildContext context,
    String title,
    String action,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          TextButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.add, size: 18),
            label: Text(action),
          ),
        ],
      ),
    );
  }
}

class _ViewDraft {
  final String name;
  final List<String> spaceIds;
  final ViewFilter filter;
  final ViewSort sort;

  const _ViewDraft(this.name, this.spaceIds, this.filter, this.sort);
}

class _ViewEditorDialog extends StatefulWidget {
  const _ViewEditorDialog({
    required this.title,
    required this.spaces,
    required this.initialName,
    required this.initialSpaceIds,
    required this.initialFilter,
    required this.initialSort,
  });

  final String title;
  final List<SpaceMeta> spaces;
  final String initialName;
  final List<String> initialSpaceIds;
  final ViewFilter initialFilter;
  final ViewSort initialSort;

  @override
  State<_ViewEditorDialog> createState() => _ViewEditorDialogState();
}

class _ViewEditorDialogState extends State<_ViewEditorDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initialName);
  late final TextEditingController _keyword =
      TextEditingController(text: widget.initialFilter.keyword);
  late final Set<String> _spaceIds = {...widget.initialSpaceIds};
  late bool _starred = widget.initialFilter.starredOnly;
  late bool _weekend = widget.initialFilter.weekdays.length == 2 &&
      widget.initialFilter.weekdays.contains(6) &&
      widget.initialFilter.weekdays.contains(7);
  late String? _fromDay = widget.initialFilter.fromDay;
  late String? _toDay = widget.initialFilter.toDay;
  late ViewSort _sort = widget.initialSort;

  @override
  void dispose() {
    _name.dispose();
    _keyword.dispose();
    super.dispose();
  }

  Future<void> _pickDay({required bool isFrom}) async {
    final current = isFrom ? _fromDay : _toDay;
    final initial = current == null ? DateTime.now() : DateTime.parse(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1970),
      lastDate: DateTime(2200),
    );
    if (picked == null) return;
    setState(() {
      final day = DateFormat('yyyy-MM-dd').format(picked);
      if (isFrom) {
        _fromDay = day;
      } else {
        _toDay = day;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l.viewName,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (DataStore.instance.feature('views.cross_space')) ...[
              Text(l.viewSpacesHint,
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final space in widget.spaces)
                    FilterChip(
                      label: Text(space.name),
                      selected: _spaceIds.contains(space.id),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _spaceIds.add(space.id);
                        } else {
                          _spaceIds.remove(space.id);
                        }
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text(l.viewFilterHint,
                    style: Theme.of(context).textTheme.labelLarge),
                const Spacer(),
                if (_starred ||
                    _weekend ||
                    _keyword.text.trim().isNotEmpty ||
                    _fromDay != null ||
                    _toDay != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _starred = false;
                      _weekend = false;
                      _keyword.clear();
                      _fromDay = null;
                      _toDay = null;
                    }),
                    child: Text(l.clearFilter),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(l.filterWeekend),
              value: _weekend,
              onChanged: (v) => setState(() => _weekend = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(l.filterStarred),
              value: _starred,
              onChanged: (v) => setState(() => _starred = v),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ViewSort>(
              initialValue: _sort,
              decoration: InputDecoration(
                labelText: l.sortLabel,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                DropdownMenuItem(
                    value: ViewSort.day, child: Text(l.sortByDay)),
                DropdownMenuItem(
                    value: ViewSort.created, child: Text(l.sortByCreated)),
                DropdownMenuItem(
                    value: ViewSort.updated, child: Text(l.sortByUpdated)),
                DropdownMenuItem(
                    value: ViewSort.length, child: Text(l.sortByLength)),
              ],
              onChanged: (v) => setState(() => _sort = v ?? ViewSort.day),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyword,
              decoration: InputDecoration(
                labelText: l.viewKeywordLabel,
                hintText: l.viewKeywordHint,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Text(l.filterDateRange,
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDay(isFrom: true),
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(
                      _fromDay == null
                          ? '${l.filterFromDate} · ${l.filterAnyDate}'
                          : _fromDay!,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDay(isFrom: false),
                    icon: const Icon(Icons.event_available_outlined, size: 18),
                    label: Text(
                      _toDay == null
                          ? '${l.filterToDate} · ${l.filterAnyDate}'
                          : _toDay!,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l.viewNameEmpty)),
              );
              return;
            }
            Navigator.pop(
              context,
              _ViewDraft(
                name,
                _spaceIds.toList(),
                ViewFilter(
                  weekdays: _weekend ? const {6, 7} : const {},
                  starredOnly: _starred,
                  keyword: _keyword.text.trim(),
                  fromDay: _fromDay,
                  toDay: _toDay,
                ),
                _sort,
              ),
            );
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}

Future<String?> _promptName(
  BuildContext context, {
  required String title,
  required String hint,
  required String emptyHint,
  String? initial,
}) async {
  final l = AppLocalizations.of(context)!;
  final controller = TextEditingController(text: initial ?? '');
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: hint,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (v) {
          final name = v.trim();
          if (name.isNotEmpty) Navigator.pop(context, name);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(emptyHint)),
              );
              return;
            }
            Navigator.pop(context, name);
          },
          child: Text(l.save),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
