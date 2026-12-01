/// 同步结果摘要（流程无关，Web 端也可用）
class SyncReport {
  int filesWritten = 0;
  int filesApplied = 0;
  int recordsMerged = 0;
  int deleted = 0;
  int blobs = 0;
  final List<String> errors = [];

  bool get ok => errors.isEmpty;

  String get summary =>
      'files=$filesWritten applied=$filesApplied records=$recordsMerged '
      'deleted=$deleted blobs=$blobs errors=${errors.length}';
}
