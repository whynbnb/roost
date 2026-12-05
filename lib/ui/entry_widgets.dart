import 'dart:async';
import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:pasteboard/pasteboard.dart';

import '../data/database_provider.dart';
import '../data/dates.dart';
import '../data/spaces.dart';
import '../data/thoughts_db.dart';
import '../data/views.dart';
import '../l10n/app_localizations.dart';
import '../markdown/markdown_view.dart';
import '../pages/templates_page.dart';
import '../settings/app_settings.dart';
import '../settings/lock_session.dart';
import 'attachment_widgets.dart';
import 'lock_widgets.dart';
import 'tag_view.dart';

extension EntryX on ThoughtEntry {
  DateTime get createdAtLocal => DateTime.fromMillisecondsSinceEpoch(createdAt);
  DateTime get dayDate => DateTime.parse(day);
  String get monthDay => day.substring(5);
  int get year => int.parse(day.substring(0, 4));
}

class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.ref,
    this.showSpace = false,
    this.onTap,
    this.onLongPress,
    this.highlight,
    this.selectionMode = false,
    this.selected = false,
  });

  /// 跨库视图中的一条：来源空间 + 思绪 + 标签
  final EntryRef ref;
  final bool showSpace;

  /// 搜索关键词：命中的片段会高亮
  final String? highlight;

  /// 多选模式：卡片左侧显示选择圈，选中时描边
  final bool selectionMode;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    // 私密内容的显隐跟随会话解锁状态（解锁后整卡即时刷新）
    return SpaceScope(
      handle: ref.handle,
      child: ListenableBuilder(
        listenable: LockSession.instance,
        builder: (context, _) => _buildCard(context),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final entry = ref.entry;
    final db = ref.db;
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final time = entry.createdAtLocal;
    final masked = isEntryMasked(entry);
    final spaceFeatures = DataStore.instance;
    final spaceId = ref.space.id;
    final canPin = spaceFeatures.feature('thought.pin', spaceId: spaceId);
    final canStar =
        spaceFeatures.feature('thought.favorites', spaceId: spaceId);
    final canMarkdown =
        spaceFeatures.feature('thought.markdown', spaceId: spaceId);
    final canAttach =
        spaceFeatures.feature('thought.attachments', spaceId: spaceId);
    final canComment =
        spaceFeatures.feature('thought.comments', spaceId: spaceId);
    final canReact =
        spaceFeatures.feature('thought.reactions', spaceId: spaceId);
    final canAdvanced =
        spaceFeatures.feature('tags.advanced', spaceId: spaceId);
    final allTags = ref.tags;
    // 内置"心情"组：仍以元信息行展示
    final mood = masked
        ? null
        : allTags
            .where((t) => t.isBuiltin)
            .map((t) => t.tag)
            .fold<Tag?>(null, (prev, t) => prev ?? t);
    // 其他高级标签组的值：卡片下方胶囊展示
    final advanced =
        masked ? const <TagWithCategory>[] : allTags.where((t) => !t.isNormal).toList();
    // 普通标签
    final normalTags = masked
        ? const <Tag>[]
        : allTags.where((t) => t.isNormal).map((t) => t.tag).toList();
    // 除内置心情外的高级标签（心情已在元信息行）
    final otherAdvanced =
        advanced.where((t) => !t.isBuiltin).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: selectionMode && selected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: scheme.primary, width: 2),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        // 桌面端明确的可点击反馈
        mouseCursor: SystemMouseCursors.click,
        hoverColor: scheme.primary.withValues(alpha: 0.06),
        onTap: onTap == null
            ? null
            : () => openEntryGuarded(context, entry, onTap!),
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 元信息行靠左：心情 + 时间连排，避免右上大片空白
              Row(
                children: [
                  if (selectionMode) ...[
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: selected ? scheme.primary : scheme.outline,
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (mood != null) ...[
                    TagIcon(tag: mood, size: 18, color: scheme.primary, fallback: Icons.mood),
                    const SizedBox(width: 6),
                    Text(
                      mood.name,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: mood.uiColor ?? scheme.primary,
                          ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  if (masked) ...[
                    Icon(Icons.lock_outline,
                        size: 13, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  if (showSpace) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: (ref.space.color == null
                                ? scheme.primary
                                : Color(ref.space.color!))
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ref.space.name,
                        style:
                            Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: ref.space.color == null
                                      ? scheme.primary
                                      : Color(ref.space.color!),
                                ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  // 置顶：排在所有列表最前
                  if (canPin)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      iconSize: 19,
                      tooltip: entry.pinnedAt == null ? l.pin : l.unpin,
                      icon: Icon(
                        entry.pinnedAt == null
                            ? Icons.push_pin_outlined
                            : Icons.push_pin,
                        color: entry.pinnedAt == null
                            ? scheme.onSurfaceVariant.withValues(alpha: 0.6)
                            : scheme.primary,
                      ),
                      onPressed: () => db.setThoughtPinned(
                          entry.id, entry.pinnedAt == null),
                    ),
                  // 星标/收藏：点按即切换（收藏视图汇总展示）
                  if (canStar)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      iconSize: 20,
                      tooltip: entry.starred ? l.unstar : l.star,
                      icon: Icon(
                        entry.starred ? Icons.star : Icons.star_border,
                        color: entry.starred
                            ? Colors.amber
                            : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                      ),
                      onPressed: () =>
                          db.setThoughtStarred(entry.id, !entry.starred),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // 不能用 SelectionArea：会接管点击手势，导致卡片无法点按编辑
              if (masked)
                Text(
                  l.lockedBadge,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                        fontStyle: FontStyle.italic,
                      ),
                )
              else ...[
                if (canMarkdown && AppSettings.instance.markdown)
                  MarkdownView(
                    data: entry.content,
                    compact: true,
                    highlight: highlight,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(height: AppSettings.instance.lineHeight),
                  )
                else
                  Text.rich(
                    TextSpan(
                      children: _highlightSpans(context, entry.content),
                    ),
                  ),
                if (canAttach)
                  AttachmentStrip(thoughtId: entry.id, thumbSize: 64),
                if (canAdvanced && otherAdvanced.isNotEmpty)
                  AdvancedTagChips(
                    items: otherAdvanced,
                    showCategoryName: otherAdvanced
                            .map((t) => t.category?.id)
                            .toSet()
                            .length >
                        1,
                  ),
                if (normalTags.isNotEmpty) TagChips(tags: normalTags),
                // 评论与反应：自动加载，有内容时才显示
                if (canComment || canReact)
                  _CommentReactionPreview(
                    db: db,
                    entryId: entry.id,
                    comments: canComment,
                    reactions: canReact,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<TextSpan> _highlightSpans(BuildContext context, String text) {
    final base = Theme.of(context)
        .textTheme
        .bodyLarge
        ?.copyWith(height: AppSettings.instance.lineHeight);
    final kw = (highlight ?? '').trim();
    if (kw.isEmpty) return [TextSpan(text: text, style: base)];
    final lower = text.toLowerCase();
    final needle = kw.toLowerCase();
    final scheme = Theme.of(context).colorScheme;
    final hit = base?.copyWith(
      fontWeight: FontWeight.w700,
      backgroundColor: scheme.primary.withValues(alpha: 0.18),
    );
    final spans = <TextSpan>[];
    var start = 0;
    while (start < text.length) {
      final idx = lower.indexOf(needle, start);
      if (idx < 0) {
        spans.add(TextSpan(text: text.substring(start), style: base));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx), style: base));
      }
      spans.add(TextSpan(
        text: text.substring(idx, idx + needle.length),
        style: hit,
      ));
      start = idx + needle.length;
    }
    if (spans.isEmpty) spans.add(TextSpan(text: text, style: base));
    return spans;
  }
}

class TagChips extends StatelessWidget {
  const TagChips({super.key, required this.tags});

  final List<Tag> tags;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final tag in tags)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: tag.uiColor?.withValues(alpha: 0.18) ??
                    scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tag.hasIcon) ...[
                    TagIcon(
                      tag: tag,
                      size: 12,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '#${tag.name}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: tag.uiColor ?? scheme.onSecondaryContainer,
                        ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 内置反应 emoji（固定顺序， ReactionKind 同步）
class ReactionBar extends StatelessWidget {
  const ReactionBar({super.key, required this.onPick});

  final ValueChanged<ReactionKind> onPick;

  @override
  Widget build(BuildContext context) {
    // 横排 6 个 emoji
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final kind in ReactionKind.values)
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => onPick(kind),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Text(
                kind.emoji,
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
      ],
    );
  }
}

/// 思绪的评论与反应区：StreamBuilder 自动刷新（卡片与编辑器共用）
class CommentReactionSection extends StatefulWidget {
  const CommentReactionSection({
    super.key,
    required this.db,
    required this.thoughtId,
    this.comments = true,
    this.reactions = true,
  });

  final ThoughtsDb db;
  final int thoughtId;
  final bool comments;
  final bool reactions;

  @override
  State<CommentReactionSection> createState() =>
      _CommentReactionSectionState();
}

class _CommentReactionSectionState extends State<CommentReactionSection> {
  final _controller = TextEditingController();
  // 评论输入框默认不显示（点击入口展开）
  bool _showInput = false;
  // 反应选单浮层（悬浮在点击位置）
  OverlayEntry? _pickerOverlay;

  @override
  void dispose() {
    _hideReactionPicker();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    if (!widget.comments && !widget.reactions) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 已有反应（点气泡移除）+ 选单中的 6 选 1
        if (widget.reactions)
          StreamBuilder<List<Reaction>>(
            stream: widget.db.watchReactionsFor(widget.thoughtId),
          builder: (context, snap) {
            final reactions = snap.data ?? const <Reaction>[];
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final r in reactions)
                    Tooltip(
                      message: l.deleteReaction,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => widget.db.deleteReaction(r.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            r.kind.emoji,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        // 评论列表
        if (widget.comments)
          StreamBuilder<List<Comment>>(
            stream: widget.db.watchCommentsFor(widget.thoughtId),
          builder: (context, snap) {
            final comments = snap.data ?? const <Comment>[];
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in comments)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.6),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  topRight: Radius.circular(12),
                                  bottomLeft: Radius.circular(2),
                                  bottomRight: Radius.circular(12),
                                ),
                              ),
                              child: Text(
                                c.content,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ),
                          // 删除藏在点按里：点评论弹删除确认
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.close,
                                size: 14, color: scheme.onSurfaceVariant),
                            tooltip: l.deleteComment,
                            onPressed: () => widget.db.deleteComment(c.id),
                          ),
                        ],
                      ),
                    ),
                  // 评论输入框：点击入口才显示
                  if (_showInput) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            autofocus: true,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: l.commentHint,
                              border: const OutlineInputBorder(),
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.send,
                              size: 18, color: scheme.primary),
                          tooltip: l.addComment,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        // 弱化的操作行：反应 + / 评论 +（点击展开对应输入）
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.reactions)
                Tooltip(
                  message: l.addReaction,
                  child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  // 选单悬浮在点击位置
                  onTapUp: (d) => _showReactionPickerAt(d.globalPosition),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.add_reaction_outlined,
                        size: 16, color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
              if (widget.reactions && widget.comments)
                const SizedBox(width: 2),
              if (widget.comments)
                Tooltip(
                  message: l.addComment,
                  child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _showInput = !_showInput),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.chat_bubble_outline,
                        size: 16, color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 反应选单：悬浮在点击位置的小浮层（点空白处关闭，选中后关闭）
  void _showReactionPickerAt(Offset globalPosition) {
    _hideReactionPicker();
    final size = MediaQuery.sizeOf(context);
    // 横排 6 个 emoji 的估算尺寸
    const barWidth = 6 * 34.0 + 20;
    const barHeight = 46.0;
    var left = globalPosition.dx - barWidth / 2;
    left = left.clamp(8.0, size.width - barWidth - 8);
    var top = globalPosition.dy - barHeight - 8;
    if (top < 8) top = globalPosition.dy + 24;
    _pickerOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // 点空白处关闭
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _hideReactionPicker,
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(999),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ReactionBar(
                  onPick: (kind) {
                    widget.db.addReaction(
                        thoughtId: widget.thoughtId, kind: kind);
                    _hideReactionPicker();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(_pickerOverlay!);
  }

  void _hideReactionPicker() {
    _pickerOverlay?.remove();
    _pickerOverlay = null;
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.db.addComment(thoughtId: widget.thoughtId, content: text);
    _controller.clear();
    setState(() => _showInput = false);
  }
}

/// 卡片上的评论/反应预览：为空时整块隐藏，避免无谓占位
class _CommentReactionPreview extends StatefulWidget {
  const _CommentReactionPreview({
    required this.db,
    required this.entryId,
    this.comments = true,
    this.reactions = true,
  });

  final ThoughtsDb db;
  final int entryId;
  final bool comments;
  final bool reactions;

  @override
  State<_CommentReactionPreview> createState() =>
      _CommentReactionPreviewState();
}

class _CommentReactionPreviewState extends State<_CommentReactionPreview> {
  StreamSubscription? _subReactions;
  StreamSubscription? _subComments;
  bool _hasAny = false;

  @override
  void initState() {
    super.initState();
    // 两个流分别监听：任一变化都重新检查是否为空
    _subReactions = widget.db.watchReactionsFor(widget.entryId).listen((r) {
      widget.db.watchCommentsFor(widget.entryId).first.then((c) {
        if (mounted) setState(() => _hasAny = r.isNotEmpty || c.isNotEmpty);
      });
    });
    _subComments = widget.db.watchCommentsFor(widget.entryId).listen((c) {
      widget.db.watchReactionsFor(widget.entryId).first.then((r) {
        if (mounted) setState(() => _hasAny = r.isNotEmpty || c.isNotEmpty);
      });
    });
  }

  @override
  void dispose() {
    _subReactions?.cancel();
    _subComments?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasAny) return const SizedBox.shrink();
    return CommentReactionSection(
      db: widget.db,
      thoughtId: widget.entryId,
      comments: widget.comments,
      reactions: widget.reactions,
    );
  }
}

Future<void> showEntryEditor(
  BuildContext context, {
  EntryRef? existing,
  String? initialText,
  // 新建时的记录日（如从日历选中某天补记）；为空则今天
  String? initialDay,
  // 新建时写入的空间；为空则当前空间
  SpaceMeta? initialSpace,
}) async {
  final l = AppLocalizations.of(context)!;
  final handle = existing?.handle ??
      DataStore.instance.handleFor(
          (initialSpace ?? DataStore.instance.activeSpace!).id);
  final db = handle.db;
  final spaceId = handle.meta.id;
  final features = DataStore.instance;
  final canAttach = features.feature('thought.attachments', spaceId: spaceId);
  final canComment = features.feature('thought.comments', spaceId: spaceId);
  final canReact = features.feature('thought.reactions', spaceId: spaceId);
  final canAdvanced = features.feature('tags.advanced', spaceId: spaceId);
  final canTemplates = features.feature('thought.templates', spaceId: spaceId);
  final canMarkdown = features.feature('thought.markdown', spaceId: spaceId);
  final canDrafts = features.feature('thought.drafts', spaceId: spaceId);
  final canLock = features.feature('thought.lock', spaceId: spaceId);
  final canPin = features.feature('thought.pin', spaceId: spaceId);
  final canStar = features.feature('thought.favorites', spaceId: spaceId);
  final canMove = features.feature('thought.move', spaceId: spaceId);
  final canTrash = features.feature('thought.trash', spaceId: spaceId);
  final canTimeline =
      features.feature('thought.timeline', spaceId: spaceId);
  final current = existing?.entry;
  final controller =
      TextEditingController(text: current?.content ?? initialText ?? '');
  // 记录日：补记/改日期共用；编辑已有思绪时沿用其日期
  var recordDay = current != null
      ? DateTime.parse(current.day)
      : (initialDay != null ? DateTime.parse(initialDay) : DateTime.now());
  var saved = false;
  // 已有标签（含所属高级标签组）
  final existingTags = current == null
      ? <TagWithCategory>[]
      : List<TagWithCategory>.of(await db.tagsFor(current.id));
  if (!context.mounted) return;
  // 高级标签组与各组选项
  final categories = await db.watchTagCategories().first;
  if (!context.mounted) return;
  final categoryOptions = <int, List<Tag>>{};
  for (final c in categories) {
    categoryOptions[c.id] = await db.categoryTags(c.id);
  }
  if (!context.mounted) return;
  // 普通标签（自由输入，多选）
  final normalTags =
      existingTags.where((t) => t.isNormal).map((t) => t.tag).toList();
  // 高级标签：本条思绪已添加的组 → 选中的值名称集合
  final appliedCategoryIds = <int>{
    if (current != null) ...await db.thoughtCategoryIds(current.id),
  };
  final selectedByCategory = <int, Set<String>>{};
  for (final t in existingTags) {
    final cid = t.category?.id;
    if (cid == null) continue;
    appliedCategoryIds.add(cid);
    selectedByCategory.putIfAbsent(cid, () => <String>{}).add(t.tag.name);
  }
  for (final cid in appliedCategoryIds) {
    selectedByCategory.putIfAbsent(cid, () => <String>{});
  }
  final tagController = TextEditingController();
  // 私密开关（编辑已有思绪时沿用其状态）
  var locked = current?.locked ?? false;
  // 星标/收藏（编辑已有思绪时沿用其状态）
  var starred = current?.starred ?? false;
  // 置顶（编辑已有思绪时沿用其状态）
  var pinned = current?.pinnedAt != null;
  // 附件：kept 为已入库（可移除），pending 为本次新增（未入库）
  final existingAtts = current == null
      ? const <Attachment>[]
      : List<Attachment>.of(
          await db.watchAttachmentsFor(current.id).first,
        );
  if (!context.mounted) return;
  final kept = List<Attachment>.of(existingAtts);
  final pending = <_PendingAttachment>[];
  // 草稿：内容不同才提示恢复
  final draft = canDrafts ? await db.draftFor(current?.id) : null;
  var draftAvailable =
      draft != null && draft.content.trim().isNotEmpty && draft.content != controller.text;
  Timer? draftTimer;
  void scheduleDraftSave() {
    draftTimer?.cancel();
    draftTimer = Timer(const Duration(milliseconds: 700), () {
      final text = controller.text;
      if (text.trim().isEmpty) {
        db.deleteDraft(current?.id);
      } else {
        db.saveDraft(
          thoughtId: current?.id,
          content: text,
          day: formatDay(recordDay),
        );
      }
    });
  }

  if (canDrafts) controller.addListener(scheduleDraftSave);

  // Markdown 预览：开关打开时随输入实时刷新
  var mdPreview = false;
  var rebuild = () {};
  controller.addListener(() {
    if (mdPreview) rebuild();
  });

  // 窄屏用整页编辑器（手机上对话框太小）；宽屏保留对话框
  final wide = MediaQuery.sizeOf(context).width >= 720;

  Widget buildFields(BuildContext context, StateSetter setState) {
    rebuild = () {
      if (context.mounted) setState(() {});
    };
    final bodyStyle = Theme.of(context)
        .textTheme
        .bodyLarge
        ?.copyWith(height: AppSettings.instance.lineHeight);
    // 编辑器内可见的全部图片（已入库 + 待新增），供查看器翻页
    final keptImages =
        kept.where((k) => k.kind == AttachmentKind.image).toList();
    final pendingImages =
        pending.where((p) => p.kind == AttachmentKind.image).toList();
    final imageItems = [
      for (final a in keptImages) ImageViewerItem.attachment(a.id),
      for (final p in pendingImages) ImageViewerItem.bytes(p.bytes),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (draftAvailable && draft != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.history, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(l.draftFound)),
                TextButton(
                  onPressed: () {
                    setState(() {
                      controller.text = draft.content;
                      controller.selection = TextSelection.collapsed(
                        offset: draft.content.length,
                      );
                      final d = DateTime.tryParse(draft.day);
                      if (d != null) recordDay = d;
                      draftAvailable = false;
                    });
                  },
                  child: Text(l.restoreDraft),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => draftAvailable = false);
                    db.deleteDraft(current?.id);
                  },
                  child: Text(l.discardDraft),
                ),
              ],
            ),
          ),
        // 写入空间：跨库视图下明确数据落点
        Row(
          children: [
            Icon(
              Icons.folder_outlined,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(l.spaceLabel, style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: (handle.meta.color == null
                        ? Theme.of(context).colorScheme.primary
                        : Color(handle.meta.color!))
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                handle.name,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: handle.meta.color == null
                          ? Theme.of(context).colorScheme.primary
                          : Color(handle.meta.color!),
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Markdown 工具条 + 编辑/预览切换
        if (canMarkdown)
          Row(
            children: [
              Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _MarkdownToolbar(
                  controller: controller,
                  onChanged: () => setState(() {}),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() => mdPreview = !mdPreview),
              icon: Icon(
                mdPreview ? Icons.edit_outlined : Icons.visibility_outlined,
                size: 18,
              ),
              label: Text(mdPreview ? l.markdownEdit : l.markdownPreview),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (canMarkdown && mdPreview)
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: controller.text.trim().isEmpty
                ? Text(
                    l.thoughtHint,
                    style: bodyStyle?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                : MarkdownView(
                    data: controller.text,
                    style: bodyStyle,
                  ),
          )
        else
          TextFormField(
            controller: controller,
            autofocus: current == null,
            maxLines: 6,
            minLines: 3,
            style: bodyStyle,
            decoration: InputDecoration(
              hintText: l.thoughtHint,
              border: const OutlineInputBorder(),
            ),
          ),
        // 模板：从预设文本一键插入（如"今日三问"）
        if (canTemplates)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.article_outlined, size: 18),
              label: Text(l.insertTemplate),
              onPressed: () => _pickTemplate(
                  context, handle, controller, () => setState(() {})),
            ),
          ),
        const SizedBox(height: 4),
        // 记录日：可补记为过去某天，或修改已有记录的日期
        Row(
          children: [
            Icon(
              Icons.event_outlined,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(l.recordDay, style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            TextButton.icon(
              icon: const Icon(Icons.edit_calendar_outlined, size: 16),
              label: Text(
                MaterialLocalizations.of(context)
                    .formatMediumDate(recordDay),
              ),
              onPressed: () async {
                final today = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: recordDay.isAfter(today) ? today : recordDay,
                  firstDate: DateTime(2000),
                  lastDate: today,
                );
                if (picked == null || !context.mounted) return;
                setState(() => recordDay =
                    DateTime(picked.year, picked.month, picked.day));
              },
            ),
          ],
        ),
        if (canAdvanced) ...[
        const SizedBox(height: 12),
        // ---------- 高级标签：按需添加标签组，组内单选/多选 ----------
        Row(
          children: [
            Text(l.advancedTagsSection,
                style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _pickCategory(
                context,
                categories: categories,
                applied: appliedCategoryIds,
                onPicked: (cid) => setState(() {
                  appliedCategoryIds.add(cid);
                  selectedByCategory.putIfAbsent(cid, () => <String>{});
                }),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text(l.addTagCategory),
            ),
          ],
        ),
        if (appliedCategoryIds.isEmpty)
          Text(
            l.advancedTagsEmpty,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          )
        else
          for (final c in categories.where((c) => appliedCategoryIds.contains(c.id)))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CategoryIcon(
                        category: c,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                        fallback: Icons.label_outline,
                      ),
                      const SizedBox(width: 6),
                      Text(c.name,
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(width: 6),
                      Text(
                        c.multi ? l.categoryMulti : l.categorySingle,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add, size: 18),
                        tooltip: l.addOption,
                        onPressed: () async {
                          final name = await _promptText(
                            context,
                            title: l.addOption,
                          );
                          if (name == null || name.trim().isEmpty) {
                            return;
                          }
                          await db.getOrCreateTag(
                            name,
                            categoryId: c.id,
                            color: c.color,
                          );
                          final options = await db.categoryTags(c.id);
                          if (!context.mounted) return;
                          setState(() {
                            categoryOptions[c.id] = options;
                            selectedByCategory[c.id]!.add(name.trim());
                          });
                        },
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 18),
                        tooltip: l.removeTagCategory,
                        onPressed: () => setState(() {
                          appliedCategoryIds.remove(c.id);
                          selectedByCategory.remove(c.id);
                        }),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final option in categoryOptions[c.id] ?? const <Tag>[])
                        c.multi
                            ? FilterChip(
                                label: Text(option.name),
                                selected: selectedByCategory[c.id]!
                                    .contains(option.name),
                                onSelected: (sel) => setState(() {
                                  if (sel) {
                                    selectedByCategory[c.id]!.add(option.name);
                                  } else {
                                    selectedByCategory[c.id]!
                                        .remove(option.name);
                                  }
                                }),
                              )
                            : ChoiceChip(
                                label: Text(option.name),
                                selected: selectedByCategory[c.id]!
                                    .contains(option.name),
                                onSelected: (sel) => setState(() {
                                  selectedByCategory[c.id]!.clear();
                                  if (sel) {
                                    selectedByCategory[c.id]!.add(option.name);
                                  }
                                }),
                              ),
                    ],
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 12),
        Text(l.tagHint, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        if (normalTags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final t in normalTags)
                  InputChip(
                    label: Text('#${t.name}'),
                    visualDensity: VisualDensity.compact,
                    onDeleted: () => setState(() => normalTags.remove(t)),
                  ),
              ],
            ),
          ),
        TextField(
          controller: tagController,
          decoration: InputDecoration(
            isDense: true,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.add, size: 20),
              tooltip: l.tagAdd,
              onPressed: () =>
                  _addTagsFromField(tagController, normalTags, () => setState(() {})),
            ),
          ),
          onSubmitted: (_) =>
              _addTagsFromField(tagController, normalTags, () => setState(() {})),
        ),
        if (canLock) ...[
        const SizedBox(height: 12),
        // 私密：上锁的思绪不参与搜索，查看需先解锁
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          secondary: Icon(
            locked ? Icons.lock : Icons.lock_open_outlined,
            color: locked ? Theme.of(context).colorScheme.primary : null,
          ),
          title: Text(l.lockPrivate),
          value: locked,
          onChanged: (v) => setState(() => locked = v),
        ),
        ],
        if (canAttach) ...[
        const SizedBox(height: 12),
        // 附件：图片（选择）+ 音频（录音）
        Row(
          children: [
            Text(l.attachments,
                style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            Tooltip(
              message: l.pasteImage,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    _pasteImage(context, pending, () => setState(() {})),
                child: const Icon(Icons.content_paste, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Tooltip(
              message: l.addImage,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    _pickImages(context, pending, () => setState(() {})),
                child: const Icon(Icons.photo_outlined, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Tooltip(
              message: l.addFile,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    _pickFiles(context, pending, () => setState(() {})),
                child: const Icon(Icons.attach_file, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Tooltip(
              message: l.recordAudio,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    _recordAudio(context, pending, () => setState(() {})),
                child: const Icon(Icons.mic_none_outlined, size: 20),
              ),
            ),
          ],
        ),
        if (kept.isNotEmpty || pending.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in kept)
                if (a.kind == AttachmentKind.image)
                  AttachmentImageThumb(
                    attachment: a,
                    size: 72,
                    onTap: () => showImageViewer(
                      context,
                      imageItems,
                      initialIndex: keptImages.indexOf(a),
                      db: db,
                    ),
                    onRemove: () => setState(() => kept.remove(a)),
                  )
                else if (a.kind == AttachmentKind.audio)
                  AudioChip(
                    attachment: a,
                    onDeleted: () => setState(() => kept.remove(a)),
                  )
                else
                  AttachmentFileChip(
                    attachment: a,
                    onDeleted: () => setState(() => kept.remove(a)),
                  ),
              for (final p in pending)
                if (p.kind == AttachmentKind.image)
                  PendingImageThumb(
                    bytes: p.bytes,
                    onTap: () => showImageViewer(
                      context,
                      imageItems,
                      initialIndex:
                          keptImages.length + pendingImages.indexOf(p),
                      db: db,
                    ),
                    onRemove: () => setState(() => pending.remove(p)),
                  )
                else if (p.kind == AttachmentKind.audio)
                  PendingAudioChip(
                    bytes: p.bytes,
                    mime: p.mime,
                    playKey: p.playKey,
                    durationMs: p.durationMs ?? 0,
                    onRemove: () => setState(() => pending.remove(p)),
                  )
                else
                  PendingFileChip(
                    name: p.name ?? p.mime,
                    bytes: p.bytes,
                    onRemove: () => setState(() => pending.remove(p)),
                  ),
            ],
          ),
        ],
        ],
        // 评论与反应：仅已保存的思绪（新思绪保存后再来）
        if (current != null && (canComment || canReact)) ...[
          const SizedBox(height: 16),
          Text(l.commentsLabel,
              style: Theme.of(context).textTheme.labelLarge),
          CommentReactionSection(
            db: db,
            thoughtId: current.id,
            comments: canComment,
            reactions: canReact,
          ),
        ],
      ],
    );
  }

  /// 保存（对话框与整页共用）
  Future<void> save(BuildContext context) async {
    _addTagsFromField(tagController, normalTags, () {});
    final text = controller.text.trim();
    if (text.isEmpty) return;
    draftTimer?.cancel();
    if (canDrafts) await db.deleteDraft(current?.id);
    final dayStr = formatDay(recordDay);
    var thoughtId = current?.id;
    if (current == null) {
      thoughtId = await db.insertThought(
        content: text,
        day: dayStr,
        locked: locked,
      );
    } else {
      await db.updateThought(
        current.id,
        text,
        day: current.day == dayStr ? null : dayStr,
      );
      if (current.locked != locked) {
        await db.setThoughtLocked(current.id, locked);
      }
    }
    if (canStar && (current?.starred ?? false) != starred) {
      await db.setThoughtStarred(thoughtId!, starred);
    }
    if (canPin && (current?.pinnedAt != null) != pinned) {
      await db.setThoughtPinned(thoughtId!, pinned);
    }
    // 普通标签：整体替换
    await db.setThoughtNormalTags(
      thoughtId!,
      normalTags.map((t) => t.name).toList(),
    );
    // 高级标签：移除不再添加的组，写入各组的选中值
    if (canAdvanced) {
      final previousCategories = current == null
          ? <int>{}
          : await db.thoughtCategoryIds(thoughtId);
      for (final cid in previousCategories.difference(appliedCategoryIds)) {
        await db.removeThoughtCategory(thoughtId, cid);
      }
      for (final cid in appliedCategoryIds) {
        await db.addThoughtCategory(thoughtId, cid);
        await db.setThoughtCategoryTags(
          thoughtId,
          cid,
          selectedByCategory[cid]?.toList() ?? const [],
        );
      }
    }
    // 附件：删除被移除的已入库项，追加本次新增
    if (canAttach) {
      for (final a in existingAtts) {
        if (!kept.any((k) => k.id == a.id)) {
          await db.deleteAttachment(a.id);
        }
      }
      for (final p in pending) {
        await db.insertAttachment(
          thoughtId: thoughtId,
          kind: p.kind,
          mime: p.mime,
          bytes: p.bytes,
          durationMs: p.durationMs,
          name: p.name,
        );
      }
    }
    saved = true;
    if (context.mounted) Navigator.pop(context, true);
  }

  /// 标题栏动作：星标 / 删除（对话框标题与整页 AppBar 共用）
  List<Widget> chromeActions(BuildContext context, StateSetter setState) => [
        if (canPin)
          IconButton(
            icon: Icon(
              pinned ? Icons.push_pin : Icons.push_pin_outlined,
              color: pinned ? Theme.of(context).colorScheme.primary : null,
            ),
            tooltip: pinned ? l.unpin : l.pin,
            onPressed: () => setState(() => pinned = !pinned),
          ),
        if (canStar)
          IconButton(
            icon: Icon(
              starred ? Icons.star : Icons.star_border,
              color: starred ? Colors.amber : null,
            ),
            tooltip: starred ? l.unstar : l.star,
            onPressed: () => setState(() => starred = !starred),
          ),
        if (existing != null &&
            canMove &&
            DataStore.instance.spaces.length > 1)
          IconButton(
            icon: const Icon(Icons.drive_file_move_outline),
            tooltip: l.moveToSpace,
            onPressed: () async {
              final moved = await moveEntry(context, existing);
              if (moved && context.mounted) Navigator.pop(context, true);
            },
          ),
        if (existing != null && canTrash)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: Theme.of(context).colorScheme.error,
            tooltip: l.delete,
            onPressed: () async {
              final deleted = await trashEntry(context, existing);
              if (deleted && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          ),
      ];

  /// 底部动作：取消 / 保存
  List<Widget> bottomActions(BuildContext context) => [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => save(context),
          child: Text(l.save),
        ),
      ];

  Widget surface(BuildContext context, StateSetter setState) {
    final titleText = current == null ? l.newThought : l.editThought;
    // 宽屏：对话框；窄屏：整页
    if (wide) {
      return DropTarget(
        onDragDone: (details) => _handleDrop(
          context,
          details.files,
          pending,
          () => setState(() {}),
          spaceId: spaceId,
        ),
        child: AlertDialog(
        constraints: BoxConstraints(
          maxWidth: AppSettings.instance.editorWidth,
        ),
        title: Row(
          children: [
            Text(titleText),
            const Spacer(),
            ...chromeActions(context, setState),
          ],
        ),
        content: SingleChildScrollView(
          child: buildFields(context, setState),
        ),
        actions: bottomActions(context),
      ),
      );
    }
    // 整页：取消/保存放右上角（底部会被手机键盘遮住）
    final scheme = Theme.of(context).colorScheme;
    return DropTarget(
      onDragDone: (details) => _handleDrop(
        context,
        details.files,
        pending,
        () => setState(() {}),
        spaceId: spaceId,
      ),
      child: Scaffold(
      appBar: AppBar(
        title: Text(titleText),
        actions: [
          // 星标/删除收进溢出菜单，给取消/保存留出空间
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'star') {
                setState(() => starred = !starred);
              } else if (value == 'pin') {
                setState(() => pinned = !pinned);
              } else if (value == 'delete' && existing != null) {
                final deleted = await trashEntry(context, existing);
                if (deleted && context.mounted) Navigator.pop(context, true);
              } else if (value == 'move' && existing != null) {
                final moved = await moveEntry(context, existing);
                if (moved && context.mounted) Navigator.pop(context, true);
              } else if (value == 'timeline' && existing != null) {
                await setEntryTimeline(
                  context,
                  existing,
                  onTimeline: existing.entry.timelineDay != null,
                );
              }
            },
            itemBuilder: (context) => [
              if (canPin)
                PopupMenuItem(
                  value: 'pin',
                child: Row(
                  children: [
                    Icon(
                      pinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(pinned ? l.unpin : l.pin),
                  ],
                ),
              ),
              if (canStar)
                PopupMenuItem(
                  value: 'star',
                child: Row(
                  children: [
                    Icon(
                      starred ? Icons.star : Icons.star_border,
                      size: 20,
                      color: starred ? Colors.amber : null,
                    ),
                    const SizedBox(width: 12),
                    Text(starred ? l.unstar : l.star),
                  ],
                ),
              ),
              if (existing != null && canTimeline)
                PopupMenuItem(
                  value: 'timeline',
                  child: Row(
                    children: [
                      const Icon(Icons.timeline, size: 20),
                      const SizedBox(width: 12),
                      Text(existing.entry.timelineDay == null
                          ? l.timelineAdd
                          : l.timelineRemove),
                    ],
                  ),
                ),
              if (existing != null &&
                  canMove &&
                  DataStore.instance.spaces.length > 1)
                PopupMenuItem(
                  value: 'move',
                  child: Row(
                    children: [
                      const Icon(Icons.drive_file_move_outline, size: 20),
                      const SizedBox(width: 12),
                      Text(l.moveToSpace),
                    ],
                  ),
                ),
              if (existing != null && canTrash)
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline,
                          size: 20, color: scheme.error),
                      const SizedBox(width: 12),
                      Text(l.delete, style: TextStyle(color: scheme.error)),
                    ],
                  ),
                ),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => save(context),
            child: Text(l.save),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: buildFields(context, setState),
      ),
      ),
    );
  }

  if (wide) {
    await showDialog<bool>(
      context: context,
      builder: (context) => SpaceScope(
        handle: handle,
        child: StatefulBuilder(
          builder: (context, setState) => surface(context, setState),
        ),
      ),
    );
  } else {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => SpaceScope(
          handle: handle,
          child: StatefulBuilder(
            builder: (context, setState) => surface(context, setState),
          ),
        ),
      ),
    );
  }
  controller.dispose();
  tagController.dispose();
  if (saved && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.saved)));
  }
}

