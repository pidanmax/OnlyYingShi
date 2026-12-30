import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/update/update_service.dart';

void main() {
  test('v145 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });

  test('mac title bar: empty, traffic lights back, charcoal vs black', () {
    final shell = File('lib/ui/shell/cupo_shell.dart').readAsStringSync();
    // Dart bar skipped on Mac entirely.
    expect(shell, contains('if (isDesktop && !Platform.isMacOS)'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('TitleBarStyle.hidden'), isFalse);
    expect(main, contains('Color(0xFF0D0E12)'));
    final swift = File('macos/Runner/MainFlutterWindow.swift')
        .readAsStringSync();
    expect(swift, contains('titlebarAppearsTransparent = false'));
    expect(swift, contains('titleVisibility = .hidden'));
    expect(swift, contains('styleMask.remove(.fullSizeContentView)'));
    expect(swift.contains('styleMask.insert(.fullSizeContentView)'), isFalse);
    for (final b in ['closeButton', 'miniaturizeButton', 'zoomButton']) {
      expect(swift, contains('standardWindowButton(.$b)?.isHidden = false'));
    }
    // Charcoal-black title bar, distinct from pure-black canvas.
    expect(swift, contains('0x0D / 255.0'));
    expect(swift, contains('0x12 / 255.0'));
  });
  test('landscape search left rail compact and aligned', () {
    final s = File('lib/ui/pages/search_page.dart').readAsStringSync();
    expect(s, contains('? 168.0'));
    expect(s, contains('? 152.0'));
    expect(s, contains(': 112.0'));
    expect(s, contains('BoxConstraints(minHeight: 34)'));
    expect(s, contains('BoxConstraints(minWidth: 30)'));
  });
  test('dolby gpu correction default off, AE switch decoupled', () {
    final s = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(s, contains('_doviPref = DoviEnginePreference.off'));
    expect(s.contains('_doviPref = DoviEnginePreference.auto'), isFalse);
    expect(s.contains("if (_kernel == 'ae') _doviPref"), isFalse);
    // AE tile no longer forces nativeEdr on.
    final aeTile = s.substring(s.indexOf('player_kernel_ae'));
    expect(aeTile.substring(0, 1600).contains('nativeEdr'), isFalse);
  });
  test('config center original page, native only for only-config', () {
    for (final fp in [
      'lib/ui/pages/settings_page.dart',
      'lib/ui/shell/cupo_shell.dart',
    ]) {
      final s = File(fp).readAsStringSync();
      expect(s, contains('configCenterFallbackScheme'), reason: fp);
      expect(s.contains('!BundleWebPage.supportsEmbeddedWebView'), isFalse, reason: fp);
      expect(s, contains('BundleConfigCenterPage('), reason: fp);
    }
  });
}
