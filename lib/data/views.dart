import 'dart:async';

import 'spaces.dart';
import 'thoughts_db.dart';

/// 视图内条目的排序方式（置顶始终优先）
enum ViewSort {
  day(0),
  created(1),
  updated(2),
  length(3);

  final int value;
  const ViewSort(this.value);

  static ViewSort fromValue(int? value) {
    if (value == null || value < 0 || value >= ViewSort.values.length) {
      return ViewSort.day;
    }
    return ViewSort.values[value];
  }
}

/// 视图过滤条件：跨库聚合后在本机内存中筛选。
/// 空间选择之外的条件都放在这里（周末、星标、关键词、日期范围…）
class ViewFilter {
  /// 星期几（1 = 周一 … 7 = 周日）；空集 = 不限制
  final Set<int> weekdays;
  final bool starredOnly;
  final String keyword;
  final String? fromDay;
  final String? toDay;

  const ViewFilter({
    this.weekdays = const {},
    this.starredOnly = false,
    this.keyword = '',
    this.fromDay,
    this.toDay,
  });

  bool get isActive =>
      weekdays.isNotEmpty ||
      starredOnly ||
      keyword.trim().isNotEmpty ||
      fromDay != null ||
      toDay != null;

  ViewFilter copyWith({
    Set<int>? weekdays,
    bool? starredOnly,
    String? keyword,
    String? fromDay,
    String? toDay,
    bool clearFromDay = false,
    bool clearToDay = false,
  }) =>
      ViewFilter(
        weekdays: weekdays ?? this.weekdays,
        starredOnly: starredOnly ?? this.starredOnly,
        keyword: keyword ?? this.keyword,
        fromDay: clearFromDay ? null : (fromDay ?? this.fromDay),
        toDay: clearToDay ? null : (toDay ?? this.toDay),
      );

  bool matches(ThoughtEntry entry) {
    if (starredOnly && !entry.starred) return false;
    final kw = keyword.trim().toLowerCase();
    if (kw.isNotEmpty && !entry.content.toLowerCase().contains(kw)) {
      return false;
    }
    if (fromDay != null && entry.day.compareTo(fromDay!) < 0) return false;
    if (toDay != null && entry.day.compareTo(toDay!) > 0) return false;
    if (weekdays.isNotEmpty) {
      final weekday = DateTime.parse(entry.day).weekday;
      if (!weekdays.contains(weekday)) return false;
    }
    return true;
  }

  Map<String, dynamic> toJson() => {
        'weekdays': weekdays.toList()..sort(),
        'starredOnly': starredOnly,
        'keyword': keyword,
        'fromDay': fromDay,
        'toDay': toDay,
      };

  factory ViewFilter.fromJson(Map<String, dynamic> json) => ViewFilter(
        weekdays: {
          for (final v in (json['weekdays'] as List?) ?? const [])
            if (v is num) v.toInt(),
        },
        starredOnly: (json['starredOnly'] as bool?) ?? false,
        keyword: (json['keyword'] ?? '') as String,
        fromDay: json['fromDay'] as String?,
        toDay: json['toDay'] as String?,
      );
}

/// 跨库视图：选择若干空间（空 = 全部空间）+ 一组过滤条件。
/// 视图只是读取层的聚合，不复制、不移动底层数据库中的任何数据。
class RoostView {
  final String id;
  final String name;
  /// 参与聚合的空间 id；空列表 = 全部空间
  final List<String> spaceIds;
  final ViewFilter filter;
  final int sortOrder;
  // 内置视图（全部）不可删除
  final bool builtin;
  final int createdAt;
  final int updatedAt;
  final ViewSort sort;

  const RoostView({
    required this.id,
    required this.name,
    this.spaceIds = const [],
    this.filter = const ViewFilter(),
    this.sortOrder = 0,
    this.builtin = false,
    this.createdAt = 0,
    this.updatedAt = 0,
    this.sort = ViewSort.day,
  });

  bool get spansAllSpaces => spaceIds.isEmpty;

  RoostView copyWith({
    String? name,
    List<String>? spaceIds,
    ViewFilter? filter,
    int? sortOrder,
    ViewSort? sort,
  }) =>
      RoostView(
        id: id,
        name: name ?? this.name,
        spaceIds: spaceIds ?? this.spaceIds,
        filter: filter ?? this.filter,
        sortOrder: sortOrder ?? this.sortOrder,
        builtin: builtin,
        createdAt: createdAt,
        updatedAt: updatedAt,
        sort: sort ?? this.sort,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'spaceIds': spaceIds,
        'filter': filter.toJson(),
        'sortOrder': sortOrder,
        'builtin': builtin,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'sort': sort.value,
      };

  factory RoostView.fromJson(Map<String, dynamic> json) => RoostView(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        spaceIds: [
          for (final v in (json['spaceIds'] as List?) ?? const [])
            if (v is String) v,
        ],
        filter: ViewFilter.fromJson(
            (json['filter'] as Map?)?.cast<String, dynamic>() ?? const {}),
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        builtin: (json['builtin'] as bool?) ?? false,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
        sort: ViewSort.fromValue((json['sort'] as num?)?.toInt()),
      );
}

/// 跨库视图中的一条思绪：带来源空间、所属库与标签
class EntryRef {
  final SpaceHandle handle;
  final ThoughtEntry entry;
  final List<TagWithCategory> tags;

  const EntryRef({
    required this.handle,
    required this.entry,
    this.tags = const [],
  });

  SpaceMeta get space => handle.meta;
  ThoughtsDb get db => handle.db;
  String get spaceId => handle.id;
  int get id => entry.id;
}

/// 合并两个流的最新值（任一更新即重新发出）
Stream<R> combineLatest2<A, B, R>(
  Stream<A> a,
  Stream<B> b,
  R Function(A a, B b) combine,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  A? latestA;
  B? latestB;
  var hasA = false;
  var hasB = false;
  var closed = false;

  void emit() {
    if (hasA && hasB && !closed) {
      controller.add(combine(latestA as A, latestB as B));
    }
  }

  controller = StreamController<R>(
    onListen: () {
      subA = a.listen((value) {
        latestA = value;
        hasA = true;
        emit();
      }, onError: controller.addError);
      subB = b.listen((value) {
        latestB = value;
        hasB = true;
        emit();
      }, onError: controller.addError);
    },
    onCancel: () async {
      closed = true;
      await subA?.cancel();
      await subB?.cancel();
    },
  );
  return controller.stream;
}

/// 合并多个流：所有流都至少发过一次后开始合并输出
Stream<List<T>> combineLists<T>(List<Stream<List<T>>> streams) {
  if (streams.isEmpty) return Stream.value(const []);
  late StreamController<List<T>> controller;
  final latest = List<List<T>?>.filled(streams.length, null);
  final subs = <StreamSubscription<List<T>>>[];
  var closed = false;

  void emit() {
    if (closed || latest.any((e) => e == null)) return;
    controller.add([for (final l in latest) ...l!]);
  }

  controller = StreamController<List<T>>(
    onListen: () {
      for (var i = 0; i < streams.length; i++) {
        subs.add(streams[i].listen((value) {
          latest[i] = value;
          emit();
        }, onError: controller.addError));
      }
    },
    onCancel: () async {
      closed = true;
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}