/// Markdown 工具条：对当前选区做包裹/行首前缀，保持光标位置
class _MarkdownToolbar extends StatelessWidget {
  const _MarkdownToolbar({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  void _wrap(String prefix, String suffix, String placeholder) {
    _wrapMarkdownSelection(controller, prefix, suffix, placeholder);
    onChanged();
  }

  void _lines(String prefix) {
    _prefixMarkdownLines(controller, prefix);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    Widget button(IconData icon, String tooltip, VoidCallback onTap) {
      return IconButton(
        icon: Icon(icon, size: 18),
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
        onPressed: onTap,
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.title, l.mdHeading, () => _lines('# ')),
        button(Icons.format_bold, l.mdBold, () => _wrap('**', '**', l.mdBold)),
        button(Icons.format_italic, l.mdItalic, () => _wrap('*', '*', l.mdItalic)),
        button(Icons.format_strikethrough, l.mdStrike,
            () => _wrap('~~', '~~', l.mdStrike)),
        button(Icons.highlight, l.mdHighlight, () => _wrap('==', '==', l.mdHighlight)),
        button(Icons.code, l.mdCode, () => _wrap('`', '`', 'code')),
        button(Icons.format_list_bulleted, l.mdList, () => _lines('- ')),
        button(Icons.format_quote, l.mdQuote, () => _lines('> ')),
        button(Icons.link, l.mdLink, () => _wrap('[', '](https://)', l.mdLink)),
      ],
    );
  }
}

/// 在选区两侧插入标记；无选区时插入占位文本并选中占位
void _wrapMarkdownSelection(
  TextEditingController c,
  String prefix,
  String suffix,
  String placeholder,
) {
  final text = c.text;
  final sel = c.selection;
  if (!sel.isValid) {
    final offset = text.length;
    final inserted = '$prefix$placeholder$suffix';
    c.value = TextEditingValue(
      text: '$text$inserted',
      selection: TextSelection(
        baseOffset: offset + prefix.length,
        extentOffset: offset + prefix.length + placeholder.length,
      ),
    );
    return;
  }
  final selected = text.substring(sel.start, sel.end);
  final inner = selected.isEmpty ? placeholder : selected;
  final replaced = '$prefix$inner$suffix';
  c.value = TextEditingValue(
    text: text.replaceRange(sel.start, sel.end, replaced),
    selection: TextSelection(
      baseOffset: sel.start + prefix.length,
      extentOffset: sel.start + prefix.length + inner.length,
    ),
  );
}

/// 给选区覆盖的每一行加前缀（标题/列表/引用）；无选区时作用于当前行
void _prefixMarkdownLines(TextEditingController c, String prefix) {
  final text = c.text;
  final sel = c.selection;
  final start = sel.isValid ? sel.start : text.length;
  final end = sel.isValid ? sel.end : text.length;
  final lineStart =
      start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
  var lineEnd = text.indexOf('\n', end);
  if (lineEnd < 0) lineEnd = text.length;
  final block = text.substring(lineStart, lineEnd);
  final updated = block
      .split('\n')
      .map((line) => line.startsWith(prefix) ? line : '$prefix$line')
      .join('\n');
  c.value = TextEditingValue(
    text: text.replaceRange(lineStart, lineEnd, updated),
    selection: TextSelection.collapsed(offset: lineStart + updated.length),
  );
}

void _addTagsFromField(
  TextEditingController controller,
  List<Tag> tags,
  VoidCallback onChanged,
) {  final parts =
      controller.text.split(RegExp(r'[\s,，]+')).where((p) => p.trim().isNotEmpty);
  for (final part in parts) {
    final name = part.trim();
    if (!tags.any((t) => t.name == name)) {
        tags.add(Tag(
          id: -1,
          uid: 'pending-$name',
          name: name,
          icon: null,
          glyph: null,
          color: null,
          createdAt: DateTime.now().millisecondsSinceEpoch,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ));
    }
  }
  controller.clear();
  onChanged();
}

/// 选择模板插入：列出模板，点选即插入文本；底部可进入模板管理
Future<void> _pickTemplate(
  BuildContext context,
  SpaceHandle handle,
  TextEditingController controller,
  VoidCallback onChanged,
) async {
  final l = AppLocalizations.of(context)!;
  final templates = await handle.db.watchEntryTemplates().first;
  if (!context.mounted) return;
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
                l.pickTemplate,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          if (templates.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l.templatesEmpty,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final t in templates)
                    ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: Text(t.name),
                      subtitle: Text(
                        t.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.pop(context, t),
                    ),
                ],
              ),
            ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(l.manageTemplates),
            onTap: () => Navigator.pop(context, 'manage'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  if (picked is EntryTemplate) {
    _insertTemplateText(controller, picked.content);
    onChanged();
  } else if (picked == 'manage') {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TemplatesPage(handle: handle)),
    );
  }
}

