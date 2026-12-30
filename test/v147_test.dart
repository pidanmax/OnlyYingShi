import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/update/update_service.dart';

void main() {
  test('v1.4.7 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });
  test('pan settings page new glass UI', () {
    final s = File('lib/ui/pages/settings_page.dart').readAsStringSync();
    expect(s, contains('pan_settings_glass_card'));
    expect(s, contains('BackdropFilter'));
    expect(
      s,
      contains('CupoColors.red.withValues(alpha: bound ? 0.16 : 0.10)'),
    );
  });
  test('title bar tiny color diff and standard-font name right of lights', () {
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('Color(0xFF0D0E12)'),
    );
    final swift = File('macos/Runner/MainFlutterWindow.swift')
        .readAsStringSync();
    expect(swift, contains('0x0D / 255.0'));
    expect(swift, contains('NSTextField(labelWithString: "Only影视")'));
    expect(swift, contains('NSFont.systemFont(ofSize: 13, weight: .medium)'));
    expect(swift, contains('accessory.layoutAttribute = .leading'));
    expect(swift, contains('addTitlebarAccessoryViewController'));
  });
  test('every pan provider has QR entry that reacts', () {
    final s = File('lib/ui/pages/settings_page.dart').readAsStringSync();
    expect(s, contains('settings_uc_qr_btn'));
    expect(s, contains("_openBundleConfigCenter(providerId: 'uc')"));
    expect(s, contains('_openBundleConfigCenter(providerId: provider.id)'));
    expect(s, contains('settings_pan_paste_'));
    final page = File('lib/host/bundle_web_page.dart').readAsStringSync();
    expect(page, contains('focusProviderId'));
    expect(page, contains('_loadQr(focus)'));
  });
}
