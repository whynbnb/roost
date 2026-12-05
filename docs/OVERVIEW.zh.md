# 总览

[English](OVERVIEW.md) · **简体中文**

Roost 是一个本地优先的思绪与笔记应用。本文说明产品能力、数据组织和边界。
构建与测试请见 [DEVELOPMENT.zh.md](DEVELOPMENT.zh.md)。

## 设计原则

- **本地优先**：不需要账号、服务器或云服务。
- **空间对等**：每个空间都是一份完整、独立的 SQLite 文件，没有主库概念；
  视图只是读取层聚合，不复制数据。
- **一个文件一个主人**：单个空间可以单独复制、备份或同步。
- **Schema 从 v1 开始**：数据库格式按全新项目处理，不维护迁移阶梯；
  结构变化时直接从零重建，而不是累积升级代码。
- **功能按库可选**：每个空间用 key-value 开关决定启用哪些模块。

## 功能地图

| 区域 | 能力 |
| --- | --- |
| 空间 | 新建、重命名、配色、删除；跨库视图 |
| 思绪 | Markdown、标签与高级标签组、附件、评论、反应、置顶、收藏、归档、回收站 |
| 搜索 | 当前库与全局搜索、关键词高亮 |
| 日历 | 月视图、农历节气、重复事件、本地提醒 |
| 待办 | 独立任务：截止日、优先级、完成状态、提醒，可关联思绪 |
| 时间线 | 按日期查看加入时间线的思绪，并汇入待办与日历事件 |
| 回顾 | 洞察、热力图、漫步、年度回顾 |
| 写作 | 模板、草稿、粘贴/拖拽附件、录音 |
| 数据 | 本地备份、JSON/Markdown/CSV 导出、导入、孤立附件清理 |
| 同步 | 共享目录完整快照同步、LWW 合并 |
| 安全 | 可选应用锁、单条思绪私密锁 |
| 功能开关 | 32 个按库开关，另支持任意 key-value |

## 数据架构

```text
DataStore
├── MetaDb（roost-meta.sqlite）
│   ├── space_records        空间注册表
│   ├── view_records         视图与筛选
│   ├── view_space_links     视图 ↔ 空间关系
│   ├── meta_settings        当前空间/视图、同步状态
│   └── meta_tombstones      删除传播
│
└── ThoughtsDb × N（roost-space-<id>.sqlite）
    ├── thoughts、tags、tag_categories、thought_tags
    ├── entry_templates、attachments、attachment_blobs
    ├── comments、reactions、drafts
    ├── todos
    ├── event_types、event_statuses、calendar_events、calendar_settings
    ├── feature_flags
    └── sync_tombstones、sync_states
```

### 管理库

只存「有哪些空间、有哪些视图、视图覆盖哪些空间、当前选中谁」。不存任何
思绪或日历内容。

### 空间库

每个空间独享自己的：

- 思绪及记录日、时间戳、状态、Markdown 正文与可选的时间线日期；
- 普通标签与高级标签组；
- 模板、附件与附件二进制；
- 评论与表情反应；
- 待办：截止日、优先级与可选的关联思绪；
- 日历事件类型、状态与事件；
- 草稿；
- 功能开关；
- 同步记账。

参与同步的记录都有稳定的 `uid` 与 `updated_at`；SQLite trigger 自动推进
更新时间，删除写墓碑。

## Schema 策略

当前两个库的 schema 均为 **v1**。

- 只保留 `onCreate`，没有升级分支、逐列迁移，也不再增长版本号。
- 格式变化时直接删除本地库重建；这是当前阶段预期的开发方式。
- 备份与同步快照只支持当前格式，不导入旧格式。

macOS 数据位置：

```text
~/Library/Containers/com.roost.app.roost/Data/Documents/
├── roost-meta.sqlite
├── roost-space-<id>.sqlite
└── roost-backups/
```

## 功能开关

每个空间都有 `feature_flags(key, value, updated_at)` 表。key 是普通字符串，
布尔值用 `1`/`0`。`lib/data/features.dart` 的目录只负责默认值、分组和界面
文案；新增开关不需要改表。目录之外的 key 可以在「设置 → 功能」直接添加，
并原样保存。

完整目录与接入点见 [FEATURES.zh.md](FEATURES.zh.md)。

## 多设备同步

同步是可选的共享目录传输，不是服务器：

```text
<sync-root>/
├── meta/<deviceId>/<timestamp>.json
├── spaces/<spaceId>/<deviceId>/<timestamp>.json
├── blobs/<sha256>
└── .sync/<deviceId>-applied.json
```

- 每台设备只写自己的子目录；
- 每次先吸收其他设备未应用的快照，再把合并结果写回，因此中转设备也能
  传播修改；
- 冲突按 `updated_at` 最后写入胜出，时间相同用规范化 JSON 决胜；
- 删除通过墓碑传播；
- 附件按 SHA-256 内容寻址，缺失的 blob 会在下次同步重试。

它不是实时通道，两台设备都需要各自同步；入口只在桌面端提供。

详见 [SYNC.zh.md](SYNC.zh.md)。

## Markdown

思绪按 CommonMark/GFM 的常用子集渲染：标题、强调、代码、链接、表格、
任务列表、引用、实体、引用式链接与 GFM 自动链接。原始 HTML 不执行，
远程图片不加载，这是有意的安全取舍。编辑器提供格式工具条与实时预览。

支持语法、一致性数据与偏离说明见 [MARKDOWN.zh.md](MARKDOWN.zh.md)。

## 备份与导出

- 自动本地备份与手动备份/恢复；
- 全量 JSON 导出/导入；
- Markdown、CSV 人类可读导出；
- 单库导入/导出；
- 数据库健康检查与孤立附件清理。

## 安全与隐私

- 没有网络服务、遥测或账号系统；
- 原始 HTML 按文本显示，绝不执行；
- 链接只允许 `http`、`https`、`mailto`，其他协议按普通文本处理；
- 可选应用锁（PIN/图案）与单条思绪私密锁；
- 同步基于文件，共享目录本身就是信任边界。

## 已知边界

- 同步依赖共享目录，需要手动或启动时同步，没有实时/点对点通道；
- 移动端没有文件式同步入口；
- 不渲染原始 HTML；
- 不加载远程图片；
- 极深的列表嵌套边界按应用解析器处理，不追求 CommonMark 每个角落；
- 功能开关隐藏 UI，不删除已有数据；重新开启即可恢复；
- 删除自定义功能 key 不会传播到其他设备。