/// 把模板文本插入到光标处；输入框为空则直接填入
void _insertTemplateText(TextEditingController controller, String content) {
  final text = controller.text;
  if (text.trim().isEmpty) {
    controller.text = content;
    controller.selection = TextSelection.collapsed(offset: content.length);
    return;
  }
  final selection = controller.selection;
  final offset = selection.isValid ? selection.start : text.length;
  final before = text.substring(0, offset);
  final after = text.substring(offset);
  final separator = before.isEmpty || before.endsWith('\n') ? '' : '\n';
  final inserted = '$separator$content';
  controller.text = '$before$inserted$after';
  controller.selection =
      TextSelection.collapsed(offset: before.length + inserted.length);
}

/// 选择要添加到这条思绪的高级标签组（已添加的不再列出）
Future<void> _pickCategory(
  BuildContext context, {
  required List<TagCategory> categories,
  required Set<int> applied,
  required ValueChanged<int> onPicked,
}) async {
  final l = AppLocalizations.of(context)!;
  final available =
      categories.where((c) => !applied.contains(c.id)).toList();
  if (available.isEmpty) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.allTagCategoriesAdded)));
    return;
  }
  final picked = await showModalBottomSheet<TagCategory>(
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
                l.addTagCategory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          for (final c in available)
            ListTile(
              leading: CategoryIcon(
                category: c,
                size: 22,
                fallback: Icons.label_outline,
              ),
              title: Text(c.name),
              subtitle: Text(
                c.multi ? l.categoryMulti : l.categorySingle,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              onTap: () => Navigator.pop(context, c),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (picked == null) return;
  onPicked(picked.id);
}

/// 编辑器中的待新增附件
class _PendingAttachment {
  static int _seq = 0;

  _PendingAttachment({
    required this.bytes,
    required this.mime,
    required this.kind,
    this.durationMs,
    this.name,
  }) : playKey = 'pending-${_seq++}';

  final Uint8List bytes;
  final String mime;
  final AttachmentKind kind;
  final int? durationMs;
  final String? name;

  /// 播放器键（未入库附件的试听预览）
  final String playKey;
}

/// 选择图片（可多选）加入 pending；超限提示并跳过
Future<void> _pickImages(
  BuildContext context,
  List<_PendingAttachment> pending,
  VoidCallback onChanged,
) async {
  final l = AppLocalizations.of(context)!;
  try {
    final files = await openFiles(
      acceptedTypeGroups: const [
        // macOS 的 UTType 不支持 'image/*' 通配（会令全部文件变灰），
        // 桌面用扩展名/UTI，Web 用具体 MIME
        XTypeGroup(
          label: 'Images',
          extensions: ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'heic'],
          uniformTypeIdentifiers: ['public.image'],
          mimeTypes: ['image/jpeg', 'image/png', 'image/gif', 'image/webp'],
        ),
      ],
    );
    if (files.isEmpty) return;
    for (final f in files) {
      final bytes = await f.readAsBytes();
      if (bytes.lengthInBytes > kMaxAttachmentBytes) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.attachmentTooLarge)),
          );
        }
        continue;
      }
      pending.add(_PendingAttachment(
        bytes: bytes,
        mime: guessImageMime(f.mimeType, f.name),
        kind: AttachmentKind.image,
      ));
    }
    onChanged();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.opFailed)));
    }
  }
}

