import 'package:flutter/material.dart';

import '../data/database_provider.dart';
import '../data/spaces.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';
import '../settings/app_settings.dart';
import '../ui/entry_widgets.dart';

/// 全局搜索：跨全部子库检索思绪。
/// - 可切换“当前库 / 全部库”
/// - 可把归档与回收站并入结果
/// - 私密思绪始终排除
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.initialSpace});

  /// 非空时默认只搜这个库（仍可切换到全部）
  final SpaceMeta? initialSpace;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  String _query = '';
  bool _allSpaces = true;
  bool _includeArchived = false;
  bool _includeTrash = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialSpace != null) {
      _allSpaces = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    AppSettings.instance.addSearchHistory(q);
    setState(() => _query = q);
  }

  void _useHistory(String value) {
    _controller.text = value;
    _controller.selection =
        TextSelection.collapsed(offset: value.length);
    setState(() => _query = value);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.searchHint,
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v),
          onSubmitted: _submit,
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: l.cancel,
              onPressed: () {
                _controller.clear();
                setState(() => _query = '');
                _focus.requestFocus();
              },
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text(l.searchAllSpacesChip),
                      selected: _allSpaces,
                      onSelected: (_) => setState(() => _allSpaces = true),
                    ),
                    ChoiceChip(
                      label: Text(l.searchCurrentSpaceChip),
                      selected: !_allSpaces,
                      onSelected: (_) => setState(() => _allSpaces = false),
                    ),
                    FilterChip(
                      label: Text(l.searchIncludeArchived),
                      selected: _includeArchived,
                      onSelected: (v) =>
                          setState(() => _includeArchived = v),
                    ),
                    FilterChip(
                      label: Text(l.searchIncludeTrash),
                      selected: _includeTrash,
                      onSelected: (v) => setState(() => _includeTrash = v),
                    ),
                  ],
                ),
              ),
              if (!_allSpaces && store.activeSpace != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(Icons.folder_outlined,
                          size: 14, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(
                        l.searchInSpace(store.activeSpace!.name),
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.lock_outline,
                          size: 13, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l.searchLockedExcluded,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _query.trim().isEmpty
                    ? _history(context)
                    : _results(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _history(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final history = AppSettings.instance.searchHistory;
    if (history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search,
                size: 48,
                color: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant
                    .withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
              Text(
                l.searchEmptyHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Text(l.searchHistoryTitle,
                style: Theme.of(context).textTheme.titleSmall),
            const Spacer(),
            TextButton(
              onPressed: () => setState(
                  () => AppSettings.instance.clearSearchHistory()),
              child: Text(l.searchClearHistory),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final q in history)
              ActionChip(
                avatar: const Icon(Icons.history, size: 16),
                label: Text(q),
                onPressed: () => _useHistory(q),
              ),
          ],
        ),
      ],
    );
  }

  Widget _results(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final store = DataStore.instance;
    return StreamBuilder<List<EntryRef>>(
      stream: store.watchSearchAll(
        query: _query,
        includeArchived: _includeArchived,
        includeTrash: _includeTrash,
        spaceId: _allSpaces ? null : store.activeSpace?.id,
      ),
      builder: (context, snap) {
        final items = snap.data ?? const <EntryRef>[];
        if (snap.connectionState == ConnectionState.waiting && items.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (items.isEmpty) {
          return Center(
            child: Text(
              l.searchNoResults,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          );
        }
        final rows = <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              l.searchResultsCount(items.length),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ];
        String? lastDay;
        for (final ref in items) {
          if (ref.entry.day != lastDay) {
            lastDay = ref.entry.day;
            rows.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Text(
                  ref.entry.day,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
              ),
            );
          }
          rows.add(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: EntryCard(
                ref: ref,
                showSpace: true,
                highlight: _query,
                onTap: () {
                  AppSettings.instance.addSearchHistory(_query);
                  showEntryEditor(context, existing: ref);
                },
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: rows,
        );
      },
    );
  }
}
