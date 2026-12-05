import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/database_provider.dart';
import 'package:roost/data/meta_db.dart';
import 'package:roost/data/sync/space_sync.dart';
import 'package:roost/data/sync/sync_service.dart';
import 'package:roost/data/thoughts_db.dart';
import 'package:roost/data/views.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirA;
  late Directory dirB;
  late Directory syncRoot;
  late DataStore a;
  late DataStore b;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dirA = await Directory.systemTemp.createTemp('roost-sync-a');
    dirB = await Directory.systemTemp.createTemp('roost-sync-b');
    syncRoot = await Directory.systemTemp.createTemp('roost-sync-root');
    a = DataStore.forTest(
      openSpace: (name) =>
          ThoughtsDb.connect(NativeDatabase(File('${dirA.path}/$name.sqlite'))),
      openMeta: (name) =>
          MetaDb.connect(NativeDatabase(File('${dirA.path}/$name.sqlite'))),
    );
    b = DataStore.forTest(
      openSpace: (name) =>
          ThoughtsDb.connect(NativeDatabase(File('${dirB.path}/$name.sqlite'))),
      openMeta: (name) =>
          MetaDb.connect(NativeDatabase(File('${dirB.path}/$name.sqlite'))),
    );
    await a.init();
    await b.init();
  });

  tearDown(() async {
    await a.closeAll();
    await b.closeAll();
    for (final d in [dirA, dirB, syncRoot]) {
      if (d.existsSync()) await d.delete(recursive: true);
    }
  });

  Future<void> sync(DataStore store, String device) =>
      SyncService(store: store, deviceId: device, rootPath: syncRoot.path)
          .syncNow();

  test('SpaceSync 冲突按 updatedAt 决胜，墓碑删除优先', () async {
    SharedPreferences.setMockInitialValues({});
    final db = ThoughtsDb.connect(NativeDatabase.memory());
    addTearDown(db.close);
    final id = await db.insertThought(content: '本地版本', day: '2026-01-01');
    final local = (await db.select(db.thoughts).get()).single;
    final uid = local.uid;
    final base = local.updatedAt;

    Map<String, dynamic> snapshot(String content, int updatedAt) => {
          'kind': 'roost-space-snapshot',
          'records': {
            'thoughts': [
              {
                'uid': uid,
                'content': content,
                'day': '2026-01-01',
                'createdAt': local.createdAt,
                'updatedAt': updatedAt,
                'archivedAt': null,
                'deletedAt': null,
                'locked': false,
                'starred': false,
                'pinnedAt': null,
                'tagUids': const <String>[],
                'categoryUids': const <String>[],
              },
            ],
          },
          'tombstones': const <Map<String, dynamic>>[],
        };

    // 远端更新更晚 → 远端胜
    await SpaceSync.import(
      db,
      snapshot('远端新版本', base + 1000),
      readBlob: (_) async => null,
    );
    expect(
      (await (db.select(db.thoughts)..where((t) => t.id.equals(id)))
              .getSingle())
          .content,
      '远端新版本',
    );

    // 远端更新更早 → 本地保留
    final localUpdated = (await db.select(db.thoughts).get()).single.updatedAt;
    await SpaceSync.import(
      db,
      snapshot('更早的远端版本', localUpdated - 1000),
      readBlob: (_) async => null,
    );
    expect(
      (await (db.select(db.thoughts)..where((t) => t.id.equals(id)))
              .getSingle())
          .content,
      '远端新版本',
    );

    // 墓碑晚于记录 → 删除
    await SpaceSync.import(
      db,
      {
        'kind': 'roost-space-snapshot',
        'records': const {},
        'tombstones': [
          {
            'uid': uid,
            'entity': 'thought',
            'deletedAt': localUpdated + 1000,
          },
        ],
      },
      readBlob: (_) async => null,
    );
    expect(await db.select(db.thoughts).get(), isEmpty);
    expect(await db.select(db.syncTombstones).get(), hasLength(1));
  });

  test('思绪与标签跨设备同步，删除可传播', () async {
    final dbA = a.activeDb;
    final thoughtId = await dbA.insertThought(
      content: '第一版',
      day: '2026-01-01',
    );
    await dbA.addNormalTag(thoughtId, '同步标签');
    final uid = (await (dbA.select(dbA.thoughts)
              ..where((t) => t.id.equals(thoughtId)))
            .getSingle())
        .uid;

    // 双方完成一次完整握手（各自导出/吸收一次）
    await sync(a, 'A');
    await sync(b, 'B');
    await sync(a, 'A');

    // 内置默认库跨设备合并为同一个逻辑库（本机默认库）
    final spaceB = b.activeSpace!;
    final dbB = b.handleFor(spaceB.id).db;
    expect(
      (await dbB.select(dbB.thoughts).get()).single.content,
      '第一版',
    );
    expect(
      (await dbB.watchTagsWithCount().first)
          .any((t) => t.tag.name == '同步标签'),
      isTrue,
    );

    // 单端编辑：正常 trigger 推进 updatedAt，另一侧应收到
    await dbA.updateThought(thoughtId, '第二版');
    await sync(a, 'A');
    await sync(b, 'B');
    expect(
      (await (dbB.select(dbB.thoughts)..where((t) => t.uid.equals(uid)))
              .getSingle())
          .content,
      '第二版',
    );

    // 删除（硬删 → 墓碑）传播
    await dbA.deleteThought(thoughtId);
    await sync(a, 'A');
    await sync(b, 'B');
    await sync(a, 'A');
    expect(await dbB.select(dbB.thoughts).get(), isEmpty);
    expect(await dbA.select(dbA.thoughts).get(), isEmpty);
  });

  test('备份导出导入保留同步 uid 与墓碑', () async {
    final dbA = a.activeDb;
    final keepId = await dbA.insertThought(content: '保留', day: '2026-03-01');
    final dropId = await dbA.insertThought(content: '删除', day: '2026-03-02');
    final keepUid = (await (dbA.select(dbA.thoughts)
              ..where((t) => t.id.equals(keepId)))
            .getSingle())
        .uid;
    final dropUid = (await (dbA.select(dbA.thoughts)
              ..where((t) => t.id.equals(dropId)))
            .getSingle())
        .uid;
    await dbA.deleteThought(dropId);

    final payload = await a.exportAll();
    await b.importAll(payload);

    final spaceId = a.activeSpace!.id;
    final dbB = b.handleFor(spaceId).db;
    final kept = await (dbB.select(dbB.thoughts)
          ..where((t) => t.uid.equals(keepUid)))
        .getSingle();
    expect(kept.content, '保留');
    expect(await dbB.select(dbB.thoughts).get(), hasLength(1));
    expect(
      (await dbB.select(dbB.syncTombstones).get())
          .any((t) => t.uid == dropUid),
      isTrue,
    );
  });

  test('新建空间与视图跨设备同步', () async {
    final spaceId = await a.createSpace(name: '共享库');
    await a.createView(
      name: '共享视图',
      spaceIds: [spaceId],
      filter: const ViewFilter(starredOnly: true, keyword: '同步'),
      sort: ViewSort.updated,
    );
    final dbA = a.handleFor(spaceId).db;
    await dbA.insertThought(content: '共享库里的思绪', day: '2026-02-02');

    await sync(a, 'A');
    await sync(b, 'B');

    final shared = b.spaces.firstWhere((s) => s.name == '共享库');
    expect(shared.id, spaceId);
    final view = b.views.firstWhere((v) => v.name == '共享视图');
    expect(view.spaceIds, [spaceId]);
    expect(view.filter.starredOnly, isTrue);
    expect(view.sort, ViewSort.updated);

    final dbB = b.handleFor(shared.id).db;
    final thoughts = await dbB.select(dbB.thoughts).get();
    expect(thoughts.single.content, '共享库里的思绪');

    // 删除视图也会传播
    await a.deleteView(view.id);
    await sync(a, 'A');
    await sync(b, 'B');
    expect(b.views.any((v) => v.id == view.id), isFalse);
  });

  test('功能开关按数据库同步并遵循 LWW', () async {
    final aSpace = a.activeSpace!.id;
    await a.setFeature('thought.search', false, spaceId: aSpace);
    await sync(a, 'A');
    await sync(b, 'B');
    final bSpace = b.activeSpace!.id;
    expect(b.feature('thought.search', spaceId: bSpace), isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 5));
    await b.setFeature('thought.search', true, spaceId: bSpace);
    await sync(b, 'B');
    await sync(a, 'A');
    expect(a.feature('thought.search', spaceId: aSpace), isTrue);
  });

  test('SpaceSync 合并待办与思绪时间线日期', () async {
    final db = ThoughtsDb.connect(NativeDatabase.memory());
    addTearDown(db.close);

    await SpaceSync.import(
      db,
      {
        'kind': 'roost-space-snapshot',
        'records': {
          'thoughts': [
            {
              'uid': 'th-1',
              'content': '时间线思绪',
              'day': '2026-12-01',
              'createdAt': 1000,
              'updatedAt': 1000,
              'timelineDay': '2026-12-02',
            },
          ],
          'todos': [
            {
              'uid': 'td-1',
              'title': '远端待办',
              'note': '备注',
              'dueDate': '2026-12-03',
              'doneAt': null,
              'priority': 2,
              'remind': true,
              'thoughtUid': 'th-1',
              'createdAt': 1000,
              'updatedAt': 1000,
            },
          ],
        },
        'tombstones': const [],
      },
      readBlob: (_) async => null,
    );

    final thoughts = await db.watchTimelineThoughts().first;
    expect(thoughts.single.timelineDay, '2026-12-02');
    var tasks = await db.watchTasks().first;
    expect(tasks.single.title, '远端待办');
    expect(tasks.single.priority, 2);
    expect(tasks.single.remind, isTrue);
    expect(tasks.single.thoughtUid, 'th-1');

    // 更新的版本覆盖旧版本
    await SpaceSync.import(
      db,
      {
        'kind': 'roost-space-snapshot',
        'records': {
          'todos': [
            {
              'uid': 'td-1',
              'title': '更新后的待办',
              'note': '',
              'dueDate': null,
              'doneAt': 3000,
              'priority': 0,
              'thoughtUid': 'th-1',
              'createdAt': 1000,
              'updatedAt': 2000,
            },
          ],
        },
        'tombstones': const [],
      },
      readBlob: (_) async => null,
    );
    tasks = await db.watchTasks().first;
    expect(tasks.single.title, '更新后的待办');
    expect(tasks.single.doneAt, 3000);
  });
}