bool _isImageFileName(String name) {
  final ext = name.toLowerCase().split('.').last;
  return const ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'heic']
      .contains(ext);
}

String _imageBytesMime(List<int> bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    return 'image/jpeg';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46) {
    return 'image/gif';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46) {
    return 'image/webp';
  }
  return 'image/png';
}

/// 从系统剪贴板粘贴图片
Future<void> _pasteImage(
  BuildContext context,
  List<_PendingAttachment> pending,
  VoidCallback onChanged,
) async {
  final l = AppLocalizations.of(context)!;
  try {
    final bytes = await Pasteboard.image;
    if (bytes == null || bytes.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.pasteEmpty)));
      }
      return;
    }
    if (bytes.lengthInBytes > kMaxAttachmentBytes) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.attachmentTooLarge)),
        );
      }
      return;
    }
    pending.add(_PendingAttachment(
      bytes: bytes,
      mime: _imageBytesMime(bytes),
      kind: AttachmentKind.image,
    ));
    onChanged();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.opFailed)));
    }
  }
}

/// 拖入文件：图片进图片列表，其余作为文件附件
Future<void> _handleDrop(
  BuildContext context,
  List<DropItem> files,
  List<_PendingAttachment> pending,
  VoidCallback onChanged, {
  String? spaceId,
}) async {
  if (!DataStore.instance.feature('thought.attachments', spaceId: spaceId)) {
    return;
  }
  final l = AppLocalizations.of(context)!;
  for (final f in files) {
    try {
      final bytes = await f.readAsBytes();
      if (bytes.lengthInBytes > kMaxAttachmentBytes) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.attachmentTooLarge)),
          );
        }
        continue;
      }
      final isImage =
          (f.mimeType ?? '').startsWith('image/') || _isImageFileName(f.name);
      pending.add(_PendingAttachment(
        bytes: bytes,
        mime: isImage
            ? guessImageMime(f.mimeType, f.name)
            : _mimeForName(f.name),
        kind: isImage ? AttachmentKind.image : AttachmentKind.file,
        name: isImage ? null : f.name,
      ));
    } catch (_) {}
  }
  onChanged();
}

