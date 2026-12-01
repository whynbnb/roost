/// Web 平台没有本地文件备份能力：全部降级为空实现。
class BackupEntry {
  const BackupEntry({
    required this.path,
    required this.time,
    required this.bytes,
  });

  final String path;
  final DateTime time;
  final int bytes;

  String get name => path.split('/').last;
}

class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  Future<String?> directoryPath() async => null;

  Future<bool> autoBackupEnabled() async => false;

  Future<void> setAutoBackup(bool value) async {}

  Future<List<BackupEntry>> list() async => const [];

  Future<BackupEntry?> create() async => null;

  Future<BackupEntry?> maybeAutoBackup() async => null;

  Future<int> restore(BackupEntry entry) async => 0;

  Future<void> delete(BackupEntry entry) async {}
}
