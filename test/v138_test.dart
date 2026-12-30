import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/sources/parse_resolver.dart';
import 'package:only_yingshi/core/sources/subscription_loader.dart';

void main() {
  test('v1.3.8 sniff media from webpage and json parse', () {
    expect(
      ParseResolver.sniffMediaUrl(r'var p={"url":"https:\/\/cdn.example.com\/a.m3u8?tok=1"}'),
      'https://cdn.example.com/a.m3u8?tok=1',
    );
    expect(
      ParseResolver.sniffMediaUrl('{"code":200,"url":"https://cdn.example.com/v.mp4"}'),
      'https://cdn.example.com/v.mp4',
    );
    expect(ParseResolver.sniffMediaUrl('<html>no video</html>'), isNull);
  });

  test('v1.3.8 parses config kept, flag match, build url', () {
    final r = SubscriptionLoader().parseSubscriptionText(
      '{"sites":[],"parses":[{"name":"jx","type":1,"url":"https://jx.example/?url=","ext":{"flag":["网盘免登录"]}}]}',
    );
    expect(r.parses.length, 1);
    expect(r.parses.first.matchesFlag('网盘免登录', 'k', 'n'), isTrue);
    expect(r.parses.first.matchesFlag('other', 'k', 'n'), isFalse);
    expect(ParseResolver.buildParseUrl('https://jx.example/?url=', 'a*b'),
        'https://jx.example/?url=a*b');
  });

  test('v1.3.8 bundle proxy candidates for bare token', () {
    final c = ParseResolver.bundleProxyCandidates('http://127.0.0.1:9999', 'pan', 'tok*1');
    expect(c.first, 'http://127.0.0.1:9999/proxy/tok*1');
    expect(c.any((e) => e.contains('/spider/pan/proxy')), isTrue);
    final sm = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(sm.contains('ParseResolver(_http).resolve'), isTrue);
    expect(sm.contains('parse_configs_v1'), isTrue);
  });

  test('v1.3.8 calendar compact poster red dot today no truncation', () {
    final l = File('lib/ui/pages/library_page.dart').readAsStringSync();
    expect(l.contains('_TrackingCalendarCard'), isFalse); // v1.4.8 calendar removed
    expect(l.contains('maxLines: 1'), isTrue);
    expect(l.contains('maxWidth:640'), isFalse);
  });

  test('v1.3.8 version sync', () {
    expect(File('pubspec.yaml').readAsStringSync().contains('version: 1.4.22+63'), isTrue);
    final upd = File('lib/core/update/update_service.dart').readAsStringSync();
    expect(upd.contains("kAppVersion = '1.4.22'"), isTrue);
    expect(upd.contains('kAppBuildNumber = 63'), isTrue);
  });
}