String _mimeForName(String name) {
  switch (name.toLowerCase().split('.').last) {
    case 'pdf':
      return 'application/pdf';
    case 'txt':
    case 'md':
      return 'text/plain';
    case 'json':
      return 'application/json';
    case 'zip':
      return 'application/zip';
    case 'doc':
      return 'application/msword';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    case 'xls':
      return 'application/vnd.ms-excel';
    case 'xlsx':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'mp3':
      return 'audio/mpeg';
    case 'wav':
      return 'audio/wav';
    default:
      return 'application/octet-stream';
  }
}

/// 选择任意文件加入 pending
Future<void> _pickFiles(
  BuildContext context,
  List<_PendingAttachment> pending,
  VoidCallback onChanged,
) async {
  final l = AppLocalizations.of(context)!;
  try {
    final file = await openFile();
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > kMaxAttachmentBytes) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.attachmentTooLarge)),
        );
      }
      return;
    }
    pending.add(_PendingAttachment(
      bytes: bytes,
      mime: _mimeForName(file.name),
      kind: AttachmentKind.file,
      name: file.name,
    ));
    onChanged();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.opFailed)));
    }
  }
}

/// 录音加入 pending
Future<void> _recordAudio(
  BuildContext context,
  List<_PendingAttachment> pending,
  VoidCallback onChanged,
) async {
  final l = AppLocalizations.of(context)!;
  final rec = await showAudioRecorder(context);
  if (rec == null || !context.mounted) return;
  if (rec.bytes.lengthInBytes > kMaxAttachmentBytes) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.attachmentTooLarge)));
    return;
  }
  pending.add(_PendingAttachment(
    bytes: rec.bytes,
    mime: 'audio/mp4',
    kind: AttachmentKind.audio,
    durationMs: rec.durationMs,
  ));
  onChanged();
}

