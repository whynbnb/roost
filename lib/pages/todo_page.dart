import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_provider.dart';
import '../data/dates.dart';
import '../data/thoughts_db.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';
import '../ui/entry_widgets.dart';
import '../ui/thought_picker.dart';

enum _TodoFilter { open, done, all }

/// 独立待办清单：截止日、优先级、完成状态，可关联一条思绪。
/// 与日历事件解耦，数据保存在当前空间自己的 todos 表里。
class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  _TodoFilter _filter = _TodoFilter.open;

  ThoughtsDb get _db => appDb;

  Future<void> _edit(TodoTask? task, List<ThoughtEntry> thoughts) async {
    final result = await showDialog<_TaskDraft>(
      context: context,
      builder: (_) => _TaskEditorDialog(
        task: task,
        thoughts: thoughts,
        existingThought: task?.thoughtUid == null
            ? null
            : thoughts.where((t) => t.uid == task!.thoughtUid).firstOrNull,
      ),
    );
    if (result == null || !mounted) return;
    if (task == null) {
      await _db.createTask(
        title: result.title,
        note: result.note,
        dueDate: result.dueDate,
        priority: result.priority,
        remind: result.remind,
        thoughtUid: result.thoughtUid,
      );
    } else {
      await _db.updateTask(
        task.id,
        title: result.title,
        note: result.note,
        dueDate: result.dueDate,
        priority: result.priority,
        remind: result.remind,
        thoughtUid: result.thoughtUid,
      );
    }
  }

  Future<void> _delete(TodoTask task) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await _db.deleteTask(task.id);
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.todoDeleted),
        action: SnackBarAction(
          label: l.undo,
          onPressed: () => _db.createTask(
            title: task.title,
            note: task.note,
            dueDate: task.dueDate,
            priority: task.priority,
            remind: task.remind,
            thoughtUid: task.thoughtUid,
          ),
        ),
      ),
    );
  }

  String? _dueLabel(BuildContext context, AppLocalizations l, TodoTask task) {
    final due = task.dueDate;
    if (due == null) return null;
    final date = DateTime.parse(due);
    if (task.doneAt != null) {
      return DateFormat.MMMd(Localizations.localeOf(context).toString())
          .format(date);
    }
    final diff = date.difference(DateTime.parse(today())).inDays;
    if (diff < 0) return l.todoOverdueDays(-diff);
    if (diff == 0) return l.todoDueToday;
    return DateFormat.MMMd(Localizations.localeOf(context).toString())
        .format(date);
  }

  Color _dueColor(ColorScheme scheme, TodoTask task) {
    if (task.doneAt != null) return scheme.onSurfaceVariant;
    final due = task.dueDate;
    if (due == null) return scheme.onSurfaceVariant;
    final diff = DateTime.parse(due).difference(DateTime.parse(today())).inDays;
    if (diff < 0) return scheme.error;
    if (diff == 0) return Colors.orange.shade700;
    return scheme.onSurfaceVariant;
  }

  IconData _priorityIcon(int priority) => switch (priority) {
    2 => Icons.priority_high,
    1 => Icons.flag_outlined,
    _ => Icons.drag_handle,
  };

  Color _priorityColor(ColorScheme scheme, int priority) => switch (priority) {
    2 => scheme.error,
    1 => Colors.orange.shade700,
    _ => scheme.outline,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.todosTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final thoughts = await _db.watchAllEntries().first;
          if (context.mounted) await _edit(null, thoughts);
        },
        icon: const Icon(Icons.add),
        label: Text(l.todoNew),
      ),
      body: StreamBuilder<List<TodoTask>>(
        stream: _db.watchTasks(),
        builder: (context, taskSnap) {
          if (taskSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<List<ThoughtEntry>>(
            stream: _db.watchThoughtIndex(),
            builder: (context, thoughtSnap) {
              final thoughts = thoughtSnap.data ?? const <ThoughtEntry>[];
              final byUid = {for (final t in thoughts) t.uid: t};
              final all = taskSnap.data ?? const <TodoTask>[];
              final tasks = all.where((t) {
                return switch (_filter) {
                  _TodoFilter.open => t.doneAt == null,
                  _TodoFilter.done => t.doneAt != null,
                  _TodoFilter.all => true,
                };
              }).toList();

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: SegmentedButton<_TodoFilter>(
                      segments: [
                        ButtonSegment(
                          value: _TodoFilter.open,
                          label: Text(l.todoFilterOpen),
                          icon: const Icon(Icons.radio_button_unchecked),
                        ),
                        ButtonSegment(
                          value: _TodoFilter.done,
                          label: Text(l.todoFilterDone),
                          icon: const Icon(Icons.check_circle_outline),
                        ),
                        ButtonSegment(
                          value: _TodoFilter.all,
                          label: Text(l.todoFilterAll),
                          icon: const Icon(Icons.list),
                        ),
                      ],
                      selected: {_filter},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) =>
                          setState(() => _filter = s.first),
                    ),
                  ),
                  Expanded(
                    child: tasks.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 48,
                                  color: scheme.outline,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _filter == _TodoFilter.done
                                      ? l.todoDoneTitle
                                      : l.todoEmptyTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  l.todoEmptyBody,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                            itemCount: tasks.length,
                            itemBuilder: (context, index) {
                              final task = tasks[index];
                              final linked = task.thoughtUid == null
                                  ? null
                                  : byUid[task.thoughtUid!];
                              final due = _dueLabel(context, l, task);
                              final done = task.doneAt != null;
                              return Card(
                                child: ListTile(
                                  leading: Checkbox(
                                    shape: const CircleBorder(),
                                    value: done,
                                    onChanged: (v) =>
                                        _db.setTaskDone(task.id, v ?? false),
                                  ),
                                  title: Text(
                                    task.title,
                                    style: done
                                        ? TextStyle(
                                            decoration:
                                                TextDecoration.lineThrough,
                                            color: scheme.onSurfaceVariant,
                                          )
                                        : null,
                                  ),
                                  subtitle:
                                      (due == null &&
                                          task.note.isEmpty &&
                                          linked == null)
                                      ? null
                                      : Wrap(
                                          spacing: 10,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            if (due != null)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.event,
                                                    size: 14,
                                                    color: _dueColor(
                                                      scheme,
                                                      task,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    due,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: _dueColor(
                                                        scheme,
                                                        task,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            if (task.remind &&
                                                task.dueDate != null &&
                                                !done)
                                              Icon(Icons.notifications_none,
                                                  size: 14,
                                                  color: scheme
                                                      .onSurfaceVariant),
                                            if (linked != null)
                                              InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                onTap: () => showEntryEditor(
                                                  context,
                                                  existing: EntryRef(
                                                    handle: DataStore.instance
                                                        .handleFor(
                                                          DataStore
                                                              .instance
                                                              .activeSpace!
                                                              .id,
                                                        ),
                                                    entry: linked,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.link,
                                                      size: 14,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    ConstrainedBox(
                                                      constraints:
                                                          const BoxConstraints(
                                                            maxWidth: 260,
                                                          ),
                                                      child: Text(
                                                        linked.content
                                                            .replaceAll(
                                                              '\n',
                                                              ' ',
                                                            ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: scheme
                                                              .onSurfaceVariant,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            if (task.thoughtUid != null &&
                                                linked == null)
                                              Text(
                                                l.todoLinkMissing,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: scheme.outline,
                                                ),
                                              ),
                                            if (task.note.isNotEmpty)
                                              Text(
                                                task.note.replaceAll('\n', ' '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                          ],
                                        ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (task.priority > 0)
                                        Icon(
                                          _priorityIcon(task.priority),
                                          size: 18,
                                          color: _priorityColor(
                                            scheme,
                                            task.priority,
                                          ),
                                        ),
                                      PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') {
                                            _edit(task, thoughts);
                                          } else if (value == 'delete') {
                                            _delete(task);
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.edit_outlined,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 12),
                                                Text(l.todoEdit),
                                              ],
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.delete_outline,
                                                  size: 20,
                                                  color: scheme.error,
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  l.todoDelete,
                                                  style: TextStyle(
                                                    color: scheme.error,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  onTap: () => _edit(task, thoughts),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TaskDraft {
  final String title;
  final String note;
  final String? dueDate;
  final int priority;
  final bool remind;
  final String? thoughtUid;

  const _TaskDraft({
    required this.title,
    required this.note,
    required this.dueDate,
    required this.priority,
    required this.remind,
    required this.thoughtUid,
  });
}

class _TaskEditorDialog extends StatefulWidget {
  const _TaskEditorDialog({
    required this.task,
    required this.thoughts,
    required this.existingThought,
  });

  final TodoTask? task;
  final List<ThoughtEntry> thoughts;
  final ThoughtEntry? existingThought;

  @override
  State<_TaskEditorDialog> createState() => _TaskEditorDialogState();
}

class _TaskEditorDialogState extends State<_TaskEditorDialog> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  String? _dueDate;
  late int _priority;
  late bool _remind;
  ThoughtEntry? _thought;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _note = TextEditingController(text: t?.note ?? '');
    _dueDate = t?.dueDate;
    _priority = t?.priority ?? 0;
    _remind = t?.remind ?? false;
    _thought = widget.existingThought;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate == null ? now : DateTime.parse(_dueDate!),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() => _dueDate = formatDay(picked));
    }
  }

  Future<void> _pickThought() async {
    final picked = await showThoughtPicker(context, widget.thoughts);
    if (picked != null) setState(() => _thought = picked);
  }

  void _submit() {
    final l = AppLocalizations.of(context)!;
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.todoTitleRequired)));
      return;
    }
    Navigator.pop(
      context,
      _TaskDraft(
        title: title,
        note: _note.text.trim(),
        dueDate: _dueDate,
        priority: _priority,
        remind: _dueDate != null && _remind,
        thoughtUid: _thought?.uid,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final due = _dueDate == null
        ? null
        : DateFormat.yMMMd(Localizations.localeOf(context).toString())
              .format(DateTime.parse(_dueDate!));
    return AlertDialog(
      title: Text(widget.task == null ? l.todoNew : l.todoEdit),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _title,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l.todoTitleLabel,
                  hintText: l.todoTitleHint,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: l.todoNoteLabel,
                  hintText: l.todoNoteHint,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l.todoPriorityLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(value: 0, label: Text(l.todoPriorityNormal)),
                  ButtonSegment(value: 1, label: Text(l.todoPriorityImportant)),
                  ButtonSegment(value: 2, label: Text(l.todoPriorityUrgent)),
                ],
                selected: {_priority},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _priority = s.first),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.event, size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      due ?? l.todoNoDue,
                      style: TextStyle(
                        color: _dueDate == null
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      tooltip: l.todoNoDue,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() {
                        _dueDate = null;
                        _remind = false;
                      }),
                    ),
                  TextButton(onPressed: _pickDue, child: Text(l.todoDue)),
                ],
              ),
              if (_dueDate != null &&
                  DataStore.instance.feature('calendar.reminders'))
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.notifications_none,
                      size: 20, color: scheme.onSurfaceVariant),
                  title: Text(l.todoRemind),
                  subtitle: Text(l.todoRemindHint),
                  value: _remind,
                  onChanged: (v) => setState(() => _remind = v),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.link, size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _thought == null
                          ? l.todoNoLink
                          : _thought!.content.replaceAll('\n', ' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _thought == null
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (_thought != null)
                    IconButton(
                      tooltip: l.todoUnlink,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _thought = null),
                    ),
                  TextButton(
                    onPressed: _pickThought,
                    child: Text(l.todoChooseThought),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}
