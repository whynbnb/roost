/// Web 平台暂不支持文件导入导出与文件级清理
Future<String?> pickAndReadJson() async => null;

Future<bool> saveJsonToFile(String content) async => false;

Future<bool> saveBytesToFile(List<int> bytes, String suggestedName) async =>
    false;

Future<bool> saveTextToFile(String content, String suggestedName) async =>
    false;

Future<int> dataFileSize(String dbName) async => 0;

Future<bool> deleteDataFiles(String dbName) async => false;

Future<List<String>> listDataFiles({String prefix = 'roost-space-'}) async =>
    const [];