Future<String?> _promptText(
  BuildContext context, {
  required String title,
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
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: Text(l.save),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}

/// 长按操作表：归档 / 删除（回收站内的条目则为 恢复 / 永久删除）
Future<void> showEntryActions(BuildContext context, EntryRef ref) async {
  final entry = ref.entry;
  final db = ref.db;
  // 私密条目：打开操作表前先解锁
  if (entry.locked) {
    final ok = await showLockVerify(context);
    if (!ok || !context.mounted) return;
  }
  final l = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  final isTrashed = entry.deletedAt != null;
  final isArchived = entry.archivedAt != null;
  final spaceId = ref.space.id;
  final canArchive =
      DataStore.instance.feature('thought.archive', spaceId: spaceId);
  final canStar =
      DataStore.instance.feature('thought.favorites', spaceId: spaceId);
  final canLock =
      DataStore.instance.feature('thought.lock', spaceId: spaceId);
  final canTrash =
      DataStore.instance.feature('thought.trash', spaceId: spaceId);
  final canTimeline =
      DataStore.instance.feature('thought.timeline', spaceId: spaceId);
  if (!isTrashed &&
      !canArchive &&
      !canStar &&
      !canLock &&
      !canTrash &&
      !canTimeline) {
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isTrashed) ...[
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text(l.restore),
              onTap: () {
                Navigator.pop(sheetContext);
                db.restoreThought(entry.id);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_forever, color: scheme.error),
              title: Text(l.deleteForever,
                  style: TextStyle(color: scheme.error)),
              onTap: () {
                Navigator.pop(sheetContext);
                confirmDelete(context, ref);
              },
            ),
          ] else ...[
            if (canTimeline)
              ListTile(
                leading: const Icon(Icons.timeline),
                title: Text(entry.timelineDay == null
                    ? l.timelineAdd
                    : l.timelineRemove),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setEntryTimeline(
                    context,
                    ref,
                    onTimeline: entry.timelineDay != null,
                  );
                },
              ),
            if (canTimeline && entry.timelineDay != null)
              ListTile(
                leading: const Icon(Icons.edit_calendar_outlined),
                title: Text(l.timelineChangeDay),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setEntryTimeline(context, ref, onTimeline: true);
                },
              ),
            if (canArchive)
              ListTile(
                leading: Icon(isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined),
                title: Text(isArchived ? l.unarchive : l.archive),
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (isArchived) {
                    db.unarchiveThought(entry.id);
                  } else {
                    db.archiveThought(entry.id);
                  }
                },
              ),
            if (canStar)
              ListTile(
                leading:
                    Icon(entry.starred ? Icons.star : Icons.star_border),
                title: Text(entry.starred ? l.unstar : l.star),
                onTap: () {
                  Navigator.pop(sheetContext);
                  db.setThoughtStarred(entry.id, !entry.starred);
                },
              ),
            if (canLock)
              ListTile(
                leading: Icon(
                    entry.locked ? Icons.lock_open : Icons.lock_outline),
                title: Text(entry.locked ? l.lockUnlockEntry : l.lockPrivate),
                onTap: () {
                  Navigator.pop(sheetContext);
                  db.setThoughtLocked(entry.id, !entry.locked);
                },
              ),
            if (canTrash)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l.moveToTrash),
                onTap: () {
                  Navigator.pop(sheetContext);
                  trashEntry(context, ref);
                },
              ),
          ],
        ],
      ),
    ),
  );
}

