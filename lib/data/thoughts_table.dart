import 'package:drift/drift.dart';

import 'ids.dart';

/// 高级标签组：一组预设选项（心情、天气、食物、洗澡状态…）。
/// 内置的"心情"组由种子创建（builtin = true，不可删除）。
/// 每条思绪按需"添加标签组"后才出现该组的候选项
@DataClassName('TagCategory')
class TagCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  // TagCategory.multi = true 时组内可多选，否则单选
  BoolColumn get multi => boolean().withDefault(const Constant(false))();
  // 内置（种子创建，不可删除/改名）
  BoolColumn get builtin => boolean().withDefault(const Constant(false))();
  // ARGB32，null = 使用主题默认
  IntColumn get color => integer().nullable()();
  // Material Icons codepoint，null = 无图标
  IntColumn get icon => integer().nullable()();
  // 单字符图标（emoji/任意字符），与 icon 互斥，glyph 优先
  TextColumn get glyph => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 纯粹的思绪：只有内容、记录日、状态与私密/星标。
/// 日历事件、生日、节假日等不再借用这张表（见本库自己的日历表）
@DataClassName('ThoughtEntry')
class Thoughts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get content => text()();
  // 用户所属的"记录日"（本地日期，yyyy-MM-dd）
  TextColumn get day => text()();
  // 创建时间（UTC 时间戳毫秒）
  IntColumn get createdAt => integer()();
  // 最后修改时间（UTC 时间戳毫秒）
  IntColumn get updatedAt => integer()();
  // 归档时间（UTC 毫秒）；非空即已归档。归档 ≠ 删除，归档视图始终可见
  IntColumn get archivedAt => integer().nullable()();
  // 移入回收站时间（UTC 毫秒）；超过保留期后由 purge 永久清除
  IntColumn get deletedAt => integer().nullable()();
  // 私密：不参与搜索与漫步，查看详情需先通过应用锁（PIN/图案）
  BoolColumn get locked => boolean().withDefault(const Constant(false))();
  // 星标/收藏：在"收藏"视图中汇总展示
  BoolColumn get starred => boolean().withDefault(const Constant(false))();
  // 置顶时间（UTC 毫秒）；非空即置顶，列表排序优先
  IntColumn get pinnedAt => integer().nullable()();
  // 加入时间线后的展示日期（yyyy-MM-dd）；null = 不在时间线上
  TextColumn get timelineDay => text().nullable()();
  // 同步标识（跨设备稳定 id）
  TextColumn get uid => text().clientDefault(newUid)();
}

