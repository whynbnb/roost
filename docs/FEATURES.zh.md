# 功能开关

[English](FEATURES.md) · **简体中文**

每个数据库（子库）都可以单独决定启用哪些功能。开关保存在该子库自己的
SQLite 文件里，不依赖全局配置，也不会因为新增/删除功能而改表。

## 存储模型

```sql
CREATE TABLE feature_flags (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);
```

- **key-value**：`key` 是任意字符串，布尔值用 `1` / `0`，也可以存其它字符串；
- **不写死**：新增功能只需要在代码里登记一个 key，不需要数据库迁移；
- **目录外 key**：设置页可以直接添加任意 key，未来插件/实验功能可以先落数据；
- **每库独立**：同一个 key 在 A 库关闭不影响 B 库；
- **同步**：随空间快照同步，按 `updated_at` 做 LWW；
- **备份**：随单库/全量备份导出导入，同样按 `updated_at` 合并。

## 代码位置

| 文件 | 作用 |
| --- | --- |
| `lib/data/features.dart` | 功能目录、分组、默认值、值解析 |
| `lib/data/thoughts_table.dart` | `FeatureFlags` 表 |
| `lib/data/thoughts_db.dart` | 读写、批量 LWW 合并、导出导入 |
| `lib/data/database_provider.dart` | 每库开关内存镜像与 `feature()` API |
| `lib/pages/feature_flags_panel.dart` | 「设置 → 功能」面板 |
| `lib/data/sync/space_sync.dart` | 快照同步合并 |

### 读取与写入

```dart
final store = DataStore.instance;

// 当前库；跨库视图里也可以指定空间
if (store.feature('thought.attachments')) { ... }
if (store.feature('module.calendar', spaceId: id)) { ... }

await store.setFeature('thought.attachments', false);
await store.setFeatureValue('experiment.newEditor', 'beta1');
await store.removeFeature('experiment.newEditor');
```

`feature()` 同步读内存镜像；修改后 `notifyListeners()` 会重建界面。
每个空间在启动/切换/同步/导入后会重新加载，内存里没有记录时回退到目录默认值。

## 粒度

当前目录 32 个键，分为七组：

- 导航模块：时间线、待办、标签、日历、洞察、漫步（思绪与设置始终保留）
- 思绪：搜索、星标收藏、置顶、多选批量、附件、评论、表情反应、模板、
  Markdown、草稿、私密、归档、回收站、跨库移动、加入时间线
- 组织：高级标签组、视图筛选、跨库视图
- 日历：提醒、农历节气、重复事件
- 洞察：年度回顾
- 数据：导入导出、自动备份、多设备同步
- 安全：应用锁

目录在 `lib/data/features.dart`，顺序和分组决定设置页展示。

## 新增一个功能开关

1. 在 `featureCatalog` 加一条：

   ```dart
   FeatureDef('experiment.newEditor', FeatureGroup.thoughts, defaultOn: false),
   ```

2. 在 `feature_flags_panel.dart` 的 `_featureText` 里补标题/说明（或先让
   fallback 显示 key）；
3. 在功能入口处用 `DataStore.instance.feature('experiment.newEditor')` 判断；
4. 不需要改数据库结构；旧库没有这个 key 时自动使用 `defaultOn`。

如果只是临时实验，不登记目录也可以：在「功能 → 自定义开关」里直接加
`experiment.xxx = 1`，代码里按 key 读取，值会随库保存和同步。

## 已接入的开关点

- 左侧导航与手机底栏按模块开关动态生成；快捷键、菜单、移动端入口同步隐藏；
- 首页搜索、批量选择、视图切换、收藏入口按开关显示；
- 思绪卡片：置顶、星标、Markdown、附件、评论/反应预览、高级标签；
- 编辑器：模板、Markdown 工具条/预览、草稿、私密、附件、高级标签、评论；
- 长按操作与标题栏：加入/移出时间线、归档、星标、上锁、删除、移动；
- 待办：独立清单，支持截止日、优先级、完成状态、备注、关联思绪与到期提醒；
- 时间线：按日期查看手动加入的思绪，并汇入待办与日历事件；
- 日历：农历、重复事件、提醒；提醒服务跳过未启用的库；
- 标签页：高级标签组区域；
- 洞察：年度回顾入口；
- 数据：同步、备份、导入导出、空间导入导出；
- 安全：应用锁设置入口。

关闭功能只隐藏入口与操作，不删除已有数据；重新开启即可继续使用。

## 边界

- 视图功能关闭时会自动回到内置「全部」视图；
- 应用锁目前是全局凭据，开关只控制设置入口，已有锁仍然生效；
- 关闭日历模块时提醒服务不再为该库排布通知；
- 未知 key 默认按关闭处理，字符串值原样保留并显示。