/// 把思绪加入/移出时间线；[onTimeline] 为当前状态，切换时弹日期选择。
Future<void> setEntryTimeline(
  BuildContext context,
  EntryRef ref, {
  required bool onTimeline,
}) async {
  final l = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final oldDay = ref.entry.timelineDay;
  if (onTimeline) {
    await ref.db.setThoughtTimelineDay(ref.entry.id, null);
    if (!context.mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.timelineRemoved),
        action: SnackBarAction(
          label: l.undo,
          onPressed: () => ref.db.setThoughtTimelineDay(ref.entry.id, oldDay),
        ),
      ),
    );
    return;
  }
  final now = DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: now,
    firstDate: DateTime(now.year - 20),
    lastDate: DateTime(now.year + 20),
    helpText: l.timelinePickDay,
  );
  if (picked == null || !context.mounted) return;
  await ref.db.setThoughtTimelineDay(ref.entry.id, formatDay(picked));
  if (!context.mounted) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(l.timelineAdded),
      action: SnackBarAction(
        label: l.undo,
        onPressed: () => ref.db.setThoughtTimelineDay(ref.entry.id, oldDay),
      ),
    ),
  );
}

/// 删除 = 移入回收站（可撤销；超过保留期自动永久清除）。
/// 私密条目需先解锁
Future<bool> trashEntry(BuildContext context, EntryRef ref) async {
  final entry = ref.entry;
  if (entry.locked) {
    final ok = await showLockVerify(context);
    if (!ok || !context.mounted) return false;
  }
  final l = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  await ref.db.trashThought(entry.id);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(l.movedToTrash),
      action: SnackBarAction(
        label: l.undo,
        onPressed: () => ref.db.restoreThought(entry.id),
      ),
    ),
  );
  return true;
}

