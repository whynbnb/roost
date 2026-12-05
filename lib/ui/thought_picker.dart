import 'package:flutter/material.dart';

import '../data/thoughts_db.dart';
import '../l10n/app_localizations.dart';

/// 选择一条思绪（搜索 + 列表）。返回 null 表示取消。
Future<ThoughtEntry?> showThoughtPicker(
  BuildContext context,
  List<ThoughtEntry> thoughts,
) {
  return showDialog<ThoughtEntry>(
    context: context,
    builder: (_) => _ThoughtPickerDialog(thoughts: thoughts),
  );
}

class _ThoughtPickerDialog extends StatefulWidget {
  const _ThoughtPickerDialog({required this.thoughts});

  final List<ThoughtEntry> thoughts;

  @override
  State<_ThoughtPickerDialog> createState() => _ThoughtPickerDialogState();
}

class _ThoughtPickerDialogState extends State<_ThoughtPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final query = _query.trim().toLowerCase();
    final results =
        (query.isEmpty
                ? widget.thoughts
                : widget.thoughts.where(
                    (t) => t.content.toLowerCase().contains(query),
                  ))
            .take(50)
            .toList();
    return AlertDialog(
      title: Text(l.todoChooseThought),
      content: SizedBox(
        width: 420,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l.todoSearchThought,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Text(
                        l.todoNoThoughts,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final t = results[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.notes, size: 18),
                          title: Text(
                            t.content.replaceAll('\n', ' '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(t.day),
                          onTap: () => Navigator.pop(context, t),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}
