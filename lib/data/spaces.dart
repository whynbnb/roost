import 'package:flutter/widgets.dart';

import 'thoughts_db.dart';

/// 一个空间 = 一个独立的思绪数据库文件（硬隔离）。
/// 工作、生活、笔记各自拥有自己的思绪、标签、模板、附件与评论。
class SpaceMeta {
  final String id;
  final String name;
  final String file;
  // ARGB32，null = 主题色
  final int? color;
  // Material Icons codepoint，null = 无图标
  final int? icon;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;

  const SpaceMeta({
    required this.id,
    required this.name,
    required this.file,
    this.color,
    this.icon,
    this.sortOrder = 0,
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  SpaceMeta copyWith({
    String? name,
    int? color,
    int? icon,
    int? sortOrder,
  }) =>
      SpaceMeta(
        id: id,
        name: name ?? this.name,
        file: file,
        color: color ?? this.color,
        icon: icon ?? this.icon,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'file': file,
        'color': color,
        'icon': icon,
        'sortOrder': sortOrder,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory SpaceMeta.fromJson(Map<String, dynamic> json) => SpaceMeta(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        file: (json['file'] ?? '') as String,
        color: (json['color'] as num?)?.toInt(),
        icon: (json['icon'] as num?)?.toInt(),
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      );
}

/// 空间 + 已打开的数据库实例
class SpaceHandle {
  final SpaceMeta meta;
  final ThoughtsDb db;

  const SpaceHandle({required this.meta, required this.db});

  String get id => meta.id;
  String get name => meta.name;
}

/// 把当前空间注入子树：卡片、附件、评论等无需层层传参
class SpaceScope extends InheritedWidget {
  const SpaceScope({
    super.key,
    required this.handle,
    required super.child,
  });

  final SpaceHandle handle;

  static SpaceHandle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpaceScope>()?.handle;

  static SpaceHandle of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'SpaceScope 未包裹当前子树');
    return scope!;
  }

  @override
  bool updateShouldNotify(SpaceScope oldWidget) =>
      oldWidget.handle.id != handle.id;
}