/// 把思绪搬到另一个库（内容、标签、附件、评论、反应一并带走）
Future<bool> moveEntry(BuildContext context, EntryRef ref) async {
  final store = DataStore.instance;
  final others =
      store.spaces.where((s) => s.id != ref.space.id).toList(growable: false);
  if (others.isEmpty) return false;
  final l = AppLocalizations.of(context)!;
  final target = await showModalBottomSheet<SpaceMeta>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l.moveToSpaceTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final space in others)
                  ListTile(
                    leading: Icon(
                      Icons.folder_outlined,
                      color: space.color == null
                          ? Theme.of(context).colorScheme.primary
                          : Color(space.color!),
                    ),
                    title: Text(space.name),
                    onTap: () => Navigator.pop(context, space),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (target == null || !context.mounted) return false;
  try {
    await store.moveThought(ref, target);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.moveDone(target.name))),
      );
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.opFailed)),
      );
    }
    return false;
  }
}

/// 永久删除确认（回收站内）；返回是否确实删除。私密条目需先解锁
Future<bool> confirmDelete(BuildContext context, EntryRef ref) async {
  final entry = ref.entry;
  if (entry.locked) {
    final ok = await showLockVerify(context);
    if (!ok || !context.mounted) return false;
  }
  final l = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.deleteForever),
      content: Text(l.deleteForeverBody),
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
          child: Text(l.deleteForever),
        ),
      ],
    ),
  );
  if (ok == true) {
    await ref.db.deleteThought(entry.id);
  }
  return ok == true;
}
