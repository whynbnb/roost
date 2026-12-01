import 'sync_report.dart';

/// Web 端没有本地文件系统，无法使用共享目录同步
class SyncService {
  SyncService({
    required Object store,
    required String deviceId,
    required String rootPath,
  });

  Future<SyncReport> syncNow() async {
    final report = SyncReport();
    report.errors.add('unsupported');
    return report;
  }
}
