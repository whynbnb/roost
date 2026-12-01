import 'url_open_stub.dart'
    if (dart.library.io) 'url_open_io.dart';

/// 打开外部链接；返回是否成功交给系统处理。
Future<bool> openExternalUrl(String url) => openExternalUrlImpl(url);
