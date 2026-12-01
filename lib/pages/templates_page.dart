import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/thoughts_db.dart';
import '../data/database_provider.dart';
import '../data/spaces.dart';
import '../l10n/app_localizations.dart';

String _createdAtText(BuildContext context, int ms) {
  final locale = Localizations.localeOf(context).toString();
  final date = DateFormat.yMMMd(locale)
      .add_Hm()
      .format(DateTime.fromMillisecondsSinceEpoch(ms));
  return AppLocalizations.of(context)!.createdAtLabel(date);
}

/// 写作模板管理页：列表 + 新建/编辑/删除 + 上移下移排序
class TemplatesPage extends StatelessWidget {
  const TemplatesPage({super.key, this.handle});

  /// 指定空间；为空则使用当前空间
  final SpaceHandle? handle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final db = (handle ?? DataStore.instance.activeHandle).db;
    return Scaffold(
      appBar: AppBar(title: Text(l.manageTemplates)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTemplateEditor(context, db: db),
        icon: const Icon(Icons.add),
        label: Text(l.newTemplate),
      ),
      body: StreamBuilder<List<EntryTemplate>>(
        stream: db.watchEntryTemplates(),
        builder: (context, snap) {
          final templates = snap.data ?? const <EntryTemplate>[];
          if (templates.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l.templatesEmpty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: templates.length,
                itemBuilder: (context, i) {
                  final t = templates[i];
                  final preview = t.content.trim();
                  return Card(
                    child: ListTile(
                      title: Text(t.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (preview.isNotEmpty)
                            Text(
                              preview,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 2),
                          Text(
                            _createdAtText(context, t.createdAt),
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
                      onTap: () => showTemplateEditor(context, existing: t, db: db),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.keyboard_arrow_up),
                            tooltip: l.moveUp,
                            onPressed: i == 0
                                ? null
                                : () => db.moveEntryTemplate(t.id, -1),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.keyboard_arrow_down),
                            tooltip: l.moveDown,
                            onPressed: i == templates.length - 1
                                ? null
                                : () => db.moveEntryTemplate(t.id, 1),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline),
                            tooltip: l.delete,
                            onPressed: () => _confirmDelete(context, t, db),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, EntryTemplate t, ThoughtsDb db) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteTemplateTitle),
        content: Text(t.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await db.deleteEntryTemplate(t.id);
  }
}

/// 新建/编辑模板对话框
Future<void> showTemplateEditor(
  BuildContext context, {
  EntryTemplate? existing,
  ThoughtsDb? db,
}) async {
  final l = AppLocalizations.of(context)!;
  final target = db ?? DataStore.instance.activeDb;
  final isCreate = existing == null;
  final nameController = TextEditingController(text: existing?.name ?? '');
  final contentController =
      TextEditingController(text: existing?.content ?? '');
  String? nameError;
  String? contentError;

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(isCreate ? l.newTemplate : l.editTemplate),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                autofocus: isCreate,
                decoration: InputDecoration(
                  labelText: l.templateName,
                  border: const OutlineInputBorder(),
                  errorText: nameError,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: contentController,
                minLines: 4,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: l.templateContent,
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                  errorText: contentError,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.templateHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              final content = contentController.text;
              setState(() {
                nameError = name.isEmpty ? l.templateNameEmpty : null;
                contentError =
                    content.trim().isEmpty ? l.templateContentEmpty : null;
              });
              if (nameError != null || contentError != null) return;
              Navigator.pop(context, true);
            },
            child: Text(l.save),
          ),
        ],
      ),
    ),
  );

  if (ok == true) {
    final name = nameController.text.trim();
    final content = contentController.text.trim();
    if (existing == null) {
      await target.createEntryTemplate(name: name, content: content);
    } else {
      await target.updateEntryTemplate(existing.id, name: name, content: content);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.saved)));
    }
  }
  nameController.dispose();
  contentController.dispose();
}
