import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roost/app_info.dart';

void main() {
  test('AppInfo version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${AppInfo.versionLabel}'));
  });

  test('About links use the canonical repository', () {
    expect(AppInfo.githubUrl, 'https://github.com/whynbnb/roost');
    expect(AppInfo.license, 'MIT');
  });
}
