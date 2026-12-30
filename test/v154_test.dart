import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v1.4.22+63 version sync', () {
    expect(
      File('pubspec.yaml').readAsStringSync().contains('version: 1.4.22+63'),
      isTrue,
    );
    final upd = File('lib/core/update/update_service.dart').readAsStringSync();
    expect(upd.contains("kAppVersion = '1.4.22'"), isTrue);
    expect(upd.contains('kAppBuildNumber = 63'), isTrue);
  });

  test('iOS embedded Node is integrated, not a placeholder', () {
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(swift.contains('OnlyNodeController'), isTrue);
    expect(swift.contains('node_start'), isTrue);
    expect(swift.contains('com.onlyyingshi.only_yingshi/node'), isTrue);
    expect(swift.contains('NODE_NOT_INTEGRATED'), isFalse);

    final pbx = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    expect(pbx.contains('NodeMobile.xcframework in Frameworks'), isTrue);
    expect(pbx.contains('NodeMobile.xcframework in Embed Frameworks'), isTrue);

    final fetch = File('tool/fetch_ios_node.sh').readAsStringSync();
    expect(fetch.contains('24.24.0-0'), isTrue);
    expect(fetch.contains('79360cec'), isTrue);

    final graft = File('lib/host/bundle_host_graft.dart').readAsStringSync();
    expect(graft.contains('iosLauncher'), isTrue);
    expect(graft.contains('/__only/start'), isTrue);

    final runner = File('assets/host/host_runner.js').readAsStringSync();
    expect(runner.contains('ONLY_SUPERVISOR'), isTrue);
    expect(runner.contains('supervisorStopBundle'), isTrue);

    final ci = File('ci/flutter-macos-ios.yml').readAsStringSync();
    expect(ci.contains('fetch_ios_node.sh'), isTrue);
    expect(ci.contains('NoNode'), isFalse);
    expect(ci.contains('NODE_NOT_INTEGRATED'), isFalse);
  });
}
