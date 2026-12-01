import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/tag_presets.dart';
import 'package:roost/data/thoughts_db.dart';
import 'package:roost/data/views.dart';

void main() {
  group('思绪库', () {
    late ThoughtsDb db;

    setUp(() {
      db = ThoughtsDb.connect(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    Future<ThoughtEntry> insert(
      String content, {
      required String day,
      DateTime? createdAt,
      bool locked = false,
    }) async {
      final id = await db.insertThought(
        content: content,
        day: day,
        createdAt: createdAt ?? DateTime(2026, 9, 20, 10),
        locked: locked,
      );
      return (db.select(db.thoughts)..where((t) => t.id.equals(id))).getSingle();
    }

    test('新建/更新记录日/星标/私密', () async {
      final e = await insert('第一条', day: '2026-09-20');
      expect(e.content, '第一条');
      expect(e.locked, isFalse);
      expect(e.starred, isFalse);

      await db.updateThought(e.id, '改过', day: '2026-09-19');
      await db.setThoughtStarred(e.id, true);
      await db.setThoughtLocked(e.id, true);
      final updated =
          await (db.select(db.thoughts)..where((t) => t.id.equals(e.id)))
              .getSingle();
      expect(updated.content, '改过');
      expect(updated.day, '2026-09-19');
      expect(updated.starred, isTrue);
      expect(updated.locked, isTrue);

      // 不传 day 不改日期
      await db.updateThought(e.id, '再改');
      expect(
        (await (db.select(db.thoughts)..where((t) => t.id.equals(e.id)))
                .getSingle())
            .day,
        '2026-09-19',
      );
    });

    test('搜索：关键词排除私密，空查询保留私密', () async {
      await insert('公开内容', day: '2026-09-20');
      await insert('私密内容', day: '2026-09-20', locked: true);

      final searching = await db.watchSearch('内容').first;
      expect(searching.map((e) => e.content), ['公开内容']);

      final browsing = await db.watchSearch('').first;
      expect(browsing, hasLength(2));
    });

    test('按日/星标/归档/回收站', () async {
      final a = await insert('A', day: '2026-09-20');
      final b = await insert('B', day: '2026-09-19');
      await db.setThoughtStarred(b.id, true);

      expect((await db.watchDay('2026-09-20').first).single.content, 'A');
      expect((await db.watchStarredEntries().first).single.content, 'B');

      await db.archiveThought(a.id);
      expect((await db.watchArchivedEntries().first).single.content, 'A');
      expect((await db.watchAllEntries().first).map((e) => e.content), ['B']);

      await db.trashThought(b.id);
      expect((await db.watchTrashedEntries().first).single.content, 'B');
      await db.restoreThought(b.id);
      expect((await db.watchAllEntries().first).map((e) => e.content), ['B']);
      await db.unarchiveThought(a.id);
      expect((await db.watchAllEntries().first), hasLength(2));
    });

    test('回收站超期清理', () async {
      final e = await insert('过期', day: '2026-09-20');
      await db.trashThought(e.id);
      // 手动把删除时间改到 8 天前
      await (db.update(db.thoughts)..where((t) => t.id.equals(e.id))).write(
        ThoughtsCompanion(
          deletedAt: Value(DateTime.now()
              .subtract(const Duration(days: 8))
              .millisecondsSinceEpoch),
        ),
      );
      expect(await db.purgeExpiredTrash(), 1);
      expect(await db.select(db.thoughts).get(), isEmpty);
    });

    test('高级标签组与普通标签', () async {
      // 内置心情组已播种
      final mood = await db.watchMoodCategory().first;
      expect(mood, isNotNull);
      expect(await db.categoryTags(mood!.id), hasLength(moodPresets.length));

      final catId = await db.createTagCategory(name: '天气', multi: true);
      final sunny = await db.getOrCreateTag('晴', categoryId: catId);
      final rainy = await db.getOrCreateTag('雨', categoryId: catId);
      expect(sunny.categoryId, catId);

      final e = await insert('今天很好', day: '2026-09-20');
      await db.setThoughtNormalTags(e.id, ['生活', '随笔']);
      await db.addThoughtCategory(e.id, catId);
      await db.setThoughtCategoryTags(e.id, catId, ['晴', '雨']);

      final tags = await db.tagsFor(e.id);
      expect(tags.where((t) => t.isNormal).map((t) => t.tag.name),
          containsAll(['生活', '随笔']));
      expect(tags.where((t) => t.category?.id == catId).length, 2);

      final allTags = await db.watchAllThoughtTags().first;
      expect(allTags[e.id], hasLength(4));
      final counts = await db.watchTagsWithCount().first;
      expect(counts.firstWhere((t) => t.tag.name == '生活').count, 1);

      // 重命名合并同名普通标签
      final life = await db.tagByName('生活');
      await db.renameTag(life!.id, '随笔');
      final after = await db.tagsFor(e.id);
      expect(after.where((t) => t.isNormal).map((t) => t.tag.name), ['随笔']);

      // 删除标签组级联清理选项与关联
      await db.deleteTagCategory(catId);
      final now = await db.tagsFor(e.id);
      expect(now.where((t) => t.category?.id == catId), isEmpty);
      expect(rainy.name, '雨');
    });

    test('同名标签唯一：重复获取返回同一条', () async {
      final a = await db.getOrCreateTag('同名');
      final b = await db.getOrCreateTag('同名');
      expect(b.id, a.id);
      final rows = await db.select(db.tags).get();
      expect(rows.where((t) => t.name == '同名').length, 1);
    });

    test('模板排序与增删改', () async {
      final a = await db.createEntryTemplate(name: 'A', content: 'a');
      final b = await db.createEntryTemplate(name: 'B', content: 'b');
      expect((await db.watchEntryTemplates().first).map((t) => t.name),
          ['A', 'B']);

      await db.moveEntryTemplate(b, -1);
      expect((await db.watchEntryTemplates().first).map((t) => t.name),
          ['B', 'A']);
      await db.updateEntryTemplate(a, name: 'A2', content: 'a2');
      expect(
          (await db.watchEntryTemplates().first)
              .firstWhere((t) => t.id == a)
              .name,
          'A2');
      await db.deleteEntryTemplate(b);
      expect(await db.watchEntryTemplates().first, hasLength(1));
    });

    test('附件：元数据与二进制', () async {
      final e = await insert('带图', day: '2026-09-20');
      final att = await db.insertAttachment(
        thoughtId: e.id,
        kind: AttachmentKind.image,
        mime: 'image/png',
        bytes: [1, 2, 3, 4],
      );
      expect(att.sizeBytes, 4);
      expect(await db.attachmentData(att.id), [1, 2, 3, 4]);
      expect((await db.watchAttachmentsFor(e.id).first).single.id, att.id);
      await db.deleteAttachment(att.id);
      expect(await db.watchAttachmentsFor(e.id).first, isEmpty);
    });

    test('评论与反应', () async {
      final e = await insert('互动', day: '2026-09-20');
      await db.addComment(thoughtId: e.id, content: '评论');
      await db.addReaction(thoughtId: e.id, kind: ReactionKind.love);
      expect((await db.watchCommentsFor(e.id).first).single.content, '评论');
      expect((await db.watchReactionsFor(e.id).first).single.kind,
          ReactionKind.love);
    });

    test('导出后导入：去重合并', () async {
      final e = await insert('导出内容', day: '2026-09-20');
      await db.setThoughtNormalTags(e.id, ['标签']);
      final payload = await db.exportData();
      expect(payload['kind'], 'space');

      final other = ThoughtsDb.connect(NativeDatabase.memory());
      final count = await other.importData(payload);
      expect(count, 1);
      final rows = await other.select(other.thoughts).get();
      expect(rows.single.content, '导出内容');
      final tags = await other.tagsFor(rows.single.id);
      expect(tags.single.tag.name, '标签');

      // 再次导入同数据不重复
      expect(await other.importData(payload), 0);
      await other.close();
    });
  });

  group('日历库', () {
    late ThoughtsDb cal;

    setUp(() {
      cal = ThoughtsDb.connect(NativeDatabase.memory());
    });

    tearDown(() async {
      await cal.close();
    });

    Future<int> makeTaskType() async {
      return cal.createEventType(
        name: '任务',
        color: 0xFF4A7DC4,
        statuses: [
          EventStatusesCompanion.insert(
            typeId: 0,
            name: '未完成',
            color: 0xFF9E9E9E,
          ),
          EventStatusesCompanion.insert(
            typeId: 0,
            name: '已完成',
            color: 0xFF4CAF50,
            isDone: const Value(true),
          ),
        ],
      );
    }

    test('类型/状态/事件与待办完成', () async {
      final typeId = await makeTaskType();
      final statuses = await cal.statusesFor(typeId);
      expect(statuses, hasLength(2));

      final eventId = await cal.insertEvent(
        typeId: typeId,
        startDate: '2026-09-20',
        title: '写周报',
        statusId: statuses.first.id,
      );
      final todos = await cal.watchTodos().first;
      expect(todos.single.event.id, eventId);
      expect(todos.single.type.name, '任务');

      await cal.completeTodo(todos.single);
      expect(await cal.watchTodos().first, isEmpty);

      // 撤销
      await cal.setEventStatus(eventId, statuses.first.id);
      expect(await cal.watchTodos().first, hasLength(1));
    });

    test('计数器增减与删除', () async {
      final typeId = await cal.createEventType(
        name: '喝水',
        color: 0xFF4AA0A8,
        counter: true,
      );
      await cal.incrementCounter(typeId: typeId, date: '2026-09-20');
      await cal.incrementCounter(typeId: typeId, date: '2026-09-20');
      var events = await cal.select(cal.calendarEvents).get();
      expect(events.single.count, 2);
      await cal.decrementCounter(typeId: typeId, date: '2026-09-20');
      events = await cal.select(cal.calendarEvents).get();
      expect(events.single.count, 1);
      await cal.decrementCounter(typeId: typeId, date: '2026-09-20');
      expect(await cal.select(cal.calendarEvents).get(), isEmpty);
    });

    test('每年循环事件展开到指定年份', () async {
      final typeId = await cal.createEventType(
        name: '生日',
        color: 0xFFB06A4A,
        kind: EventTypeKind.birthday,
      );
      final id = await cal.insertEvent(
        typeId: typeId,
        startDate: '2020-03-08',
        title: '生日',
        recurrence: EventRecurrence.yearly,
      );
      final event = (await cal.select(cal.calendarEvents).get()).single;
      expect(ThoughtsDb.eventDaysInYear(event, 2026), ['2026-03-08']);
      expect(id, greaterThan(0));
    });

    test('每周/每月重复展开与下次发生', () async {
      final typeId = await cal.createEventType(
        name: '例行',
        color: 0xFF5C7C6D,
      );
      await cal.insertEvent(
        typeId: typeId,
        startDate: '2026-01-05',
        title: '每周',
        recurrence: EventRecurrence.weekly,
      );
      await cal.insertEvent(
        typeId: typeId,
        startDate: '2026-01-31',
        title: '每月',
        recurrence: EventRecurrence.monthly,
      );
      final events = await cal.select(cal.calendarEvents).get();
      final weekly = events.firstWhere((e) => e.title == '每周');
      final monthly = events.firstWhere((e) => e.title == '每月');
      final weekDays = ThoughtsDb.eventDaysInYear(weekly, 2026);
      expect(weekDays.first, '2026-01-05');
      expect(weekDays[1], '2026-01-12');
      expect(weekDays.length, 52);
      // 1 月 31 日起每月只有 1/3/5/7/8/10/12 月有 31 号
      final monthDays = ThoughtsDb.eventDaysInYear(monthly, 2026);
      expect(monthDays.first, '2026-01-31');
      expect(monthDays.contains('2026-02-28'), isFalse);
      expect(monthDays.contains('2026-03-31'), isTrue);
      // 下一次发生
      final next = ThoughtsDb.nextOccurrence(weekly, DateTime(2026, 2, 1));
      expect(next, DateTime(2026, 2, 2));
    });

    test('日期设置独立存放', () async {
      expect(await cal.weekStartIndex, isNull);
      await cal.setWeekStartIndex(1);
      expect(await cal.weekStartIndex, 1);
    });

    test('日历导出后导入', () async {
      final typeId = await makeTaskType();
      await cal.insertEvent(
        typeId: typeId,
        startDate: '2026-09-20',
        title: '事件',
      );
      final payload = await cal.exportData();
      final other = ThoughtsDb.connect(NativeDatabase.memory());
      await other.importData(payload);
      expect(await other.select(other.calendarEvents).get(), hasLength(1));
      // 再导入同一份备份：按 uid 幂等，不重复建类型/状态/事件
      await other.importData(payload);
      expect(await other.select(other.eventTypes).get(), hasLength(1));
      expect(await other.select(other.eventStatuses).get(), hasLength(2));
      expect(await other.select(other.calendarEvents).get(), hasLength(1));
      await other.close();
    });
  });

  group('视图过滤', () {
    Future<ThoughtEntry> entry({
      required String day,
      bool starred = false,
      String content = '',
    }) async =>
        ThoughtEntry(
          id: 1,
          uid: 'view-entry',
          content: content,
          day: day,
          createdAt: 0,
          updatedAt: 0,
          locked: false,
          starred: starred,
        );

    test('周末 / 星标 / 关键词 / 日期范围', () async {
      // 2026-09-19 周六，2026-09-21 周一
      const weekend = ViewFilter(weekdays: {6, 7});
      expect(weekend.matches(await entry(day: '2026-09-19')), isTrue);
      expect(weekend.matches(await entry(day: '2026-09-21')), isFalse);

      const starred = ViewFilter(starredOnly: true);
      expect(starred.matches(await entry(day: '2026-09-19', starred: true)),
          isTrue);
      expect(starred.matches(await entry(day: '2026-09-19')), isFalse);

      const keyword = ViewFilter(keyword: '周报');
      expect(
        keyword.matches(await entry(day: '2026-09-19', content: '写周报')),
        isTrue,
      );
      expect(
        keyword.matches(await entry(day: '2026-09-19', content: '写日报')),
        isFalse,
      );

      const range = ViewFilter(fromDay: '2026-09-01', toDay: '2026-09-30');
      expect(range.matches(await entry(day: '2026-09-19')), isTrue);
      expect(range.matches(await entry(day: '2026-10-01')), isFalse);
    });

    test('RoostView JSON 往返', () {
      const view = RoostView(
        id: 'v1',
        name: '周末',
        spaceIds: ['a', 'b'],
        filter: ViewFilter(weekdays: {6, 7}, starredOnly: true),
      );
      final back = RoostView.fromJson(view.toJson());
      expect(back.id, 'v1');
      expect(back.spaceIds, ['a', 'b']);
      expect(back.filter.weekdays, {6, 7});
      expect(back.filter.starredOnly, isTrue);
    });
  });
}
