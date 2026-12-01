import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_provider.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';
import '../ui/entry_widgets.dart';

/// 收藏视图：汇总所有空间的星标思绪（仅活跃），按天分组
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.favoritesTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: StreamBuilder<List<EntryRef>>(
            stream: DataStore.instance.watchStarredAll(),
            builder: (context, snap) {
              final entries = snap.data ?? const <EntryRef>[];
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (entries.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l.emptyFavoritesHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                );
              }
              // 按天分组
              final groups = <String, List<EntryRef>>{};
              for (final e in entries) {
                groups.putIfAbsent(e.entry.day, () => []).add(e);
              }
              final days = groups.keys.toList();
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
                        child: Text(
                          DateFormat.yMMMd(
                                  Localizations.localeOf(context).toString())
                              .format(date),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ),
                      for (final e in dayEntries)
                        EntryCard(
                          ref: e,
                          showSpace: true,
                          onTap: () => showEntryEditor(context, existing: e),
                          onLongPress: () => showEntryActions(context, e),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
