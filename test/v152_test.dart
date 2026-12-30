import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/update/update_service.dart';

void main() {
  test('v1.4.13 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 1.4.22+63'));
  });

  test('v1.4.13 Mac embeds config center, no system-browser fallback', () {
    final s = File('lib/host/bundle_web_page.dart').readAsStringSync();
    // Mac is an embedded-WebView platform.
    expect(s, contains('Platform.isAndroid || Platform.isIOS || Platform.isMacOS'));
    // Root cause: setBackgroundColor throws synchronously on macOS
    // in webview_flutter_wkwebview; it must be guarded by !isMacOS
    // and must not sit in the controller-creation cascade.
    final cascade = s.substring(
        s.indexOf('_controller = WebViewController()'),
        s.indexOf('..loadRequest(uri);'));
    expect(cascade, isNot(contains('setBackgroundColor')));
    expect(s, contains('if (!Platform.isMacOS)'));
    expect(s.lastIndexOf('setBackgroundColor'),
        greaterThan(s.indexOf('if (!Platform.isMacOS)')));
    // Controller-creation failure is surfaced, never silently nulled.
    expect(s, isNot(contains('catch (_) { _controller = null; }')));
    expect(s, contains("_error = '\$e';"));
  });
}
