# 开发

[English](DEVELOPMENT.md) · **简体中文**

## 环境要求

- Flutter 3.50 或更高
- Dart 3.13 或更高（`pubspec.yaml` 使用 `sdk: ^3.13.3`）
- 对应平台的工具链
  （macOS/iOS 用 Xcode，Windows 用 Visual Studio，Android 用 Android SDK 等）

## 运行

```sh
flutter pub get

flutter run -d macos
# 或：-d windows、-d linux、-d ios、-d android、-d chrome
```

主要开发与验证平台是 macOS。

## 验证

```sh
flutter analyze
flutter test
```

构建并启动桌面版：

```sh
flutter build macos --debug
open build/macos/Build/Products/Debug/roost.app
```

## 代码生成

修改 drift 表结构后：

```sh
dart run build_runner build --delete-conflicting-outputs
```

修改本地化文件（`lib/l10n/app_en.arb`、`app_zh.arb`）后：

```sh
flutter gen-l10n
```

生成文件位于 `lib/l10n/`。

## 数据库策略

两个数据库当前都是 **schema v1**，项目刻意不维护迁移阶梯：

- `ThoughtsDb` 与 `MetaDb` 只实现 `onCreate`；
- 没有 `onUpgrade`、没有 wipe/rebuild 分支、不累加版本号；
- 结构变化时直接删除本地数据库文件，让应用从零重建；
- 备份与同步快照只支持当前格式。

macOS 数据目录：

```text
~/Library/Containers/com.roost.app.roost/Data/Documents/
├── roost-meta.sqlite
├── roost-space-<id>.sqlite
└── roost-backups/
```

本地重置：

```sh
pkill -f "MacOS/roost"
D=~/Library/Containers/com.roost.app.roost/Data/Documents
rm -f "$D"/roost-meta.sqlite* "$D"/roost-space-*.sqlite*
rm -rf "$D"/roost-backups
```

下次启动会重新创建默认空间、内置「全部」视图和内置心情组。

## 目录结构

```text
lib/
├── main.dart              应用入口
├── roost_app.dart         外壳、导航、启动引导
├── data/
│   ├── database_provider.dart    DataStore / N 库编排
│   ├── thoughts_db.dart          单库数据库与查询
│   ├── meta_db.dart              管理库
│   ├── features.dart             功能开关目录
│   ├── backup*.dart              本地备份
│   ├── sync/                     共享目录同步
│   └── ...
├── pages/                 首页、标签、日历、洞察、漫步、设置
├── ui/                    卡片、编辑器、附件、锁
├── markdown/              解析器、实体表、渲染器
├── settings/              应用设置、锁会话
└── l10n/                  ARB 与生成的本地化
```

## 测试

```sh
flutter test                      # 全量
flutter test test/database_test.dart
flutter test test/sync_test.dart
flutter test test/markdown_test.dart
flutter test test/feature_flags_test.dart
```

覆盖空间隔离、CRUD、标签、日历重复、视图、搜索过滤、备份导入、同步合并
与墓碑、Markdown 解析渲染、功能开关和锁哈希等。

## 应用图标

源图为 `tool/icon/app_icon.png`。重新生成全部平台资源：

```sh
tool/generate_icons.sh
```

需要 macOS（AppKit/CoreGraphics）。会生成：

- iOS/macOS `AppIcon.appiconset` 各尺寸 PNG
- Android 传统、圆形与自适应前景图标
- Web PWA、maskable 图标与 favicon
- Windows 多尺寸 `app_icon.ico`
- 供 Linux 打包使用的 `linux/roost.png`

README 顶部图标（`docs/assets/icon.png`）单独生成，是裁剪干净、四角透明的圆角方块：

```sh
swift tool/generate_readme_icon.swift
sips -Z 256 docs/assets/icon.png --out docs/assets/icon.png
```

## 新增功能开关

1. 在 `lib/data/features.dart` 增加一个 `FeatureDef`；
2. 在 `lib/pages/feature_flags_panel.dart` 补标题和说明；
3. 在功能入口判断 `DataStore.instance.feature('your.key')`；
4. 不需要改数据库。

用户也可以直接在「设置 → 功能」里添加任意自定义 key。

## 文档

- [总览](OVERVIEW.zh.md)
- [功能开关](FEATURES.zh.md)
- [Markdown](MARKDOWN.zh.md)
- [多设备同步](SYNC.zh.md)