/// 标签：categoryId 为空 = 普通标签（自由输入、多选）；
/// 非空 = 高级标签组的候选值（预设选项，单选/多选由组决定）
@DataClassName('Tag')
class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get categoryId => integer()
      .nullable()
      .references(TagCategories, #id, onDelete: KeyAction.cascade)();
  // 自定义图标（Material Icons codepoint），null = 无图标
  IntColumn get icon => integer().nullable()();
  // 自定义字符图标（任意 emoji/字符），null = 无；与 icon 互斥，glyph 优先
  TextColumn get glyph => text().nullable()();
  // 自定义颜色（ARGB32），null = 使用主题默认
  IntColumn get color => integer().nullable()();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 思绪 ↔ 标签 多对多联结表（普通标签与高级标签值共用）
@DataClassName('ThoughtTag')
class ThoughtTags extends Table {
  IntColumn get thoughtId =>
      integer().references(Thoughts, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId =>
      integer().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {thoughtId, tagId};
}

/// 思绪 ↔ 高级标签组 关联：给某条思绪"添加"了哪些标签组。
/// 添加后编辑器才显示该组的候选项（即使一个值都没选也保留关联）
@DataClassName('ThoughtCategory')
class ThoughtCategories extends Table {
  IntColumn get thoughtId =>
      integer().references(Thoughts, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId =>
      integer().references(TagCategories, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {thoughtId, categoryId};
}

/// 写作模板：一段多行文本（如"今日三问"），写思绪时一键插入编辑器。
/// 纯辅助文本，不与思绪产生关联；模板属于某个空间（库）
@DataClassName('EntryTemplate')
class EntryTemplates extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get content => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 编辑器草稿：每个思绪一份，新建草稿用 key = 'new'。
/// 保存或明确丢弃后删除；崩溃/意外关闭后可恢复。
@DataClassName('EntryDraft')
class Drafts extends Table {
  TextColumn get draftKey => text()();
  IntColumn get thoughtId => integer().nullable()();
  TextColumn get content => text()();
  TextColumn get day => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {draftKey};
}

/// 附件类型
enum AttachmentKind {
  image(0),
  audio(1),
  file(2);

  final int value;
  const AttachmentKind(this.value);
}

/// 附件元数据。与大字段分表：列表查询只读这里，避免误载大 blob
@DataClassName('Attachment')
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get thoughtId =>
      integer().references(Thoughts, #id, onDelete: KeyAction.cascade)();
  IntColumn get kind => intEnum<AttachmentKind>()();
  TextColumn get mime => text()();
  // 文件名（任意文件附件用；图片/音频为 null）
  TextColumn get name => text().nullable()();
  // 音频时长（毫秒）；图片为 null
  IntColumn get durationMs => integer().nullable()();
  IntColumn get sizeBytes => integer()();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 附件二进制内容（与 Attachments 1:1，按需读取）
@DataClassName('AttachmentBlob')
class AttachmentBlobs extends Table {
  IntColumn get attachmentId =>
      integer().references(Attachments, #id, onDelete: KeyAction.cascade)();
  BlobColumn get data => blob()();

  @override
  Set<Column> get primaryKey => {attachmentId};
}

/// 评论：思绪下的自由文字（不做楼层/回复），按时间正序
@DataClassName('Comment')
class Comments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get thoughtId =>
      integer().references(Thoughts, #id, onDelete: KeyAction.cascade)();
  TextColumn get content => text()();
  // UTC 时间戳毫秒
  IntColumn get createdAt => integer()();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 反应种类：内置 6 个 emoji，每次反应选其一；
/// 可随时间追加多条（不同时候可以有不同反应），同种也可多次
enum ReactionKind {
  like(0, '👍'),
  love(1, '❤️'),
  laugh(2, '😂'),
  wow(3, '😮'),
  sad(4, '😢'),
  celebrate(5, '🎉');

  final int value;
  final String emoji;
  const ReactionKind(this.value, this.emoji);

  static ReactionKind? fromValue(int v) =>
      (v >= 0 && v < ReactionKind.values.length)
          ? ReactionKind.values[v]
          : null;
}

/// 反应：一条内置 emoji 记录（同种可多次）
@DataClassName('Reaction')
class Reactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get thoughtId =>
      integer().references(Thoughts, #id, onDelete: KeyAction.cascade)();
  IntColumn get kind => intEnum<ReactionKind>()();
  IntColumn get createdAt => integer()();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 独立待办：标题、备注、截止日、完成时间、优先级，可关联一条思绪。
/// 与日历事件完全独立：日历事件仍是日程，待办是任务清单。
@DataClassName('TodoTask')
class Todos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  // 截止日（yyyy-MM-dd）；null = 无截止日
  TextColumn get dueDate => text().nullable()();
  // 完成时间（UTC 毫秒）；null = 未完成
  IntColumn get doneAt => integer().nullable()();
  // 0 普通 / 1 重要 / 2 紧急
  IntColumn get priority => integer().withDefault(const Constant(0))();
  // 截止日当天 09:00 推送本地提醒（需要截止日）
  BoolColumn get remind => boolean().withDefault(const Constant(false))();
  // 关联思绪的跨设备 uid；思绪删除后保留原值（显示为已失效）
  TextColumn get thoughtUid => text().nullable()();
  IntColumn get createdAt =>
      integer().clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 事件重复规则
enum EventRecurrence {
  none(0),
  weekly(1),
  monthly(2),
  yearly(3);

  final int value;
  const EventRecurrence(this.value);
}

/// 类型种类：自定义 / 法定节假日 / 调休补班 / 生日。
/// 节假日与生日是"特殊类型"：创建走专属流程，
/// 节假日自带 放假/补班 两个内置状态，生日下的事件默认每年循环
enum EventTypeKind {
  custom(0),
  holiday(1),
  birthday(2);

  final int value;
  const EventTypeKind(this.value);

  static EventTypeKind fromValue(int v) =>
      (v >= 0 && v < EventTypeKind.values.length)
          ? EventTypeKind.values[v]
          : EventTypeKind.custom;
}

/// 日历事件类型：完全自定义（颜色/字符/状态）。
/// 国家节假日（放假/补班状态）、生日、月经周期、旅行计划等都是它的特例；
/// 年份归属写进名称（如"2026 法定节假日"）
@DataClassName('EventType')
class EventTypes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  // ARGB32
  IntColumn get color => integer()();
  // 字符角标（如 休/班/🩸），null = 无
  TextColumn get glyph => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  // 计数器类型：每天可 +1 计次（打卡、次数统计），不走日期区间
  BoolColumn get counter => boolean().withDefault(const Constant(false))();
  // 种类：决定创建流程与事件默认行为（状态仅节假日与自定义使用）
  IntColumn get kind =>
      intEnum<EventTypeKind>().withDefault(const Constant(0))();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 事件类型的状态（属于类型）：
/// 节假日内置 放假（休·红）/ 补班（班·蓝）；自定义类型可任意预设
/// （如任务：已完成/未完成/放弃）。事件实例选择其中一个（或无状态）。
/// isDone 标记"完成态"：该状态代表已完成，事件到达该状态即不再列入待办
@DataClassName('EventStatus')
class EventStatuses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get typeId =>
      integer().references(EventTypes, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  // ARGB32
  IntColumn get color => integer()();
  // 单字符角标（如 休/班/✓），空 = 无角标（不参与格子角标）
  TextColumn get glyph => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  // 完成态：待办聚合视图以"未完成（或无状态）"筛选该类型的事件
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 日历事件：单日或日期区间，可每年循环（生日）。
/// 与思绪完全解耦：事件不引用任何思绪，思绪也不引用事件
@DataClassName('CalendarEvent')
class CalendarEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get typeId =>
      integer().references(EventTypes, #id, onDelete: KeyAction.cascade)();
  // null = 直接显示类型名
  TextColumn get title => text().nullable()();
  TextColumn get startDate => text()();
  // null = 单日
  TextColumn get endDate => text().nullable()();
  // 重复规则；endDate 对重复事件表示重复截止日（null = 长期）
  IntColumn get recurrence =>
      intEnum<EventRecurrence>().withDefault(const Constant(0))();
  // 计数器当日次数（非计数器事件恒为 1）
  IntColumn get count => integer().withDefault(const Constant(1))();
  // 选中的状态（所属类型的状态之一）；null = 无状态
  IntColumn get statusId => integer()
      .nullable()
      .references(EventStatuses, #id, onDelete: KeyAction.setNull)();
  // 提醒：在开始日当天 09:00 之前多少分钟提醒；null = 不提醒
  IntColumn get remindMinutes => integer().nullable()();
  // 同步标识与更新时间
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get updatedAt => integer()
      .clientDefault(() => DateTime.now().millisecondsSinceEpoch)();
}

/// 日历自己的键值设置（周起始日、默认视图等）。
/// 日期相关设置随日历库一起独立存放，不混进思绪库
@DataClassName('CalendarSetting')
class CalendarSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// 同步删除墓碑：删除后保留 uid，防止其他设备把旧数据又同步回来
@DataClassName('SyncTombstone')
class SyncTombstones extends Table {
  TextColumn get uid => text()();
  TextColumn get entity => text()();
  IntColumn get deletedAt => integer()();

  @override
  Set<Column> get primaryKey => {uid};
}

/// 同步运行时状态（如 applying：正在应用远端快照，抑制触发器）
@DataClassName('SyncStateEntry')
class SyncStates extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// 每个子库自己的功能开关：纯 key-value，新增功能不需要改表。
/// 值统一按字符串保存（布尔用 1/0），updated_at 用于多设备 LWW 合并。
@DataClassName('FeatureFlagRecord')
class FeatureFlags extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {key};
}
