// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'meta_db.dart';

// ignore_for_file: type=lint
class $SpaceRecordsTable extends SpaceRecords
    with TableInfo<$SpaceRecordsTable, SpaceRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpaceRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileMeta = const VerificationMeta('file');
  @override
  late final GeneratedColumn<String> file = GeneratedColumn<String>(
    'file',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<int> icon = GeneratedColumn<int>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now().millisecondsSinceEpoch,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    file,
    color,
    icon,
    sortOrder,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'space_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpaceRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('file')) {
      context.handle(
        _fileMeta,
        file.isAcceptableOrUnknown(data['file']!, _fileMeta),
      );
    } else if (isInserting) {
      context.missing(_fileMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpaceRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpaceRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      file: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}icon'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SpaceRecordsTable createAlias(String alias) {
    return $SpaceRecordsTable(attachedDatabase, alias);
  }
}

class SpaceRecord extends DataClass implements Insertable<SpaceRecord> {
  final String id;
  final String name;
  final String file;
  final int? color;
  final int? icon;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;
  const SpaceRecord({
    required this.id,
    required this.name,
    required this.file,
    this.color,
    this.icon,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['file'] = Variable<String>(file);
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<int>(color);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<int>(icon);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  SpaceRecordsCompanion toCompanion(bool nullToAbsent) {
    return SpaceRecordsCompanion(
      id: Value(id),
      name: Value(name),
      file: Value(file),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SpaceRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpaceRecord(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      file: serializer.fromJson<String>(json['file']),
      color: serializer.fromJson<int?>(json['color']),
      icon: serializer.fromJson<int?>(json['icon']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'file': serializer.toJson<String>(file),
      'color': serializer.toJson<int?>(color),
      'icon': serializer.toJson<int?>(icon),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SpaceRecord copyWith({
    String? id,
    String? name,
    String? file,
    Value<int?> color = const Value.absent(),
    Value<int?> icon = const Value.absent(),
    int? sortOrder,
    int? createdAt,
    int? updatedAt,
  }) => SpaceRecord(
    id: id ?? this.id,
    name: name ?? this.name,
    file: file ?? this.file,
    color: color.present ? color.value : this.color,
    icon: icon.present ? icon.value : this.icon,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SpaceRecord copyWithCompanion(SpaceRecordsCompanion data) {
    return SpaceRecord(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      file: data.file.present ? data.file.value : this.file,
      color: data.color.present ? data.color.value : this.color,
      icon: data.icon.present ? data.icon.value : this.icon,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpaceRecord(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('file: $file, ')
          ..write('color: $color, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, file, color, icon, sortOrder, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpaceRecord &&
          other.id == this.id &&
          other.name == this.name &&
          other.file == this.file &&
          other.color == this.color &&
          other.icon == this.icon &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SpaceRecordsCompanion extends UpdateCompanion<SpaceRecord> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> file;
  final Value<int?> color;
  final Value<int?> icon;
  final Value<int> sortOrder;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const SpaceRecordsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.file = const Value.absent(),
    this.color = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpaceRecordsCompanion.insert({
    required String id,
    required String name,
    required String file,
    this.color = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       file = Value(file);
  static Insertable<SpaceRecord> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? file,
    Expression<int>? color,
    Expression<int>? icon,
    Expression<int>? sortOrder,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (file != null) 'file': file,
      if (color != null) 'color': color,
      if (icon != null) 'icon': icon,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpaceRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? file,
    Value<int?>? color,
    Value<int?>? icon,
    Value<int>? sortOrder,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return SpaceRecordsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      file: file ?? this.file,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (file.present) {
      map['file'] = Variable<String>(file.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (icon.present) {
      map['icon'] = Variable<int>(icon.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpaceRecordsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('file: $file, ')
          ..write('color: $color, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ViewRecordsTable extends ViewRecords
    with TableInfo<$ViewRecordsTable, ViewRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ViewRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _builtinMeta = const VerificationMeta(
    'builtin',
  );
  @override
  late final GeneratedColumn<bool> builtin = GeneratedColumn<bool>(
    'builtin',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("builtin" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _starredOnlyMeta = const VerificationMeta(
    'starredOnly',
  );
  @override
  late final GeneratedColumn<bool> starredOnly = GeneratedColumn<bool>(
    'starred_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("starred_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _keywordMeta = const VerificationMeta(
    'keyword',
  );
  @override
  late final GeneratedColumn<String> keyword = GeneratedColumn<String>(
    'keyword',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _fromDayMeta = const VerificationMeta(
    'fromDay',
  );
  @override
  late final GeneratedColumn<String> fromDay = GeneratedColumn<String>(
    'from_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toDayMeta = const VerificationMeta('toDay');
  @override
  late final GeneratedColumn<String> toDay = GeneratedColumn<String>(
    'to_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weekdaysMeta = const VerificationMeta(
    'weekdays',
  );
  @override
  late final GeneratedColumn<String> weekdays = GeneratedColumn<String>(
    'weekdays',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sortModeMeta = const VerificationMeta(
    'sortMode',
  );
  @override
  late final GeneratedColumn<int> sortMode = GeneratedColumn<int>(
    'sort_mode',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now().millisecondsSinceEpoch,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    builtin,
    starredOnly,
    keyword,
    fromDay,
    toDay,
    weekdays,
    sortOrder,
    sortMode,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'view_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ViewRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('builtin')) {
      context.handle(
        _builtinMeta,
        builtin.isAcceptableOrUnknown(data['builtin']!, _builtinMeta),
      );
    }
    if (data.containsKey('starred_only')) {
      context.handle(
        _starredOnlyMeta,
        starredOnly.isAcceptableOrUnknown(
          data['starred_only']!,
          _starredOnlyMeta,
        ),
      );
    }
    if (data.containsKey('keyword')) {
      context.handle(
        _keywordMeta,
        keyword.isAcceptableOrUnknown(data['keyword']!, _keywordMeta),
      );
    }
    if (data.containsKey('from_day')) {
      context.handle(
        _fromDayMeta,
        fromDay.isAcceptableOrUnknown(data['from_day']!, _fromDayMeta),
      );
    }
    if (data.containsKey('to_day')) {
      context.handle(
        _toDayMeta,
        toDay.isAcceptableOrUnknown(data['to_day']!, _toDayMeta),
      );
    }
    if (data.containsKey('weekdays')) {
      context.handle(
        _weekdaysMeta,
        weekdays.isAcceptableOrUnknown(data['weekdays']!, _weekdaysMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('sort_mode')) {
      context.handle(
        _sortModeMeta,
        sortMode.isAcceptableOrUnknown(data['sort_mode']!, _sortModeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ViewRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ViewRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      builtin: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}builtin'],
      )!,
      starredOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}starred_only'],
      )!,
      keyword: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}keyword'],
      )!,
      fromDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_day'],
      ),
      toDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_day'],
      ),
      weekdays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weekdays'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      sortMode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_mode'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ViewRecordsTable createAlias(String alias) {
    return $ViewRecordsTable(attachedDatabase, alias);
  }
}

class ViewRecord extends DataClass implements Insertable<ViewRecord> {
  final String id;
  final String name;
  final bool builtin;
  final bool starredOnly;
  final String keyword;
  final String? fromDay;
  final String? toDay;
  final String weekdays;
  final int sortOrder;
  final int sortMode;
  final int createdAt;
  final int updatedAt;
  const ViewRecord({
    required this.id,
    required this.name,
    required this.builtin,
    required this.starredOnly,
    required this.keyword,
    this.fromDay,
    this.toDay,
    required this.weekdays,
    required this.sortOrder,
    required this.sortMode,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['builtin'] = Variable<bool>(builtin);
    map['starred_only'] = Variable<bool>(starredOnly);
    map['keyword'] = Variable<String>(keyword);
    if (!nullToAbsent || fromDay != null) {
      map['from_day'] = Variable<String>(fromDay);
    }
    if (!nullToAbsent || toDay != null) {
      map['to_day'] = Variable<String>(toDay);
    }
    map['weekdays'] = Variable<String>(weekdays);
    map['sort_order'] = Variable<int>(sortOrder);
    map['sort_mode'] = Variable<int>(sortMode);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ViewRecordsCompanion toCompanion(bool nullToAbsent) {
    return ViewRecordsCompanion(
      id: Value(id),
      name: Value(name),
      builtin: Value(builtin),
      starredOnly: Value(starredOnly),
      keyword: Value(keyword),
      fromDay: fromDay == null && nullToAbsent
          ? const Value.absent()
          : Value(fromDay),
      toDay: toDay == null && nullToAbsent
          ? const Value.absent()
          : Value(toDay),
      weekdays: Value(weekdays),
      sortOrder: Value(sortOrder),
      sortMode: Value(sortMode),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ViewRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ViewRecord(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      builtin: serializer.fromJson<bool>(json['builtin']),
      starredOnly: serializer.fromJson<bool>(json['starredOnly']),
      keyword: serializer.fromJson<String>(json['keyword']),
      fromDay: serializer.fromJson<String?>(json['fromDay']),
      toDay: serializer.fromJson<String?>(json['toDay']),
      weekdays: serializer.fromJson<String>(json['weekdays']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      sortMode: serializer.fromJson<int>(json['sortMode']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'builtin': serializer.toJson<bool>(builtin),
      'starredOnly': serializer.toJson<bool>(starredOnly),
      'keyword': serializer.toJson<String>(keyword),
      'fromDay': serializer.toJson<String?>(fromDay),
      'toDay': serializer.toJson<String?>(toDay),
      'weekdays': serializer.toJson<String>(weekdays),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'sortMode': serializer.toJson<int>(sortMode),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ViewRecord copyWith({
    String? id,
    String? name,
    bool? builtin,
    bool? starredOnly,
    String? keyword,
    Value<String?> fromDay = const Value.absent(),
    Value<String?> toDay = const Value.absent(),
    String? weekdays,
    int? sortOrder,
    int? sortMode,
    int? createdAt,
    int? updatedAt,
  }) => ViewRecord(
    id: id ?? this.id,
    name: name ?? this.name,
    builtin: builtin ?? this.builtin,
    starredOnly: starredOnly ?? this.starredOnly,
    keyword: keyword ?? this.keyword,
    fromDay: fromDay.present ? fromDay.value : this.fromDay,
    toDay: toDay.present ? toDay.value : this.toDay,
    weekdays: weekdays ?? this.weekdays,
    sortOrder: sortOrder ?? this.sortOrder,
    sortMode: sortMode ?? this.sortMode,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ViewRecord copyWithCompanion(ViewRecordsCompanion data) {
    return ViewRecord(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      builtin: data.builtin.present ? data.builtin.value : this.builtin,
      starredOnly: data.starredOnly.present
          ? data.starredOnly.value
          : this.starredOnly,
      keyword: data.keyword.present ? data.keyword.value : this.keyword,
      fromDay: data.fromDay.present ? data.fromDay.value : this.fromDay,
      toDay: data.toDay.present ? data.toDay.value : this.toDay,
      weekdays: data.weekdays.present ? data.weekdays.value : this.weekdays,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      sortMode: data.sortMode.present ? data.sortMode.value : this.sortMode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ViewRecord(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('builtin: $builtin, ')
          ..write('starredOnly: $starredOnly, ')
          ..write('keyword: $keyword, ')
          ..write('fromDay: $fromDay, ')
          ..write('toDay: $toDay, ')
          ..write('weekdays: $weekdays, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('sortMode: $sortMode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    builtin,
    starredOnly,
    keyword,
    fromDay,
    toDay,
    weekdays,
    sortOrder,
    sortMode,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ViewRecord &&
          other.id == this.id &&
          other.name == this.name &&
          other.builtin == this.builtin &&
          other.starredOnly == this.starredOnly &&
          other.keyword == this.keyword &&
          other.fromDay == this.fromDay &&
          other.toDay == this.toDay &&
          other.weekdays == this.weekdays &&
          other.sortOrder == this.sortOrder &&
          other.sortMode == this.sortMode &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ViewRecordsCompanion extends UpdateCompanion<ViewRecord> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> builtin;
  final Value<bool> starredOnly;
  final Value<String> keyword;
  final Value<String?> fromDay;
  final Value<String?> toDay;
  final Value<String> weekdays;
  final Value<int> sortOrder;
  final Value<int> sortMode;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ViewRecordsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.builtin = const Value.absent(),
    this.starredOnly = const Value.absent(),
    this.keyword = const Value.absent(),
    this.fromDay = const Value.absent(),
    this.toDay = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.sortMode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ViewRecordsCompanion.insert({
    required String id,
    required String name,
    this.builtin = const Value.absent(),
    this.starredOnly = const Value.absent(),
    this.keyword = const Value.absent(),
    this.fromDay = const Value.absent(),
    this.toDay = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.sortMode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<ViewRecord> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? builtin,
    Expression<bool>? starredOnly,
    Expression<String>? keyword,
    Expression<String>? fromDay,
    Expression<String>? toDay,
    Expression<String>? weekdays,
    Expression<int>? sortOrder,
    Expression<int>? sortMode,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (builtin != null) 'builtin': builtin,
      if (starredOnly != null) 'starred_only': starredOnly,
      if (keyword != null) 'keyword': keyword,
      if (fromDay != null) 'from_day': fromDay,
      if (toDay != null) 'to_day': toDay,
      if (weekdays != null) 'weekdays': weekdays,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (sortMode != null) 'sort_mode': sortMode,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ViewRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? builtin,
    Value<bool>? starredOnly,
    Value<String>? keyword,
    Value<String?>? fromDay,
    Value<String?>? toDay,
    Value<String>? weekdays,
    Value<int>? sortOrder,
    Value<int>? sortMode,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ViewRecordsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      builtin: builtin ?? this.builtin,
      starredOnly: starredOnly ?? this.starredOnly,
      keyword: keyword ?? this.keyword,
      fromDay: fromDay ?? this.fromDay,
      toDay: toDay ?? this.toDay,
      weekdays: weekdays ?? this.weekdays,
      sortOrder: sortOrder ?? this.sortOrder,
      sortMode: sortMode ?? this.sortMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (builtin.present) {
      map['builtin'] = Variable<bool>(builtin.value);
    }
    if (starredOnly.present) {
      map['starred_only'] = Variable<bool>(starredOnly.value);
    }
    if (keyword.present) {
      map['keyword'] = Variable<String>(keyword.value);
    }
    if (fromDay.present) {
      map['from_day'] = Variable<String>(fromDay.value);
    }
    if (toDay.present) {
      map['to_day'] = Variable<String>(toDay.value);
    }
    if (weekdays.present) {
      map['weekdays'] = Variable<String>(weekdays.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (sortMode.present) {
      map['sort_mode'] = Variable<int>(sortMode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ViewRecordsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('builtin: $builtin, ')
          ..write('starredOnly: $starredOnly, ')
          ..write('keyword: $keyword, ')
          ..write('fromDay: $fromDay, ')
          ..write('toDay: $toDay, ')
          ..write('weekdays: $weekdays, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('sortMode: $sortMode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ViewSpaceLinksTable extends ViewSpaceLinks
    with TableInfo<$ViewSpaceLinksTable, ViewSpaceLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ViewSpaceLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _viewIdMeta = const VerificationMeta('viewId');
  @override
  late final GeneratedColumn<String> viewId = GeneratedColumn<String>(
    'view_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES view_records (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _spaceIdMeta = const VerificationMeta(
    'spaceId',
  );
  @override
  late final GeneratedColumn<String> spaceId = GeneratedColumn<String>(
    'space_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES space_records (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [viewId, spaceId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'view_space_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<ViewSpaceLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('view_id')) {
      context.handle(
        _viewIdMeta,
        viewId.isAcceptableOrUnknown(data['view_id']!, _viewIdMeta),
      );
    } else if (isInserting) {
      context.missing(_viewIdMeta);
    }
    if (data.containsKey('space_id')) {
      context.handle(
        _spaceIdMeta,
        spaceId.isAcceptableOrUnknown(data['space_id']!, _spaceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_spaceIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {viewId, spaceId};
  @override
  ViewSpaceLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ViewSpaceLink(
      viewId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}view_id'],
      )!,
      spaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}space_id'],
      )!,
    );
  }

  @override
  $ViewSpaceLinksTable createAlias(String alias) {
    return $ViewSpaceLinksTable(attachedDatabase, alias);
  }
}

class ViewSpaceLink extends DataClass implements Insertable<ViewSpaceLink> {
  final String viewId;
  final String spaceId;
  const ViewSpaceLink({required this.viewId, required this.spaceId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['view_id'] = Variable<String>(viewId);
    map['space_id'] = Variable<String>(spaceId);
    return map;
  }

  ViewSpaceLinksCompanion toCompanion(bool nullToAbsent) {
    return ViewSpaceLinksCompanion(
      viewId: Value(viewId),
      spaceId: Value(spaceId),
    );
  }

  factory ViewSpaceLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ViewSpaceLink(
      viewId: serializer.fromJson<String>(json['viewId']),
      spaceId: serializer.fromJson<String>(json['spaceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'viewId': serializer.toJson<String>(viewId),
      'spaceId': serializer.toJson<String>(spaceId),
    };
  }

  ViewSpaceLink copyWith({String? viewId, String? spaceId}) => ViewSpaceLink(
    viewId: viewId ?? this.viewId,
    spaceId: spaceId ?? this.spaceId,
  );
  ViewSpaceLink copyWithCompanion(ViewSpaceLinksCompanion data) {
    return ViewSpaceLink(
      viewId: data.viewId.present ? data.viewId.value : this.viewId,
      spaceId: data.spaceId.present ? data.spaceId.value : this.spaceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ViewSpaceLink(')
          ..write('viewId: $viewId, ')
          ..write('spaceId: $spaceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(viewId, spaceId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ViewSpaceLink &&
          other.viewId == this.viewId &&
          other.spaceId == this.spaceId);
}

class ViewSpaceLinksCompanion extends UpdateCompanion<ViewSpaceLink> {
  final Value<String> viewId;
  final Value<String> spaceId;
  final Value<int> rowid;
  const ViewSpaceLinksCompanion({
    this.viewId = const Value.absent(),
    this.spaceId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ViewSpaceLinksCompanion.insert({
    required String viewId,
    required String spaceId,
    this.rowid = const Value.absent(),
  }) : viewId = Value(viewId),
       spaceId = Value(spaceId);
  static Insertable<ViewSpaceLink> custom({
    Expression<String>? viewId,
    Expression<String>? spaceId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (viewId != null) 'view_id': viewId,
      if (spaceId != null) 'space_id': spaceId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ViewSpaceLinksCompanion copyWith({
    Value<String>? viewId,
    Value<String>? spaceId,
    Value<int>? rowid,
  }) {
    return ViewSpaceLinksCompanion(
      viewId: viewId ?? this.viewId,
      spaceId: spaceId ?? this.spaceId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (viewId.present) {
      map['view_id'] = Variable<String>(viewId.value);
    }
    if (spaceId.present) {
      map['space_id'] = Variable<String>(spaceId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ViewSpaceLinksCompanion(')
          ..write('viewId: $viewId, ')
          ..write('spaceId: $spaceId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetaSettingsTable extends MetaSettings
    with TableInfo<$MetaSettingsTable, MetaSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meta_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetaSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  MetaSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $MetaSettingsTable createAlias(String alias) {
    return $MetaSettingsTable(attachedDatabase, alias);
  }
}

class MetaSetting extends DataClass implements Insertable<MetaSetting> {
  final String key;
  final String value;
  const MetaSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  MetaSettingsCompanion toCompanion(bool nullToAbsent) {
    return MetaSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory MetaSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  MetaSetting copyWith({String? key, String? value}) =>
      MetaSetting(key: key ?? this.key, value: value ?? this.value);
  MetaSetting copyWithCompanion(MetaSettingsCompanion data) {
    return MetaSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetaSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class MetaSettingsCompanion extends UpdateCompanion<MetaSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const MetaSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetaSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<MetaSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetaSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return MetaSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetaSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetaTombstonesTable extends MetaTombstones
    with TableInfo<$MetaTombstonesTable, MetaTombstone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaTombstonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kind, id, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meta_tombstones';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetaTombstone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kind, id};
  @override
  MetaTombstone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaTombstone(
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      )!,
    );
  }

  @override
  $MetaTombstonesTable createAlias(String alias) {
    return $MetaTombstonesTable(attachedDatabase, alias);
  }
}

class MetaTombstone extends DataClass implements Insertable<MetaTombstone> {
  final String kind;
  final String id;
  final int deletedAt;
  const MetaTombstone({
    required this.kind,
    required this.id,
    required this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind'] = Variable<String>(kind);
    map['id'] = Variable<String>(id);
    map['deleted_at'] = Variable<int>(deletedAt);
    return map;
  }

  MetaTombstonesCompanion toCompanion(bool nullToAbsent) {
    return MetaTombstonesCompanion(
      kind: Value(kind),
      id: Value(id),
      deletedAt: Value(deletedAt),
    );
  }

  factory MetaTombstone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaTombstone(
      kind: serializer.fromJson<String>(json['kind']),
      id: serializer.fromJson<String>(json['id']),
      deletedAt: serializer.fromJson<int>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kind': serializer.toJson<String>(kind),
      'id': serializer.toJson<String>(id),
      'deletedAt': serializer.toJson<int>(deletedAt),
    };
  }

  MetaTombstone copyWith({String? kind, String? id, int? deletedAt}) =>
      MetaTombstone(
        kind: kind ?? this.kind,
        id: id ?? this.id,
        deletedAt: deletedAt ?? this.deletedAt,
      );
  MetaTombstone copyWithCompanion(MetaTombstonesCompanion data) {
    return MetaTombstone(
      kind: data.kind.present ? data.kind.value : this.kind,
      id: data.id.present ? data.id.value : this.id,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaTombstone(')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kind, id, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetaTombstone &&
          other.kind == this.kind &&
          other.id == this.id &&
          other.deletedAt == this.deletedAt);
}

class MetaTombstonesCompanion extends UpdateCompanion<MetaTombstone> {
  final Value<String> kind;
  final Value<String> id;
  final Value<int> deletedAt;
  final Value<int> rowid;
  const MetaTombstonesCompanion({
    this.kind = const Value.absent(),
    this.id = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetaTombstonesCompanion.insert({
    required String kind,
    required String id,
    required int deletedAt,
    this.rowid = const Value.absent(),
  }) : kind = Value(kind),
       id = Value(id),
       deletedAt = Value(deletedAt);
  static Insertable<MetaTombstone> custom({
    Expression<String>? kind,
    Expression<String>? id,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kind != null) 'kind': kind,
      if (id != null) 'id': id,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetaTombstonesCompanion copyWith({
    Value<String>? kind,
    Value<String>? id,
    Value<int>? deletedAt,
    Value<int>? rowid,
  }) {
    return MetaTombstonesCompanion(
      kind: kind ?? this.kind,
      id: id ?? this.id,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetaTombstonesCompanion(')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$MetaDb extends GeneratedDatabase {
  _$MetaDb(QueryExecutor e) : super(e);
  $MetaDbManager get managers => $MetaDbManager(this);
  late final $SpaceRecordsTable spaceRecords = $SpaceRecordsTable(this);
  late final $ViewRecordsTable viewRecords = $ViewRecordsTable(this);
  late final $ViewSpaceLinksTable viewSpaceLinks = $ViewSpaceLinksTable(this);
  late final $MetaSettingsTable metaSettings = $MetaSettingsTable(this);
  late final $MetaTombstonesTable metaTombstones = $MetaTombstonesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    spaceRecords,
    viewRecords,
    viewSpaceLinks,
    metaSettings,
    metaTombstones,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'view_records',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('view_space_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'space_records',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('view_space_links', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SpaceRecordsTableCreateCompanionBuilder =
    SpaceRecordsCompanion Function({
      required String id,
      required String name,
      required String file,
      Value<int?> color,
      Value<int?> icon,
      Value<int> sortOrder,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });
typedef $$SpaceRecordsTableUpdateCompanionBuilder =
    SpaceRecordsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> file,
      Value<int?> color,
      Value<int?> icon,
      Value<int> sortOrder,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$SpaceRecordsTableReferences
    extends BaseReferences<_$MetaDb, $SpaceRecordsTable, SpaceRecord> {
  $$SpaceRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ViewSpaceLinksTable, List<ViewSpaceLink>>
  _viewSpaceLinksRefsTable(_$MetaDb db) => MultiTypedResultKey.fromTable(
    db.viewSpaceLinks,
    aliasName: 'space_records__id__view_space_links__space_id',
  );

  $$ViewSpaceLinksTableProcessedTableManager get viewSpaceLinksRefs {
    final manager = $$ViewSpaceLinksTableTableManager(
      $_db,
      $_db.viewSpaceLinks,
    ).filter((f) => f.spaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_viewSpaceLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpaceRecordsTableFilterComposer
    extends Composer<_$MetaDb, $SpaceRecordsTable> {
  $$SpaceRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get file => $composableBuilder(
    column: $table.file,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> viewSpaceLinksRefs(
    Expression<bool> Function($$ViewSpaceLinksTableFilterComposer f) f,
  ) {
    final $$ViewSpaceLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.viewSpaceLinks,
      getReferencedColumn: (t) => t.spaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewSpaceLinksTableFilterComposer(
            $db: $db,
            $table: $db.viewSpaceLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpaceRecordsTableOrderingComposer
    extends Composer<_$MetaDb, $SpaceRecordsTable> {
  $$SpaceRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get file => $composableBuilder(
    column: $table.file,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpaceRecordsTableAnnotationComposer
    extends Composer<_$MetaDb, $SpaceRecordsTable> {
  $$SpaceRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get file =>
      $composableBuilder(column: $table.file, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> viewSpaceLinksRefs<T extends Object>(
    Expression<T> Function($$ViewSpaceLinksTableAnnotationComposer a) f,
  ) {
    final $$ViewSpaceLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.viewSpaceLinks,
      getReferencedColumn: (t) => t.spaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewSpaceLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.viewSpaceLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpaceRecordsTableTableManager
    extends
        RootTableManager<
          _$MetaDb,
          $SpaceRecordsTable,
          SpaceRecord,
          $$SpaceRecordsTableFilterComposer,
          $$SpaceRecordsTableOrderingComposer,
          $$SpaceRecordsTableAnnotationComposer,
          $$SpaceRecordsTableCreateCompanionBuilder,
          $$SpaceRecordsTableUpdateCompanionBuilder,
          (SpaceRecord, $$SpaceRecordsTableReferences),
          SpaceRecord,
          PrefetchHooks Function({bool viewSpaceLinksRefs})
        > {
  $$SpaceRecordsTableTableManager(_$MetaDb db, $SpaceRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpaceRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpaceRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpaceRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> file = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<int?> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpaceRecordsCompanion(
                id: id,
                name: name,
                file: file,
                color: color,
                icon: icon,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String file,
                Value<int?> color = const Value.absent(),
                Value<int?> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpaceRecordsCompanion.insert(
                id: id,
                name: name,
                file: file,
                color: color,
                icon: icon,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SpaceRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({viewSpaceLinksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (viewSpaceLinksRefs) db.viewSpaceLinks,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (viewSpaceLinksRefs)
                    await $_getPrefetchedData<
                      SpaceRecord,
                      $SpaceRecordsTable,
                      ViewSpaceLink
                    >(
                      currentTable: table,
                      referencedTable: $$SpaceRecordsTableReferences
                          ._viewSpaceLinksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SpaceRecordsTableReferences(
                            db,
                            table,
                            p0,
                          ).viewSpaceLinksRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.spaceId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SpaceRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$MetaDb,
      $SpaceRecordsTable,
      SpaceRecord,
      $$SpaceRecordsTableFilterComposer,
      $$SpaceRecordsTableOrderingComposer,
      $$SpaceRecordsTableAnnotationComposer,
      $$SpaceRecordsTableCreateCompanionBuilder,
      $$SpaceRecordsTableUpdateCompanionBuilder,
      (SpaceRecord, $$SpaceRecordsTableReferences),
      SpaceRecord,
      PrefetchHooks Function({bool viewSpaceLinksRefs})
    >;
typedef $$ViewRecordsTableCreateCompanionBuilder =
    ViewRecordsCompanion Function({
      required String id,
      required String name,
      Value<bool> builtin,
      Value<bool> starredOnly,
      Value<String> keyword,
      Value<String?> fromDay,
      Value<String?> toDay,
      Value<String> weekdays,
      Value<int> sortOrder,
      Value<int> sortMode,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });
typedef $$ViewRecordsTableUpdateCompanionBuilder =
    ViewRecordsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<bool> builtin,
      Value<bool> starredOnly,
      Value<String> keyword,
      Value<String?> fromDay,
      Value<String?> toDay,
      Value<String> weekdays,
      Value<int> sortOrder,
      Value<int> sortMode,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$ViewRecordsTableReferences
    extends BaseReferences<_$MetaDb, $ViewRecordsTable, ViewRecord> {
  $$ViewRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ViewSpaceLinksTable, List<ViewSpaceLink>>
  _viewSpaceLinksRefsTable(_$MetaDb db) => MultiTypedResultKey.fromTable(
    db.viewSpaceLinks,
    aliasName: 'view_records__id__view_space_links__view_id',
  );

  $$ViewSpaceLinksTableProcessedTableManager get viewSpaceLinksRefs {
    final manager = $$ViewSpaceLinksTableTableManager(
      $_db,
      $_db.viewSpaceLinks,
    ).filter((f) => f.viewId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_viewSpaceLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ViewRecordsTableFilterComposer
    extends Composer<_$MetaDb, $ViewRecordsTable> {
  $$ViewRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get builtin => $composableBuilder(
    column: $table.builtin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get starredOnly => $composableBuilder(
    column: $table.starredOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromDay => $composableBuilder(
    column: $table.fromDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toDay => $composableBuilder(
    column: $table.toDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortMode => $composableBuilder(
    column: $table.sortMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> viewSpaceLinksRefs(
    Expression<bool> Function($$ViewSpaceLinksTableFilterComposer f) f,
  ) {
    final $$ViewSpaceLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.viewSpaceLinks,
      getReferencedColumn: (t) => t.viewId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewSpaceLinksTableFilterComposer(
            $db: $db,
            $table: $db.viewSpaceLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ViewRecordsTableOrderingComposer
    extends Composer<_$MetaDb, $ViewRecordsTable> {
  $$ViewRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get builtin => $composableBuilder(
    column: $table.builtin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get starredOnly => $composableBuilder(
    column: $table.starredOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromDay => $composableBuilder(
    column: $table.fromDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toDay => $composableBuilder(
    column: $table.toDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortMode => $composableBuilder(
    column: $table.sortMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ViewRecordsTableAnnotationComposer
    extends Composer<_$MetaDb, $ViewRecordsTable> {
  $$ViewRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get builtin =>
      $composableBuilder(column: $table.builtin, builder: (column) => column);

  GeneratedColumn<bool> get starredOnly => $composableBuilder(
    column: $table.starredOnly,
    builder: (column) => column,
  );

  GeneratedColumn<String> get keyword =>
      $composableBuilder(column: $table.keyword, builder: (column) => column);

  GeneratedColumn<String> get fromDay =>
      $composableBuilder(column: $table.fromDay, builder: (column) => column);

  GeneratedColumn<String> get toDay =>
      $composableBuilder(column: $table.toDay, builder: (column) => column);

  GeneratedColumn<String> get weekdays =>
      $composableBuilder(column: $table.weekdays, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get sortMode =>
      $composableBuilder(column: $table.sortMode, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> viewSpaceLinksRefs<T extends Object>(
    Expression<T> Function($$ViewSpaceLinksTableAnnotationComposer a) f,
  ) {
    final $$ViewSpaceLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.viewSpaceLinks,
      getReferencedColumn: (t) => t.viewId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewSpaceLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.viewSpaceLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ViewRecordsTableTableManager
    extends
        RootTableManager<
          _$MetaDb,
          $ViewRecordsTable,
          ViewRecord,
          $$ViewRecordsTableFilterComposer,
          $$ViewRecordsTableOrderingComposer,
          $$ViewRecordsTableAnnotationComposer,
          $$ViewRecordsTableCreateCompanionBuilder,
          $$ViewRecordsTableUpdateCompanionBuilder,
          (ViewRecord, $$ViewRecordsTableReferences),
          ViewRecord,
          PrefetchHooks Function({bool viewSpaceLinksRefs})
        > {
  $$ViewRecordsTableTableManager(_$MetaDb db, $ViewRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ViewRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ViewRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ViewRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> builtin = const Value.absent(),
                Value<bool> starredOnly = const Value.absent(),
                Value<String> keyword = const Value.absent(),
                Value<String?> fromDay = const Value.absent(),
                Value<String?> toDay = const Value.absent(),
                Value<String> weekdays = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> sortMode = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ViewRecordsCompanion(
                id: id,
                name: name,
                builtin: builtin,
                starredOnly: starredOnly,
                keyword: keyword,
                fromDay: fromDay,
                toDay: toDay,
                weekdays: weekdays,
                sortOrder: sortOrder,
                sortMode: sortMode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<bool> builtin = const Value.absent(),
                Value<bool> starredOnly = const Value.absent(),
                Value<String> keyword = const Value.absent(),
                Value<String?> fromDay = const Value.absent(),
                Value<String?> toDay = const Value.absent(),
                Value<String> weekdays = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> sortMode = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ViewRecordsCompanion.insert(
                id: id,
                name: name,
                builtin: builtin,
                starredOnly: starredOnly,
                keyword: keyword,
                fromDay: fromDay,
                toDay: toDay,
                weekdays: weekdays,
                sortOrder: sortOrder,
                sortMode: sortMode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ViewRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({viewSpaceLinksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (viewSpaceLinksRefs) db.viewSpaceLinks,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (viewSpaceLinksRefs)
                    await $_getPrefetchedData<
                      ViewRecord,
                      $ViewRecordsTable,
                      ViewSpaceLink
                    >(
                      currentTable: table,
                      referencedTable: $$ViewRecordsTableReferences
                          ._viewSpaceLinksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ViewRecordsTableReferences(
                            db,
                            table,
                            p0,
                          ).viewSpaceLinksRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.viewId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ViewRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$MetaDb,
      $ViewRecordsTable,
      ViewRecord,
      $$ViewRecordsTableFilterComposer,
      $$ViewRecordsTableOrderingComposer,
      $$ViewRecordsTableAnnotationComposer,
      $$ViewRecordsTableCreateCompanionBuilder,
      $$ViewRecordsTableUpdateCompanionBuilder,
      (ViewRecord, $$ViewRecordsTableReferences),
      ViewRecord,
      PrefetchHooks Function({bool viewSpaceLinksRefs})
    >;
typedef $$ViewSpaceLinksTableCreateCompanionBuilder =
    ViewSpaceLinksCompanion Function({
      required String viewId,
      required String spaceId,
      Value<int> rowid,
    });
typedef $$ViewSpaceLinksTableUpdateCompanionBuilder =
    ViewSpaceLinksCompanion Function({
      Value<String> viewId,
      Value<String> spaceId,
      Value<int> rowid,
    });

final class $$ViewSpaceLinksTableReferences
    extends BaseReferences<_$MetaDb, $ViewSpaceLinksTable, ViewSpaceLink> {
  $$ViewSpaceLinksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ViewRecordsTable _viewIdTable(_$MetaDb db) =>
      db.viewRecords.createAlias('view_space_links__view_id__view_records__id');

  $$ViewRecordsTableProcessedTableManager get viewId {
    final $_column = $_itemColumn<String>('view_id')!;

    final manager = $$ViewRecordsTableTableManager(
      $_db,
      $_db.viewRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_viewIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SpaceRecordsTable _spaceIdTable(_$MetaDb db) => db.spaceRecords
      .createAlias('view_space_links__space_id__space_records__id');

  $$SpaceRecordsTableProcessedTableManager get spaceId {
    final $_column = $_itemColumn<String>('space_id')!;

    final manager = $$SpaceRecordsTableTableManager(
      $_db,
      $_db.spaceRecords,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_spaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ViewSpaceLinksTableFilterComposer
    extends Composer<_$MetaDb, $ViewSpaceLinksTable> {
  $$ViewSpaceLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ViewRecordsTableFilterComposer get viewId {
    final $$ViewRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.viewId,
      referencedTable: $db.viewRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewRecordsTableFilterComposer(
            $db: $db,
            $table: $db.viewRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpaceRecordsTableFilterComposer get spaceId {
    final $$SpaceRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spaceId,
      referencedTable: $db.spaceRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpaceRecordsTableFilterComposer(
            $db: $db,
            $table: $db.spaceRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ViewSpaceLinksTableOrderingComposer
    extends Composer<_$MetaDb, $ViewSpaceLinksTable> {
  $$ViewSpaceLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ViewRecordsTableOrderingComposer get viewId {
    final $$ViewRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.viewId,
      referencedTable: $db.viewRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.viewRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpaceRecordsTableOrderingComposer get spaceId {
    final $$SpaceRecordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spaceId,
      referencedTable: $db.spaceRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpaceRecordsTableOrderingComposer(
            $db: $db,
            $table: $db.spaceRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ViewSpaceLinksTableAnnotationComposer
    extends Composer<_$MetaDb, $ViewSpaceLinksTable> {
  $$ViewSpaceLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ViewRecordsTableAnnotationComposer get viewId {
    final $$ViewRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.viewId,
      referencedTable: $db.viewRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ViewRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.viewRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpaceRecordsTableAnnotationComposer get spaceId {
    final $$SpaceRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spaceId,
      referencedTable: $db.spaceRecords,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpaceRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.spaceRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ViewSpaceLinksTableTableManager
    extends
        RootTableManager<
          _$MetaDb,
          $ViewSpaceLinksTable,
          ViewSpaceLink,
          $$ViewSpaceLinksTableFilterComposer,
          $$ViewSpaceLinksTableOrderingComposer,
          $$ViewSpaceLinksTableAnnotationComposer,
          $$ViewSpaceLinksTableCreateCompanionBuilder,
          $$ViewSpaceLinksTableUpdateCompanionBuilder,
          (ViewSpaceLink, $$ViewSpaceLinksTableReferences),
          ViewSpaceLink,
          PrefetchHooks Function({bool viewId, bool spaceId})
        > {
  $$ViewSpaceLinksTableTableManager(_$MetaDb db, $ViewSpaceLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ViewSpaceLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ViewSpaceLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ViewSpaceLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> viewId = const Value.absent(),
                Value<String> spaceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ViewSpaceLinksCompanion(
                viewId: viewId,
                spaceId: spaceId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String viewId,
                required String spaceId,
                Value<int> rowid = const Value.absent(),
              }) => ViewSpaceLinksCompanion.insert(
                viewId: viewId,
                spaceId: spaceId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ViewSpaceLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({viewId = false, spaceId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (viewId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.viewId,
                                referencedTable: $$ViewSpaceLinksTableReferences
                                    ._viewIdTable(db),
                                referencedColumn:
                                    $$ViewSpaceLinksTableReferences
                                        ._viewIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (spaceId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.spaceId,
                                referencedTable: $$ViewSpaceLinksTableReferences
                                    ._spaceIdTable(db),
                                referencedColumn:
                                    $$ViewSpaceLinksTableReferences
                                        ._spaceIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ViewSpaceLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$MetaDb,
      $ViewSpaceLinksTable,
      ViewSpaceLink,
      $$ViewSpaceLinksTableFilterComposer,
      $$ViewSpaceLinksTableOrderingComposer,
      $$ViewSpaceLinksTableAnnotationComposer,
      $$ViewSpaceLinksTableCreateCompanionBuilder,
      $$ViewSpaceLinksTableUpdateCompanionBuilder,
      (ViewSpaceLink, $$ViewSpaceLinksTableReferences),
      ViewSpaceLink,
      PrefetchHooks Function({bool viewId, bool spaceId})
    >;
typedef $$MetaSettingsTableCreateCompanionBuilder =
    MetaSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$MetaSettingsTableUpdateCompanionBuilder =
    MetaSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$MetaSettingsTableFilterComposer
    extends Composer<_$MetaDb, $MetaSettingsTable> {
  $$MetaSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetaSettingsTableOrderingComposer
    extends Composer<_$MetaDb, $MetaSettingsTable> {
  $$MetaSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetaSettingsTableAnnotationComposer
    extends Composer<_$MetaDb, $MetaSettingsTable> {
  $$MetaSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$MetaSettingsTableTableManager
    extends
        RootTableManager<
          _$MetaDb,
          $MetaSettingsTable,
          MetaSetting,
          $$MetaSettingsTableFilterComposer,
          $$MetaSettingsTableOrderingComposer,
          $$MetaSettingsTableAnnotationComposer,
          $$MetaSettingsTableCreateCompanionBuilder,
          $$MetaSettingsTableUpdateCompanionBuilder,
          (
            MetaSetting,
            BaseReferences<_$MetaDb, $MetaSettingsTable, MetaSetting>,
          ),
          MetaSetting,
          PrefetchHooks Function()
        > {
  $$MetaSettingsTableTableManager(_$MetaDb db, $MetaSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetaSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => MetaSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$MetaDb,
      $MetaSettingsTable,
      MetaSetting,
      $$MetaSettingsTableFilterComposer,
      $$MetaSettingsTableOrderingComposer,
      $$MetaSettingsTableAnnotationComposer,
      $$MetaSettingsTableCreateCompanionBuilder,
      $$MetaSettingsTableUpdateCompanionBuilder,
      (MetaSetting, BaseReferences<_$MetaDb, $MetaSettingsTable, MetaSetting>),
      MetaSetting,
      PrefetchHooks Function()
    >;
typedef $$MetaTombstonesTableCreateCompanionBuilder =
    MetaTombstonesCompanion Function({
      required String kind,
      required String id,
      required int deletedAt,
      Value<int> rowid,
    });
typedef $$MetaTombstonesTableUpdateCompanionBuilder =
    MetaTombstonesCompanion Function({
      Value<String> kind,
      Value<String> id,
      Value<int> deletedAt,
      Value<int> rowid,
    });

class $$MetaTombstonesTableFilterComposer
    extends Composer<_$MetaDb, $MetaTombstonesTable> {
  $$MetaTombstonesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetaTombstonesTableOrderingComposer
    extends Composer<_$MetaDb, $MetaTombstonesTable> {
  $$MetaTombstonesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetaTombstonesTableAnnotationComposer
    extends Composer<_$MetaDb, $MetaTombstonesTable> {
  $$MetaTombstonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MetaTombstonesTableTableManager
    extends
        RootTableManager<
          _$MetaDb,
          $MetaTombstonesTable,
          MetaTombstone,
          $$MetaTombstonesTableFilterComposer,
          $$MetaTombstonesTableOrderingComposer,
          $$MetaTombstonesTableAnnotationComposer,
          $$MetaTombstonesTableCreateCompanionBuilder,
          $$MetaTombstonesTableUpdateCompanionBuilder,
          (
            MetaTombstone,
            BaseReferences<_$MetaDb, $MetaTombstonesTable, MetaTombstone>,
          ),
          MetaTombstone,
          PrefetchHooks Function()
        > {
  $$MetaTombstonesTableTableManager(_$MetaDb db, $MetaTombstonesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaTombstonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaTombstonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaTombstonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> kind = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<int> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetaTombstonesCompanion(
                kind: kind,
                id: id,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String kind,
                required String id,
                required int deletedAt,
                Value<int> rowid = const Value.absent(),
              }) => MetaTombstonesCompanion.insert(
                kind: kind,
                id: id,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaTombstonesTableProcessedTableManager =
    ProcessedTableManager<
      _$MetaDb,
      $MetaTombstonesTable,
      MetaTombstone,
      $$MetaTombstonesTableFilterComposer,
      $$MetaTombstonesTableOrderingComposer,
      $$MetaTombstonesTableAnnotationComposer,
      $$MetaTombstonesTableCreateCompanionBuilder,
      $$MetaTombstonesTableUpdateCompanionBuilder,
      (
        MetaTombstone,
        BaseReferences<_$MetaDb, $MetaTombstonesTable, MetaTombstone>,
      ),
      MetaTombstone,
      PrefetchHooks Function()
    >;

class $MetaDbManager {
  final _$MetaDb _db;
  $MetaDbManager(this._db);
  $$SpaceRecordsTableTableManager get spaceRecords =>
      $$SpaceRecordsTableTableManager(_db, _db.spaceRecords);
  $$ViewRecordsTableTableManager get viewRecords =>
      $$ViewRecordsTableTableManager(_db, _db.viewRecords);
  $$ViewSpaceLinksTableTableManager get viewSpaceLinks =>
      $$ViewSpaceLinksTableTableManager(_db, _db.viewSpaceLinks);
  $$MetaSettingsTableTableManager get metaSettings =>
      $$MetaSettingsTableTableManager(_db, _db.metaSettings);
  $$MetaTombstonesTableTableManager get metaTombstones =>
      $$MetaTombstonesTableTableManager(_db, _db.metaTombstones);
}
