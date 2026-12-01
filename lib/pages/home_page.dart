import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_provider.dart';
import '../data/thoughts_db.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';
import '../ui/entry_widgets.dart';
import '../ui/tag_view.dart';
import '../ui/vault_switcher.dart';
import 'favorites_page.dart';
import 'search_page.dart';
import 'settings_page.dart';
import 'spaces_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _query = '';
  String? _filterTag;

  Future<void> _showViewPicker() async {
    final store = DataStore.instance;
    final l = AppLocalizations.of(context)!;
    final picked = await showModalBottomSheet<Object>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l.viewsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final view in store.views)
                    ListTile(
                      leading: Icon(
                        view.builtin ? Icons.all_inclusive : Icons.filter_alt_outlined,
                        color: view.id == store.activeView?.id
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      title: Text(view.name),
                      subtitle: Text(
                        view.spansAllSpaces
                            ? l.allSpaces
                            : view.spaceIds
                                .map((id) => store.spaces
                                    .where((s) => s.id == id)
                                    .map((s) => s.name)
                                    .firstOrNull)
                                .whereType<String>()
                                .join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: view.id == store.activeView?.id
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(context, view),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.tune),
              title: Text(l.manageViews),
              onTap: () => Navigator.pop(context, 'manage'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked is RoostView) {
      await store.setActiveView(picked.id);
      if (mounted) setState(() {});
    } else if (picked == 'manage') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SpacesPage()),
      );
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 720;
    final contentWidth = width > 1200
        ? 720.0
        : width > 720
            ? 560.0
            : double.infinity;
    final store = DataStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final activeView = store.activeView;
        return Scaffold(
          appBar: AppBar(
            leading: appBarSpaceSwitcher(context),
            title: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _showViewPicker,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        activeView?.name ?? l.navHome,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                tooltip: l.searchTitle,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SearchPage()),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.tune),
                tooltip: l.manageViews,
                onPressed: _showViewPicker,
              ),
              IconButton(
                icon: const Icon(Icons.star_outline),
                tooltip: l.favoritesTitle,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FavoritesPage()),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: l.newThought,
                onPressed: () => showEntryEditor(
                  context,
                  initialSpace: store.activeSpace,
                ),
              ),
              if (!wide)
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: l.navSettings,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () =>
                showEntryEditor(context, initialSpace: store.activeSpace),
            tooltip: l.newThought,
            child: const Icon(Icons.edit_outlined),
          ),
          body: Center(
            child: SizedBox(
              width: contentWidth,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: SearchBar(
                      hintText: l.searchHint,
                      leading: const Icon(Icons.search),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<List<EntryRef>>(
                      stream: activeView == null
                          ? Stream.value(const [])
                          : store.watchView(activeView),
                      builder: (context, snap) {
                        final all = snap.data ?? const <EntryRef>[];
                        if (snap.connectionState == ConnectionState.waiting &&
                            all.isEmpty) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        // 关键词：非空时排除私密；标签按名称过滤
                        final query = _query.trim().toLowerCase();
                        final entries = all.where((r) {
                          if (query.isNotEmpty &&
                              (r.entry.locked ||
                                  !r.entry.content
                                      .toLowerCase()
                                      .contains(query))) {
                            return false;
                          }
                          if (_filterTag != null &&
                              !r.tags
                                  .any((t) => t.tag.name == _filterTag)) {
                            return false;
                          }
                          return true;
                        }).toList();

                        // 心情筛选（内置组）来自当前视图内的条目
                        final moods = <String, (Tag, int)>{};
                        for (final r in all) {
                          for (final t in r.tags) {
                            if (!t.isBuiltin) continue;
                            final cur = moods[t.tag.name];
                            moods[t.tag.name] =
                                (t.tag, (cur?.$2 ?? 0) + 1);
                          }
                        }

                        return Column(
                          children: [
                            if (moods.isNotEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 0),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        for (final item in moods.entries)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(right: 8),
                                            child: FilterChip(
                                              label: Text(item.key),
                                              selected:
                                                  _filterTag == item.key,
                                              avatar: TagIcon(
                                                tag: item.value.$1,
                                                size: 16,
                                                fallback: Icons.mood,
                                              ),
                                              onSelected: (sel) => setState(
                                                  () => _filterTag =
                                                      sel ? item.key : null),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: entries.isEmpty
                                  ? Center(
                                      child: Text(
                                        l.emptyThoughts,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    )
                                  : _buildList(entries, activeView),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildList(List<EntryRef> entries, RoostView? view) {
    final l = AppLocalizations.of(context)!;
    // 按天分组
    final groups = <String, List<EntryRef>>{};
    for (final e in entries) {
      groups.putIfAbsent(e.entry.day, () => []).add(e);
    }
    final days = groups.keys.toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: days.length,
      itemBuilder: (context, i) {
        final day = days[i];
        final dayEntries = groups[day]!;
        final date = DateTime.parse(day);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Row(
                children: [
                  Text(
                    DateFormat.yMMMd(
                            Localizations.localeOf(context).toString())
                        .format(date),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.entriesCount(dayEntries.length),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            for (final e in dayEntries)
              EntryCard(
                ref: e,
                showSpace: view?.spansAllSpaces ?? true,
                onTap: () => showEntryEditor(context, existing: e),
                onLongPress: () => showEntryActions(context, e),
              ),
          ],
        );
      },
    );
  }
}
