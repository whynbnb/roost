import 'package:drift/drift.dart';

/// 管理库中的子库注册表：每个子库一个完整独立的 SQLite 文件
@DataClassName('SpaceRecord')
class SpaceRecords extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get file => text()();
  IntColumn get color => integer().nullable()();
  IntColumn get icon => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 跨库视图定义：只保存筛选条件，不复制任何子库数据
@DataClassName('ViewRecord')
class ViewRecords extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get builtin => boolean().withDefault(const Constant(false))();
  BoolColumn get starredOnly => boolean().withDefault(const Constant(false))();
  TextColumn get keyword => text().withDefault(const Constant(''))();
  TextColumn get fromDay => text().nullable()();
  TextColumn get toDay => text().nullable()();
  // 逗号分隔的星期（1=周一 … 7=周日）；空 = 不限制
  TextColumn get weekdays => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  // 条目排序：0 记录日 / 1 创建时间 / 2 更新时间 / 3 字数
  IntColumn get sortMode => integer().withDefault(const Constant(0))();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 视图 ↔ 子库：多对多。没有行 = 该视图聚合全部子库
@DataClassName('ViewSpaceLink')
class ViewSpaceLinks extends Table {
  TextColumn get viewId =>
      text().references(ViewRecords, #id, onDelete: KeyAction.cascade)();
  TextColumn get spaceId =>
      text().references(SpaceRecords, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {viewId, spaceId};
}

/// 管理库自己的键值设置（当前库、当前视图等）
@DataClassName('MetaSetting')
class MetaSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// 同步删除墓碑：库/视图被删除后保留 id
@DataClassName('MetaTombstone')
class MetaTombstones extends Table {
  TextColumn get kind => text()();
  TextColumn get id => text()();
  IntColumn get deletedAt => integer()();

  @override
  Set<Column> get primaryKey => {kind, id};
}
