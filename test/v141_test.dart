import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/sources/parse_resolver.dart';
import 'package:only_yingshi/core/update/update_service.dart';

void main() {
  test('v141 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });

  test('parse sniff accepts JSON url without media extension', () {
    expect(
      ParseResolver.sniffMediaUrl(
        '{"url":"https://cdn.example.com/proxy/abc123?sign=x"}',
      ),
      'https://cdn.example.com/proxy/abc123?sign=x',
    );
  });

  test('bundle proxy candidates cover token forms', () {
    final c = ParseResolver.bundleProxyCandidates(
      'http://127.0.0.1:9999',
      'site1',
      '/token/abc',
    );
    expect(c, contains('http://127.0.0.1:9999/token/abc'));
    expect(c.any((e) => e.contains('/spider/site1/proxy/')), isTrue);
    expect(c.any((e) => e.contains('/website/proxy')), isTrue);
  });

  test('poster loopback rewrite + update reload wiring', () {
    final sm = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(sm, contains('rewriteLoopbackPoster'));
    expect(sm, contains('_rewriteHomePosters(cached)'));
    expect(sm, contains('_rewriteLoopbackPosters('));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('checkUpdateAndReloadHome'));
    final poster = File('lib/ui/widgets/poster_card.dart').readAsStringSync();
    expect(poster, contains('fallbackProvider'));
    final player = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(player, contains("contains('解析失败')"));
  });
}
