import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/cloud/pan_resolver.dart';
import 'package:only_yingshi/core/sources/parse_resolver.dart';
import 'package:only_yingshi/core/update/update_service.dart';
import 'package:only_yingshi/ui/widgets/poster_card.dart';

void main() {
  test('v142 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 1.4.22+63'));
  });

  test('parse page detection: webpage yes, direct hls no', () {
    expect(PanResolver.looksLikeParsePageUrl(
        'https://jx.example.com/play.html?url=abc'), isTrue);
    expect(PanResolver.looksLikeParsePageUrl(
        'https://api.example.com/parse?url=https://v.example.com/x'), isTrue);
    expect(PanResolver.looksLikeParsePageUrl(
        'https://cdn.example.com/data/hls/7/index?sign=x'), isFalse);
    expect(PanResolver.looksLikeParsePageUrl(
        'https://cdn.example.com/v/index.m3u8'), isFalse);
    expect(PanResolver.looksLikeParsePageUrl('ddvod-abc123'), isFalse);
  });

  test('sniff relative and player_aaaa media', () {
    expect(
      ParseResolver.sniffMediaUrl(
        '<script>var player_aaaa={"url":"/hls/abc/index.m3u8"}</script>',
        baseUrl: 'https://jx.example.com/play.html',
      ),
      'https://jx.example.com/hls/abc/index.m3u8',
    );
    expect(
      ParseResolver.sniffMediaUrl('{"url":"https://cdn.example.com/a.mp4"}'),
      'https://cdn.example.com/a.mp4',
    );
  });

  test('douban poster fallback mirrors', () {
    final alts = PosterCard.posterFallbackUrls(
        'https://img3.doubanio.com/view/photo/m_ratio_poster/public/p1.jpg');
    expect(alts.length, greaterThanOrEqualTo(3));
    expect(alts.any((e) => e.contains('s_ratio_poster')), isTrue);
  });

  test('local package file bundle sites not filtered + calendar rows', () {
    final loader =
        File('lib/core/sources/subscription_loader.dart').readAsStringSync();
    expect(loader, contains("isCatPawRoute && resolvedApi.startsWith('file://')"));
    final sm = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(sm, contains('looksLikeParsePageUrl(playRes.url)'));
    final lib = File('lib/ui/pages/library_page.dart').readAsStringSync();
    expect(lib.contains('_TrackingCalendarCard'), isFalse); // v1.4.8 calendar removed
    expect(lib.contains('GridView.builder(shrinkWrap:true, physics:const NeverScrollableScrollPhysics(), gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:7'), isFalse);
  });
}
