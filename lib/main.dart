import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'roost_app.dart';
import 'settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 把项目自己的 MIT 许可加入 Flutter 的第三方许可页
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('LICENSE');
    yield LicenseEntryWithLineBreaks(['Roost'], text);
  });
  await AppSettings.instance.load();
  runApp(const RoostApp());
}
