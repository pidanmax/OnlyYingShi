import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/update/update_service.dart';
import 'package:only_yingshi/host/bundle_host_graft.dart';

void main() {
  test('v1.4.11 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 1.4.22+63'));
  });

  test('v1.4.11 config center original page detection', () {
    // dist bundle verified on desktop: /website/ 200 text/html.
    expect(
        BundleHostGraft.isConfigCenterHtml(
            200, 'text/html', '<!DOCTYPE html><html>'),
        isTrue);
    expect(
        BundleHostGraft.isConfigCenterHtml(
            200, 'application/json', '{"video":{}}'),
        isFalse);
    expect(
        BundleHostGraft.isConfigCenterHtml(
            404, 'application/json', '{"message":"Route GET:/ not found"}'),
        isFalse);
    expect(BundleHostGraft.configCenterProbePaths.first, '/website/');
    expect(BundleHostGraft.configCenterProbePaths, contains('/'));
  });

  test('v1.4.11 inconclusive probe never falls back to self-written page',
      () {
    // Every route definitively 404/405: trimmed bundle, native QR.
    expect(BundleHostGraft.isDefinitiveNoConfigWebsite([404, 404, 405]),
        isTrue);
    // Timeout / connection error (null) or 5xx: inconclusive, the
    // original page must be opened instead of our fallback page.
    expect(BundleHostGraft.isDefinitiveNoConfigWebsite([404, null, 404]),
        isFalse);
    expect(BundleHostGraft.isDefinitiveNoConfigWebsite([500, 404]), isFalse);
    expect(BundleHostGraft.isDefinitiveNoConfigWebsite([]), isFalse);

    final graft =
        File('lib/host/bundle_host_graft.dart').readAsStringSync();
    // Browser-like probe, first-chunk only, redirect aware.
    expect(graft, contains('text/html,application/xhtml+xml'));
    expect(graft, contains('followRedirects = false'));
    expect(graft, contains('bytes.length >= 65536'));
    // Inconclusive returns the original /website/ page.
    expect(graft, contains("return 'http://127.0.0.1:\$port/website/';"));
  });

  test('v1.4.11 entries never replace original page with native page', () {
    for (final fp in [
      'lib/ui/shell/cupo_shell.dart',
      'lib/ui/pages/settings_page.dart',
    ]) {
      final s = File(fp).readAsStringSync();
      // Native page only behind the only-config sentinel.
      expect(s, contains('configCenterFallbackScheme'), reason: fp);
      expect(s.contains('!BundleWebPage.supportsEmbeddedWebView'), isFalse,
          reason: fp);
      expect(s, contains('BundleWebPage('), reason: fp);
    }
    // Settings single-pan focus entry stays native (our own page,
    // not the bundle config center).
    final settings =
        File('lib/ui/pages/settings_page.dart').readAsStringSync();
    expect(settings, contains('providerId != null'));
    expect(settings, contains('focusProviderId: providerId'));
  });
}
