<p align="center">
  <img src="docs/assets/icon.png" width="128" height="128" alt="Roost icon">
</p>

<h1 align="center">Roost 思栖</h1>

<p align="center">
  <a href="README.md">English</a> · <b>简体中文</b>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-3DA639"></a>
  <img alt="Dart 3" src="https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white">
  <img alt="Flutter 3" src="https://img.shields.io/badge/Flutter-3-02569B?logo=flutter&logoColor=white">
</p>

> Vibe Coding而成（DeepSeek V4.1 Flash 1214 / OpenCode / HITL）

Roost 是一个用 Flutter 构建的本地优先思绪与笔记应用。每个空间都是一个
独立完整的 SQLite 数据库，思绪、标签、日历、附件和设置都保存在本机，
不需要账号，也不依赖云服务。

## 它能做什么

- **空间** — 多个互相独立的数据库，可用跨库视图聚合
- **思绪** — Markdown、标签、附件、评论、表情反应、置顶、收藏、归档与回收站
- **待办与时间线** — 独立待办支持截止日与优先级；时间线按日期汇入思绪、
  待办和日历事件
- **日历** — 农历节气、重复事件与本地提醒
- **回顾** — 搜索、洞察、漫步与年度回顾
- **数据** — 本地备份、JSON / Markdown / CSV 导入导出、可选的共享目录同步
- **功能开关** — 每个数据库自行决定启用哪些模块

## 运行

需要 Flutter 3.50+ / Dart 3.13+。

```sh
flutter pub get
flutter run -d macos      # 或 windows、linux、ios、android、web
flutter test
```

## 文档

- [总览](docs/OVERVIEW.zh.md) — 产品、数据模型与架构
- [开发](docs/DEVELOPMENT.zh.md) — 构建、测试、代码生成、重置数据
- [功能开关](docs/FEATURES.zh.md)
- [Markdown](docs/MARKDOWN.zh.md)
- [多设备同步](docs/SYNC.zh.md)

## 开源协议

Roost 使用 [MIT License](LICENSE) 开源，版权归 © 2026 0x574859 所有。

你可以自由使用、复制、修改、合并、发布、分发、再许可和销售本软件，但需在
所有副本或主要部分中保留版权声明与许可声明。软件按“现状”提供，不附带任何
明示或默示担保。
