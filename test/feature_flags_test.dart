import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roost/data/database_provider.dart';
import 'package:roost/data/features.dart';
import 'package:roost/data/meta_db.dart';
import 'package:roost/data/thoughts_db.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late DataStore store;

  DataStore openStore() => DataStore.forTest(
        openSpace: (name) =>
            ThoughtsDb.connect(NativeDatabase(File('${dir.path}/$name.sqlite'))),
        openMeta: (name) =>
            MetaDb.connect(NativeDatabase(File('${dir.path}/$name.sqlite'))),
      );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = await Directory.systemTemp.createTemp('roost-features');
    store = openStore();
    await store.init();
  });

  tearDown(() async {
    await store.closeAll();
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('每个数据库独立保存开关', () async {
    final first = store.spaces.first.id;
    await store.createSpace(name: '第二库');
    final second = store.activeSpace!.id;

    // 默认全部开启
    expect(store.feature('thought.search', spaceId: first), isTrue);
    expect(store.feature('thought.search', spaceId: second), isTrue);

    await store.setFeature('thought.search', false, spaceId: first);
    expect(store.feature('thought.search', spaceId: first), isFalse);
    expect(store.feature('thought.search', spaceId: second), isTrue);
    expect(
      (await store.handleFor(first).db.readFeatureFlags())['thought.search'],
      '0',
    );
  });

  test('未知 key 也能保存为字符串值', () async {
    expect(store.feature('experiment.newEditor'), isFalse);
    await store.setFeatureValue('experiment.newEditor', 'beta1');
    expect(
      (await store.activeDb.readFeatureFlags())['experiment.newEditor'],
      'beta1',
    );
    expect(store.feature('experiment.newEditor'), isFalse);
    await store.setFeatureValue('experiment.newEditor', '1');
    expect(store.feature('experiment.newEditor'), isTrue);

    await store.removeFeature('experiment.newEditor');
    expect(store.feature('experiment.newEditor'), isFalse);
    expect(
      (await store.activeDb.readFeatureFlags())
          .containsKey('experiment.newEditor'),
      isFalse,
    );
  });

  test('开关随备份导出导入', () async {
    await store.setFeature('thought.pin', false);
    await store.setFeatureValue('experiment.flag', '42');
    final payload = await store.exportAll();

    final otherDir = await Directory.systemTemp.createTemp('roost-features-2');
    final other = DataStore.forTest(
      openSpace: (name) => ThoughtsDb.connect(
          NativeDatabase(File('${otherDir.path}/$name.sqlite'))),
      openMeta: (name) => MetaDb.connect(
          NativeDatabase(File('${otherDir.path}/$name.sqlite'))),
    );
    await other.init();
    await other.importAll(payload);
    expect(other.feature('thought.pin'), isFalse);
    expect(
      (await other.activeDb.readFeatureFlags())['experiment.flag'],
      '42',
    );
    await other.closeAll();
    await otherDir.delete(recursive: true);
  });

  test('功能目录默认值可读，未知 key 默认关闭', () {
    expect(featureCatalog, isNotEmpty);
    expect(featureDefaultOf('module.tags'), isTrue);
    expect(featureDefaultOf('not.exists'), isFalse);
    expect(parseFeatureValue(null, 'module.tags'), isTrue);
    expect(parseFeatureValue('0', 'module.tags'), isFalse);
    expect(parseFeatureValue('true', 'not.exists'), isTrue);
  });
}
