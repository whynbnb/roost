import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roost/app_info.dart';

void main() {
  test('AppInfo version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${AppInfo.pubspecVersion}'));
    expect(AppInfo.pubspecVersion.startsWith(AppInfo.version), isTrue);
  });

  test('UI renders only two version components', () {
    expect(AppInfo.versionLabel, '0.1');
    expect(AppInfo.versionLabel.split('.'), hasLength(2));
  });

  test('About links use the canonical repository', () {
    expect(AppInfo.githubUrl, 'https://github.com/whynbnb/roost');
    expect(AppInfo.license, 'MIT');
  });
}
