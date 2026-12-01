import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_provider.dart';
import '../markdown/markdown.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';

/// 年度回顾：把某一年的写作浓缩成一页
class YearReviewPage extends StatefulWidget {
  const YearReviewPage({super.key, this.initialYear});

  final int? initialYear;

  @override
  State<YearReviewPage> createState() => _YearReviewPageState();
}

class _YearReviewPageState extends State<YearReviewPage> {
  late int _year = widget.initialYear ?? DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('${_year} · ${l.yearReview}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() => _year--),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() => _year++),
          ),
        ],
      ),
      body: StreamBuilder<List<EntryRef>>(
        stream: DataStore.instance.watchAllLive(),
        builder: (context, snap) {
          final all = snap.data ?? const <EntryRef>[];
          final entries = all
              .where((r) =>
                  !r.entry.locked && r.entry.day.startsWith('$_year-'))
              .toList();
          if (entries.isEmpty) {
            return Center(
              child: Text(
                l.reviewEmpty,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            );
          }
          entries.sort((a, b) => a.entry.day.compareTo(b.entry.day));

          final words = entries.fold<int>(
            0,
            (sum, e) =>
                sum +
                e.entry.content.replaceAll(RegExp(r'\s+'), '').length,
          );
          final days = {for (final e in entries) e.entry.day}.toList()..sort();
          final streak = _longestStreak(days);

          final moods = <String, int>{};
          final tags = <String, int>{};
          for (final e in entries) {
            for (final t in e.tags) {
              if (t.isBuiltin) {
                moods[t.tag.name] = (moods[t.tag.name] ?? 0) + 1;
              } else if (t.isNormal) {
                tags[t.tag.name] = (tags[t.tag.name] ?? 0) + 1;
              }
            }
          }
          final monthly = List<int>.filled(12, 0);
          final hours = List<int>.filled(24, 0);
          for (final e in entries) {
            final month = int.parse(e.entry.day.substring(5, 7));
            monthly[month - 1]++;
            final h = DateTime.fromMillisecondsSinceEpoch(e.entry.createdAt).hour;
            hours[h]++;
          }
          final bestMonth = _maxIndex(monthly) + 1;
          final peakHour = _maxIndex(hours);
          final longest = entries.reduce(
            (a, b) => a.entry.content.length >= b.entry.content.length ? a : b,
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  Card(
                    color: scheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.yearReviewFor('$_year'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 24,
                            runSpacing: 12,
                            children: [
                              _stat(context, '${entries.length}',
                                  l.reviewEntries, scheme.onPrimaryContainer),
                              _stat(context, '$words', l.reviewWords,
                                  scheme.onPrimaryContainer),
                              _stat(context, '${days.length}',
                                  l.reviewActiveDays, scheme.onPrimaryContainer),
                              _stat(context, '$streak',
                                  l.reviewLongestStreak, scheme.onPrimaryContainer),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _section(
                    context,
                    l.reviewMonthly,
                    _bars(
                      context,
                      [
                        for (var i = 0; i < 12; i++)
                          (
                            DateFormat.MMM(
                                    Localizations.localeOf(context).toString())
                                .format(DateTime(_year, i + 1)),
                            monthly[i]
                          ),
                      ],
                      note: l.reviewBestMonth(bestMonth),
                    ),
                  ),
                  if (moods.isNotEmpty)
                    _section(
                      context,
                      l.reviewTopMoods,
                      _bars(
                        context,
                        _ranked(moods),
                        percentOf: entries.length,
                      ),
                    ),
                  if (tags.isNotEmpty)
                    _section(
                      context,
                      l.reviewTopTags,
                      _bars(context, _ranked(tags).take(8).toList()),
                    ),
                  _section(
                    context,
                    l.reviewPeakHour,
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '${peakHour.toString().padLeft(2, '0')}:00 – '
                        '${(peakHour + 1).toString().padLeft(2, '0')}:00',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  _section(
                    context,
                    l.reviewLongestEntry,
                    Text(
                      _preview(longest.entry.content),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _stat(
      BuildContext context, String value, String label, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color.withValues(alpha: 0.8),
              ),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _bars(
    BuildContext context,
    List<(String, int)> data, {
    int? percentOf,
    String? note,
  }) {
    final maxValue =
        data.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);
    if (maxValue == 0) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in data)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: Text(
                    item.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: item.$2 / maxValue,
                      minHeight: 8,
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${item.$2}',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              note,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
      ],
    );
  }

  List<(String, int)> _ranked(Map<String, int> counts) {
    final list = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in list) (e.key, e.value)];
  }

  int _maxIndex(List<int> values) {
    var index = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[index]) index = i;
    }
    return index;
  }

  int _longestStreak(List<String> sortedDays) {
    if (sortedDays.isEmpty) return 0;
    var best = 1;
    var cur = 1;
    var prev = DateTime.parse(sortedDays.first);
    for (var i = 1; i < sortedDays.length; i++) {
      final day = DateTime.parse(sortedDays[i]);
      if (day.difference(prev).inDays == 1) {
        cur++;
      } else {
        cur = 1;
      }
      if (cur > best) best = cur;
      prev = day;
    }
    return best;
  }
}

/// 年度回顾里的摘要：去掉 Markdown 标记，避免出现星号与井号
String _preview(String content) {
  final plain = Markdown.parse(content).plainText.replaceAll('\n', ' ');
  return plain.length > 160 ? '${plain.substring(0, 160)}…' : plain;
}
