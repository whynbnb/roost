import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_provider.dart';
import '../data/dates.dart';
import '../data/spaces.dart';
import '../data/thoughts_db.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';
import '../ui/entry_widgets.dart';
import '../ui/thought_picker.dart';
import 'calendar_manage_page.dart';

enum _TimelineFilter { all, thoughts, todos, events }

enum _ItemKind { thought, todo, event }

class _TimelineItem {
  final _ItemKind kind;
  final DateTime date;
  final ThoughtEntry? thought;
  final TodoTask? task;
  final CalendarEvent? event;
  final EventType? type;

  const _TimelineItem({
    required this.kind,
    required this.date,
    this.thought,
    this.task,
    this.event,
    this.type,
  });
}

/// 时间线：手动加入时间线的思绪 + 待办 + 日历事件，按日期倒序分组。
class TimelinePage extends StatefulWidget {
  const TimelinePage({super.key});

  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  _TimelineFilter _filter = _TimelineFilter.all;

  ThoughtsDb get _db => appDb;
  SpaceHandle get _handle =>
      DataStore.instance.handleFor(DataStore.instance.activeSpace!.id);

  Future<void> _pickDayAndAdd() async {
    final l = AppLocalizations.of(context)!;
    final thoughts = await _db.watchAllEntries().first;
    final existing = await _db.watchTimelineThoughts().first;
    final skip = {for (final t in existing) t.uid};
    final candidates = thoughts
        .where((t) => !skip.contains(t.uid))
        .toList(growable: false);
    if (!mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.todoNoThoughts)));
      return;
    }
    final picked = await showThoughtPicker(context, candidates);
    if (picked == null || !mounted) return;
    final day = await _pickDay();
    if (day == null) return;
    await _db.setThoughtTimelineDay(picked.id, day);
  }

  Future<String?> _pickDay() async {
    final l = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 20),
      lastDate: DateTime(now.year + 20),
      helpText: l.timelinePickDay,
    );
    return picked == null ? null : formatDay(picked);
  }

  Future<void> _openThought(ThoughtEntry entry) async {
    await showEntryEditor(
      context,
      existing: EntryRef(handle: _handle, entry: entry),
    );
  }

  Future<void> _removeFromTimeline(ThoughtEntry entry) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final oldDay = entry.timelineDay;
    await _db.setThoughtTimelineDay(entry.id, null);
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.timelineRemoved),
        action: SnackBarAction(
          label: l.undo,
          onPressed: () => _db.setThoughtTimelineDay(entry.id, oldDay),
        ),
      ),
    );
  }

  List<_TimelineItem> _items(
    List<ThoughtEntry> thoughts,
    List<TodoTask> tasks,
    List<CalendarEvent> events,
    Map<int, EventType> types,
  ) {
    bool visible(_TimelineFilter f) =>
        _filter == _TimelineFilter.all || _filter == f;
    final items = <_TimelineItem>[
      if (visible(_TimelineFilter.thoughts))
        for (final t in thoughts)
          if (t.timelineDay != null)
            _TimelineItem(
              kind: _ItemKind.thought,
              date: DateTime.parse(t.timelineDay!),
              thought: t,
            ),
      if (visible(_TimelineFilter.todos))
        for (final t in tasks)
          if (t.dueDate != null)
            _TimelineItem(
              kind: _ItemKind.todo,
              date: DateTime.parse(t.dueDate!),
              task: t,
            ),
      if (visible(_TimelineFilter.events))
        for (final e in events)
          if (types[e.typeId] != null)
            _TimelineItem(
              kind: _ItemKind.event,
              date: DateTime.parse(e.startDate),
              event: e,
              type: types[e.typeId],
            ),
    ];
    items.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      if (a.kind != b.kind) return a.kind.index.compareTo(b.kind.index);
      return switch (a.kind) {
        _ItemKind.thought => b.thought!.createdAt.compareTo(
          a.thought!.createdAt,
        ),
        _ItemKind.todo => ThoughtsDb.compareTasks(a.task!, b.task!),
        _ItemKind.event => (a.event!.title ?? a.type!.name).compareTo(
          b.event!.title ?? b.type!.name,
        ),
      };
    });
    return items;
  }

  String _dayLabel(BuildContext context, AppLocalizations l, DateTime day) {
    final todayDate = DateTime.parse(today());
    final diff = todayDate.difference(DateTime(day.year, day.month, day.day));
    if (diff.inDays == 0) return l.timelineToday;
    if (diff.inDays == 1) return l.timelineYesterday;
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMEd(locale).format(day);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    final tasksAndEvents =
        combineLatest2<
          List<TodoTask>,
          List<CalendarEvent>,
          (List<TodoTask>, List<CalendarEvent>)
        >(
          _db.watchTasks(),
          _db.watchEvents(),
          (tasks, events) => (tasks, events),
        );
    final typesAndThoughts =
        combineLatest2<
          List<EventType>,
          List<ThoughtEntry>,
          (List<EventType>, List<ThoughtEntry>)
        >(
          _db.watchEventTypes(),
          _db.watchTimelineThoughts(),
          (types, thoughts) => (types, thoughts),
        );
    final stream =
        combineLatest2<
          (List<TodoTask>, List<CalendarEvent>),
          (List<EventType>, List<ThoughtEntry>),
          ({
            List<TodoTask> tasks,
            List<CalendarEvent> events,
            List<EventType> types,
            List<ThoughtEntry> thoughts,
          })
        >(
          tasksAndEvents,
          typesAndThoughts,
          (a, b) => (tasks: a.$1, events: a.$2, types: b.$1, thoughts: b.$2),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.timelineTitle)),
      floatingActionButton: DataStore.instance.feature('thought.timeline')
          ? FloatingActionButton.extended(
              onPressed: _pickDayAndAdd,
              icon: const Icon(Icons.playlist_add),
              label: Text(l.timelineAdd),
            )
          : null,
      body:
          StreamBuilder<
            ({
              List<TodoTask> tasks,
              List<CalendarEvent> events,
              List<EventType> types,
              List<ThoughtEntry> thoughts,
            })
          >(
            stream: stream,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final data = snap.data;
              final items = data == null
                  ? <_TimelineItem>[]
                  : _items(data.thoughts, data.tasks, data.events, {
                      for (final t in data.types) t.id: t,
                    });

              final chips = <(_TimelineFilter, String)>[
                (_TimelineFilter.all, l.timelineFilterAll),
                (_TimelineFilter.thoughts, l.timelineFilterThoughts),
                (_TimelineFilter.todos, l.timelineFilterTodos),
                (_TimelineFilter.events, l.timelineFilterEvents),
              ];

              final groups = <String, List<_TimelineItem>>{};
              for (final item in items) {
                groups.putIfAbsent(formatDay(item.date), () => []).add(item);
              }

              return Column(
                children: [
                  SizedBox(
                    height: 52,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (final (value, label) in chips)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(label),
                              selected: _filter == value,
                              onSelected: (_) =>
                                  setState(() => _filter = value),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.timeline,
                                    size: 48,
                                    color: scheme.outline,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    l.timelineEmptyTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    l.timelineEmptyBody,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                            children: [
                              for (final entry in groups.entries) ...[
                                _DayHeader(
                                  label: _dayLabel(
                                    context,
                                    l,
                                    DateTime.parse(entry.key),
                                  ),
                                  count: entry.value.length,
                                ),
                                for (final item in entry.value)
                                  _TimelineTile(
                                    item: item,
                                    locale: Localizations.localeOf(context)
                                        .toString(),
                                    onOpenThought: item.thought == null
                                        ? null
                                        : () => _openThought(item.thought!),
                                    onRemoveThought: item.thought == null
                                        ? null
                                        : () => _removeFromTimeline(
                                            item.thought!,
                                          ),
                                    onToggleTask: item.task == null
                                        ? null
                                        : () => _db.setTaskDone(
                                            item.task!.id,
                                            item.task!.doneAt == null,
                                          ),
                                    onOpenEvent: item.event == null
                                        ? null
                                        : () =>
                                              CalendarManagePage.showEventDialog(
                                                context,
                                                type: item.type!,
                                                existing: item.event!,
                                              ),
                                  ),
                              ],
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Row(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Expanded(child: Divider(color: scheme.outlineVariant)),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
    required this.item,
    required this.locale,
    this.onOpenThought,
    this.onRemoveThought,
    this.onToggleTask,
    this.onOpenEvent,
  });

  final _TimelineItem item;
  final String locale;
  final VoidCallback? onOpenThought;
  final VoidCallback? onRemoveThought;
  final VoidCallback? onToggleTask;
  final VoidCallback? onOpenEvent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    switch (item.kind) {
      case _ItemKind.thought:
        final t = item.thought!;
        final firstLine = t.content
            .split('\n')
            .firstWhere(
              (line) => line.trim().isNotEmpty,
              orElse: () => t.content,
            );
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: scheme.primaryContainer,
              child: Icon(
                Icons.notes,
                size: 16,
                color: scheme.onPrimaryContainer,
              ),
            ),
            title: Text(
              firstLine.replaceAll(RegExp(r'^#+\s*'), ''),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: t.content.contains('\n')
                ? Text(
                    t.content.split('\n').skip(1).join(' ').trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat.Hm(locale)
                      .format(DateTime.fromMillisecondsSinceEpoch(t.createdAt)),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: '',
                  onSelected: (v) {
                    if (v == 'open') onOpenThought?.call();
                    if (v == 'remove') onRemoveThought?.call();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'open',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 20),
                          const SizedBox(width: 12),
                          Text(l.edit),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Row(
                        children: [
                          Icon(Icons.timeline, size: 20, color: scheme.error),
                          const SizedBox(width: 12),
                          Text(
                            l.timelineRemove,
                            style: TextStyle(color: scheme.error),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            onTap: onOpenThought,
          ),
        );

      case _ItemKind.todo:
        final task = item.task!;
        final done = task.doneAt != null;
        return Card(
          child: ListTile(
            leading: Checkbox(
              shape: const CircleBorder(),
              value: done,
              onChanged: (_) => onToggleTask?.call(),
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    task.title,
                    overflow: TextOverflow.ellipsis,
                    style: done
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: scheme.onSurfaceVariant,
                          )
                        : null,
                  ),
                ),
                if (task.priority > 0) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.priority_high,
                    size: 16,
                    color: task.priority == 2
                        ? scheme.error
                        : Colors.orange.shade700,
                  ),
                ],
              ],
            ),
            subtitle: task.note.isEmpty
                ? null
                : Text(
                    task.note.replaceAll('\n', ' '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
            onTap: onToggleTask,
          ),
        );

      case _ItemKind.event:
        final e = item.event!;
        final type = item.type!;
        final color = Color(type.color);
        final title = (e.title == null || e.title!.isEmpty)
            ? type.name
            : e.title!;
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: color.withValues(alpha: 0.16),
              child: type.glyph != null && type.glyph!.isNotEmpty
                  ? Text(
                      type.glyph!,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    )
                  : Icon(Icons.circle, size: 10, color: color),
            ),
            title: Text(title, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              type.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: color),
            ),
            trailing: e.recurrence != EventRecurrence.none
                ? Icon(Icons.repeat, size: 16, color: scheme.onSurfaceVariant)
                : null,
            onTap: onOpenEvent,
          ),
        );
    }
  }
}
