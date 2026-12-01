import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/database_provider.dart';
import 'package:roost/data/tag_presets.dart';
import 'package:roost/data/meta_db.dart';
import 'package:roost/data/thoughts_db.dart';
import 'package:roost/data/views.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('roost-space-test');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  ThoughtsDb openSpace(String name) =>
      ThoughtsDb.connect(NativeDatabase(File('${tempDir.path}/$name.sqlite')));

  MetaDb openMeta(String name) =>
      MetaDb.connect(NativeDatabase(File('${tempDir.path}/$name.sqlite')));

  test('空间创建/切换/删除/重命名，数据库完全隔离', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    expect(store.ready, isTrue);
    expect(store.corrupted, isFalse);

    // 默认只有一个可写的空间 + 全部视图；其余由用户自行创建
    expect(store.spaces, hasLength(1));
    expect(store.views, hasLength(1));
    expect(store.activeView!.id, 'all');
    final spaceA = store.activeSpace!;
    final dbA = store.activeDb;
    await dbA.insertThought(
      content: 'A 库的思绪',
      day: '2026-09-19',
      createdAt: DateTime(2026, 9, 19, 8),
    );
    await dbA.getOrCreateTag('A标签');

    // 新建空间：自动切换，内容为空且仅含预设心情
    await store.createSpace(name: 'B 库');
    expect(store.spaces, hasLength(2));
    expect(store.activeSpace!.name, 'B 库');
    final dbB = store.activeDb;
    expect(await dbB.select(dbB.thoughts).get(), isEmpty);
    final moodCat = await dbB.watchMoodCategory().first;
    expect(await dbB.categoryTags(moodCat!.id), hasLength(moodPresets.length));

    // 切回 A：数据原样保留（硬隔离）
    await store.setActiveSpace(spaceA.id);
    final aThoughts = await store.activeDb.select(store.activeDb.thoughts).get();
    expect(aThoughts.single.content, 'A 库的思绪');
    expect(aThoughts.single.day, '2026-09-19');

    // 视图聚合：全部视图能看到 A 与 B 的条目
    await store.createSpace(name: 'C 库');
    final dbC = store.activeDb;
    await dbC.insertThought(
      content: 'C 库的思绪',
      day: '2026-09-20',
      createdAt: DateTime(2026, 9, 20, 9),
    );
    final allView = store.views.firstWhere((v) => v.id == 'all');
    final allEntries = await store.watchView(allView).first;
    expect(allEntries.map((e) => e.entry.content), contains('A 库的思绪'));
    expect(allEntries.map((e) => e.entry.content), contains('C 库的思绪'));

    // 单空间视图只聚合该空间（视图由用户创建）
    final viewA = await store.createView(
      name: 'A 视图',
      spaceIds: [spaceA.id],
    );
    final aEntries = await store.watchView(viewA).first;
    expect(aEntries.map((e) => e.entry.content), ['A 库的思绪']);

    // 过滤：星标
    final starredView = RoostView(
      id: 'starred-test',
      name: '星标',
      filter: const ViewFilter(starredOnly: true),
    );
    await store.activeDb.setThoughtStarred(
      (await store.activeDb.select(store.activeDb.thoughts).get()).single.id,
      true,
    );
    final starred = await store.watchView(starredView).first;
    expect(starred.map((e) => e.entry.content), ['C 库的思绪']);

    // 重命名
    final spaceB = store.spaces.firstWhere((s) => s.name == 'B 库');
    await store.renameSpace(spaceB.id, 'B 改');
    expect(store.spaces.any((s) => s.name == 'B 改'), isTrue);

    // 删除空间：至少保留一个
    await store.deleteSpace(spaceB.id);
    expect(store.spaces, hasLength(2));
    final remaining = store.spaces.length;
    for (final s in [...store.spaces]) {
      if (store.spaces.length <= 1) break;
      await store.deleteSpace(s.id);
    }
    expect(store.spaces, hasLength(1));
    await store.deleteSpace(store.spaces.first.id);
    expect(store.spaces, hasLength(1));
    expect(remaining, greaterThan(1));

    await store.closeAll();
  });

  test('meta 库持久化空间/视图/关系与当前选择', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final spaceId = await store.createSpace(name: '持久化库');
    final view = await store.createView(
      name: '持久化视图',
      spaceIds: [spaceId],
      filter: const ViewFilter(weekdays: {6, 7}),
      sort: ViewSort.created,
    );
    // 直接查 meta 表：视图↔空间关系确实落在 view_space_links
    final links = await store.metaDb.select(store.metaDb.viewSpaceLinks).get();
    expect(
      links.where((l) => l.viewId == view.id).map((l) => l.spaceId),
      [spaceId],
    );
    await store.closeAll();

    // 新实例只读 meta 库，即可恢复同样的注册表
    final store2 = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store2.init();
    expect(store2.spaces.any((s) => s.id == spaceId), isTrue);
    final restored = store2.views.firstWhere((v) => v.name == '持久化视图');
    expect(restored.spaceIds, [spaceId]);
    expect(restored.filter.weekdays, {6, 7});
    expect(restored.sort, ViewSort.created);
    expect(store2.activeSpace!.id, spaceId);
    await store2.closeAll();
  });

  test('视图排序按字数生效', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final db = store.activeDb;
    await db.insertThought(content: '短', day: '2026-08-01');
    await db.insertThought(
      content: '这一条明显更长一些',
      day: '2026-08-02',
    );
    final view = await store.createView(
      name: '按字数',
      spaceIds: const [],
      sort: ViewSort.length,
    );
    final refs = await store.watchView(view).first;
    expect(refs.first.entry.content, '这一条明显更长一些');

    await store.closeAll();
  });

  test('视图增删改与过滤条件', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();

    final created = await store.createView(
      name: '周末星标',
      spaceIds: const [],
      filter: const ViewFilter(weekdays: {6, 7}, starredOnly: true),
    );
    expect(store.views.any((v) => v.id == created.id), isTrue);
    await store.updateView(created.copyWith(name: '周末'));
    expect(store.views.firstWhere((v) => v.id == created.id).name, '周末');

    // 内置视图不可删除
    await store.deleteView('all');
    expect(store.views.any((v) => v.id == 'all'), isTrue);

    await store.deleteView(created.id);
    expect(store.views.any((v) => v.id == created.id), isFalse);

    await store.closeAll();
  });

  test('全局搜索跨库聚合、可含归档并排除私密', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final a = await store.createSpace(name: '库 A');
    final b = await store.createSpace(name: '库 B');
    final aId = await store.handleFor(a).db.insertThought(
          content: 'apple in A',
          day: '2026-01-05',
        );
    await store.handleFor(b).db.insertThought(
          content: 'apple in B',
          day: '2026-01-06',
        );
    await store.handleFor(b).db.insertThought(
          content: 'banana in B',
          day: '2026-01-06',
        );

    var results = await store.watchSearchAll(query: 'apple').first;
    expect(results.length, 2);
    expect(results.map((r) => r.space.name).toSet(), {'库 A', '库 B'});

    // 只搜指定库
    results = await store.watchSearchAll(query: 'apple', spaceId: a).first;
    expect(results.length, 1);
    expect(results.single.space.id, a);

    // 私密思绪有搜索词时排除
    await store.handleFor(a).db.setThoughtLocked(aId, true);
    results = await store.watchSearchAll(query: 'apple').first;
    expect(results.length, 1);
    expect(results.single.space.id, b);

    // 归档默认不出现，开启 includeArchived 后出现
    final bApple = (await store.handleFor(b).db.watchAllEntries().first)
        .firstWhere((e) => e.content.contains('apple'));
    await store.handleFor(b).db.archiveThought(bApple.id);
    results = await store.watchSearchAll(query: 'apple').first;
    expect(results, isEmpty);
    results = await store
        .watchSearchAll(query: 'apple', includeArchived: true)
        .first;
    expect(results.length, 1);

    await store.closeAll();
  });

  test('移动思绪到另一个库会带走标签与评论', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final a = await store.createSpace(name: '源库');
    final b = await store.createSpace(name: '目标库');
    final dbA = store.handleFor(a).db;
    final dbB = store.handleFor(b).db;
    final id = await dbA.insertThought(
      content: '搬家的思绪',
      day: '2026-02-01',
    );
    await dbA.setThoughtNormalTags(id, ['旅行']);
    await dbA.addComment(thoughtId: id, content: '一条评论');
    final entry = (await dbA.watchAllEntries().first).single;
    final tags = await dbA.tagsFor(id);

    final target = store.spaces.firstWhere((s) => s.id == b);
    final newId = await store.moveThought(
      EntryRef(handle: store.handleFor(a), entry: entry, tags: tags),
      target,
    );

    expect(await dbA.watchAllEntries().first, isEmpty);
    final moved = (await dbB.watchAllEntries().first).single;
    expect(moved.id, newId);
    expect(moved.content, '搬家的思绪');
    final movedTags = await dbB.tagsFor(newId);
    expect(movedTags.map((t) => t.tag.name), contains('旅行'));
    final comments = await dbB.watchCommentsFor(newId).first;
    expect(comments.single.content, '一条评论');

    await store.closeAll();
  });

  test('置顶思绪排在列表最前', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final db = store.activeDb;
    final older = await db.insertThought(
      content: '较早的',
      day: '2026-03-01',
    );
    final newer = await db.insertThought(
      content: '较新的',
      day: '2026-03-02',
    );
    await db.setThoughtPinned(older, true);

    final list = await db.watchAllEntries().first;
    expect(list.first.id, older);
    expect(list.first.pinnedAt, isNotNull);
    expect(list.last.id, newer);

    // 视图层同样置顶优先
    final view = const RoostView(id: 'all', name: '全部', builtin: true);
    final refs = await store.watchView(view).first;
    expect(refs.first.id, older);

    await db.setThoughtPinned(older, false);
    final unpinned = await db.watchAllEntries().first;
    expect(unpinned.first.id, newer);

    await store.closeAll();
  });

  test('草稿保存、恢复与删除清理', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final db = store.activeDb;

    // 新建草稿
    await db.saveDraft(content: '没写完的', day: '2026-04-01');
    final draft = await db.draftFor(null);
    expect(draft, isNotNull);
    expect(draft!.content, '没写完的');
    await db.deleteDraft(null);
    expect(await db.draftFor(null), isNull);

    // 已有思绪的草稿随移入回收站一起清理
    final id = await db.insertThought(content: '正文', day: '2026-04-02');
    await db.saveDraft(thoughtId: id, content: '修改中的正文', day: '2026-04-02');
    expect(await db.draftFor(id), isNotNull);
    await db.trashThought(id);
    expect(await db.draftFor(id), isNull);

    await store.closeAll();
  });

  test('任意文件附件保留文件名与字节', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final db = store.activeDb;
    final thoughtId = await db.insertThought(content: '带文件', day: '2026-05-01');
    final att = await db.insertAttachment(
      thoughtId: thoughtId,
      kind: AttachmentKind.file,
      mime: 'application/pdf',
      bytes: [1, 2, 3],
      name: '合同.pdf',
    );
    expect(att.name, '合同.pdf');
    expect(att.sizeBytes, 3);
    expect(await db.attachmentData(att.id), [1, 2, 3]);
    final list = await db.watchAttachmentsFor(thoughtId).first;
    expect(list.single.kind, AttachmentKind.file);

    await store.closeAll();
  });

  test('日历事件提醒偏移可保存与读取', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final db = store.activeDb;
    final typeId = await db.createEventType(
      name: '纪念日',
      color: 0xFF5C7C6D,
    );
    final eventId = await db.insertEvent(
      typeId: typeId,
      startDate: '2026-06-01',
      title: '提醒我',
      remindMinutes: 1440,
    );
    final events = await db.watchEvents().first;
    final event = events.firstWhere((e) => e.id == eventId);
    expect(event.remindMinutes, 1440);

    await store.closeAll();
  });

  test('标签合并迁移关联并删除源标签', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DataStore.forTest(openSpace: openSpace, openMeta: openMeta);
    await store.init();
    final db = store.activeDb;
    final thoughtId = await db.insertThought(content: '合并测试', day: '2026-07-01');
    final a = await db.getOrCreateTag('旧标签');
    final b = await db.getOrCreateTag('新标签');
    await db.setThoughtNormalTags(thoughtId, ['旧标签']);

    final moved = await db.mergeTag(a.id, b.id);
    expect(moved, 1);
    final tags = await db.tagsFor(thoughtId);
    expect(tags.map((t) => t.tag.name), ['新标签']);
    expect(await db.tagByName('旧标签'), isNull);

    await store.closeAll();
  });
}
