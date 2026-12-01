import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'meta_table.dart';

part 'meta_db.g.dart';

/// 管理库：N 个子库 + 1 个 meta 库。
/// 这里只存“有哪些子库、有哪些视图、视图选择哪些子库、当前选中的库/视图”，
/// 不存任何思绪或日历数据。
@DriftDatabase(tables: [
  SpaceRecords,
  ViewRecords,
  ViewSpaceLinks,
  MetaSettings,
])
class MetaDb extends _$MetaDb {
  MetaDb({String name = 'roost-meta'}) : super(_open(name));

  MetaDb.connect(super.connection);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          // 追加字段：保留用户的库/视图注册表
          if (from < 2) {
            await m.addColumn(viewRecords, viewRecords.sortMode);
          }
        },
        onCreate: (m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_view_links_space '
            'ON view_space_links (space_id)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_space_records_sort '
            'ON space_records (sort_order)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_view_records_sort '
            'ON view_records (sort_order)',
          );
        },
      );

  Future<bool> isHealthy() async {
    try {
      final rows = await customSelect('PRAGMA quick_check').get();
      final ok = rows.isNotEmpty && rows.first.read<String>('quick_check') == 'ok';
      if (!ok) return false;
      await select(spaceRecords).get();
      await select(viewRecords).get();
      await select(viewSpaceLinks).get();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> getSetting(String key) async {
    final row = await (select(metaSettings)..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await into(metaSettings).insertOnConflictUpdate(
      MetaSettingsCompanion.insert(key: key, value: value),
    );
  }

  static QueryExecutor _open(String name) {
    return driftDatabase(
      name: name,
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }
}
