import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/thoughts_db.dart';

void main() {
  late ThoughtsDb db;

  setUp(() {
    db = ThoughtsDb.connect(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('独立待办', () {
    test('新建后未完成在前，再按截止日与优先级排序', () async {
      await db.createTask(title: '无截止', priority: 2);
      final later = await db.createTask(title: '后天', dueDate: '2026-12-10');
      final urgent =
          await db.createTask(title: '紧急', dueDate: '2026-12-01', priority: 2);

      final tasks = await db.watchTasks().first;
      expect(tasks.map((t) => t.title), ['紧急', '后天', '无截止']);

      await db.setTaskDone(urgent, true);
      final after = await db.watchTasks().first;
      expect(after.last.id, urgent);
      expect(after.last.doneAt, isNotNull);
      expect(after.first.id, later);
    });

    test('更新、删除与关联思绪 uid', () async {
      final thoughtId =
          await db.insertThought(content: '关联我', day: '2026-12-01');
      final thought = await (db.select(db.thoughts)
            ..where((t) => t.id.equals(thoughtId)))
          .getSingle();
      final id = await db.createTask(title: '旧标题');

      await db.updateTask(
        id,
        title: '新标题',
        note: '备注',
        dueDate: '2026-12-05',
        priority: 1,
        remind: true,
        thoughtUid: thought.uid,
      );

      final task = await (db.select(db.todos)
            ..where((t) => t.id.equals(id)))
          .getSingle();
      expect(task.title, '新标题');
      expect(task.note, '备注');
      expect(task.dueDate, '2026-12-05');
      expect(task.priority, 1);
      expect(task.remind, isTrue);
      expect(task.thoughtUid, thought.uid);

      await db.setTaskDone(id, true);
      expect(await db.taskByUid(task.uid), isNotNull);
      await db.deleteTask(id);
      expect(await db.watchTasks().first, isEmpty);
    });
  });

  group('时间线', () {
    test('思绪加入与移出时间线', () async {
      final id = await db.insertThought(content: '去海边', day: '2026-12-01');
      await db.setThoughtTimelineDay(id, '2026-11-20');

      final onTimeline = await db.watchTimelineThoughts().first;
      expect(onTimeline, hasLength(1));
      expect(onTimeline.single.content, '去海边');
      expect(onTimeline.single.timelineDay, '2026-11-20');

      await db.setThoughtTimelineDay(id, null);
      expect(await db.watchTimelineThoughts().first, isEmpty);
    });

    test('归档思绪不出现在时间线', () async {
      final id = await db.insertThought(content: '已归档', day: '2026-12-01');
      await db.setThoughtTimelineDay(id, '2026-12-01');
      await db.archiveThought(id);
      expect(await db.watchTimelineThoughts().first, isEmpty);
    });
  });

  test('导出导入保留待办与时间线日期', () async {
    final thoughtId =
        await db.insertThought(content: '时间线思绪', day: '2026-12-01');
    await db.setThoughtTimelineDay(thoughtId, '2026-12-02');
    final thought = await (db.select(db.thoughts)
          ..where((t) => t.id.equals(thoughtId)))
        .getSingle();
    await db.createTask(
      title: '导出的待办',
      note: '说明',
      dueDate: '2026-12-03',
      priority: 2,
      remind: true,
      thoughtUid: thought.uid,
    );

    final data = await db.exportData();
    final target = ThoughtsDb.connect(NativeDatabase.memory());
    addTearDown(target.close);
    await target.importData(data);

    final thoughts = await target.watchTimelineThoughts().first;
    expect(thoughts, hasLength(1));
    expect(thoughts.single.timelineDay, '2026-12-02');

    final tasks = await target.watchTasks().first;
    expect(tasks, hasLength(1));
    expect(tasks.single.title, '导出的待办');
    expect(tasks.single.note, '说明');
    expect(tasks.single.dueDate, '2026-12-03');
    expect(tasks.single.priority, 2);
    expect(tasks.single.remind, isTrue);
    expect(tasks.single.thoughtUid, thought.uid);
  });
}
