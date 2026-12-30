import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/ui/widgets/cupo_motion.dart';
import 'package:only_yingshi/ui/widgets/tv_focusable.dart';
import 'package:only_yingshi/core/player/danmaku.dart';
import 'package:only_yingshi/core/update/update_service.dart';

void main() {
  test('v1.4.13 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });

  test('v1.4.13 about page has no CupO attribution, LICENSE kept', () {
    final settings = File('lib/ui/pages/settings_page.dart').readAsStringSync();
    expect(settings, isNot(contains('二次开发')));
    expect(settings, contains('0 内置源，站源由用户自行导入'));
    final readme = File('README.md').readAsStringSync();
    expect(readme, isNot(contains('二次开发')));
    expect(readme, contains('[LICENSE](LICENSE)'));
    final license = File('LICENSE').readAsStringSync();
    expect(license, contains('MIT License'));
    expect(license, contains('Copyright (c) 2026 CupO-X Contributors'));
  });

  test('v1.4.13 bundle danmaku candidate before custom APIs', () {
    final candidates = DanmakuSources.resolveCandidates(
      context: DanmakuRequestContext.fromEpisodeIndex(
        title: '美顺与长生',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
      settings: const DanmakuSettings(
        customApis: [DanmakuApiSource(url: 'https://api.example.com/danmaku')],
      ),
      danmuSearchUrl: 'http://127.0.0.1:9999/website/danmu/fe',
    );
    final kinds = candidates.map((c) => c.kind).toList();
    expect(
      kinds.indexOf(DanmakuSourceKind.bundleDanmuApi),
      lessThan(kinds.indexOf(DanmakuSourceKind.customApi)),
    );
  });

  test('v1.4.13 bundle danmaku searches beyond first 4 sources', () async {
    // Working source is 6th; first five return no animes. Old
    // take(4) never reached it and manual search said 未搜到.
    final searched = <String>[];
    final loader = DanmakuLoader(
      fetcher: (url, headers) async {
        final path = url.path;
        if (path.endsWith('/setting')) {
          return jsonEncode({
            'code': 0,
            'data': {
              'format': 'xml',
              'urls': [
                for (var i = 1; i <= 6; i++)
                  {'name': '源$i', 'address': 'src$i', 'enabled': true},
                {'name': '禁用', 'address': 'off', 'enabled': 0},
              ],
            },
          });
        }
        if (path.endsWith('/search')) {
          searched.add(url.queryParameters['source'] ?? '');
          if (url.queryParameters['source'] != 'src6') {
            return '{"animes":[]}';
          }
          expect(url.queryParameters['anime'], '美顺与长生');
          return jsonEncode({
            'animes': [
              {
                'animeTitle': '美顺与长生',
                'episodes': [
                  {'episodeId': 42, 'episodeTitle': '第1集'},
                ],
              },
            ],
          });
        }
        if (path.endsWith('/comment')) {
          expect(url.queryParameters['source'], 'src6');
          return '<?xml version="1.0" ?><i>'
              '<d p="1.0,1,25,16777215,0,0,0,1">来了</d></i>';
        }
        throw StateError('unexpected $url');
      },
    );
    final result = await loader.loadForPlayback(
      context: DanmakuRequestContext.fromEpisodeIndex(
        title: '美顺与长生',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
      danmuSearchUrl: 'http://127.0.0.1:9999/website/danmu/fe',
    );
    expect(result.items.length, 1);
    expect(result.kind, DanmakuSourceKind.bundleDanmuApi);
    expect(searched, contains('src6'));
    expect(searched, isNot(contains('off')));
  });

  test('v1.4.13 tolerant setting/search shapes + keyword fallback', () async {
    var searchCalls = 0;
    final loader = DanmakuLoader(
      fetcher: (url, headers) async {
        if (url.path.endsWith('/setting')) {
          // Fork shape: top-level urls, url field, string enabled.
          return jsonEncode({
            'urls': [
              {'url': 'fork-src', 'enabled': 'true'},
            ],
          });
        }
        if (url.path.endsWith('/search')) {
          searchCalls++;
          // anime= unrecognized by this fork; keyword= works.
          if (url.queryParameters['keyword'] == null) {
            return '{"data":{"animes":[]}}';
          }
          return jsonEncode({
            'data': {
              'animes': [
                {
                  'title': '美顺与长生',
                  'episodes': [
                    {'id': 7, 'title': '第1集'},
                  ],
                },
              ],
            },
          });
        }
        if (url.path.endsWith('/comment')) {
          return '<?xml version="1.0" ?><i>'
              '<d p="1.0,1,25,16777215,0,0,0,1">好</d></i>';
        }
        throw StateError('unexpected $url');
      },
    );
    final result = await loader.loadForPlayback(
      context: DanmakuRequestContext.fromEpisodeIndex(
        title: '美顺与长生',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
      danmuSearchUrl: 'http://127.0.0.1:9999/website/danmu/fe',
    );
    expect(result.items.length, 1);
    expect(searchCalls, 2);
  });

  test('v1.4.13 dead derived danmu page is not advertised', () async {
    final loader = DanmakuLoader(
      fetcher: (url, headers) async => throw StateError('404 $url'),
    );
    final result = await loader.loadForPlayback(
      context: DanmakuRequestContext.fromEpisodeIndex(
        title: '美顺与长生',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
      danmuSearchUrl: 'http://127.0.0.1:9999/website/danmu/fe',
    );
    expect(result.items, isEmpty);
    expect(result.searchPageUrl, isEmpty);
  });

  test('v1.4.13 derivation + deep config search wired', () {
    final sm = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(sm, contains('Future<String> bundleDanmuSearchUrl()'));
    expect(sm, contains('/website/danmu/fe'));
    final player = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(player, contains('bundleDanmuSearchUrl()'));
    final loader = File('lib/core/sources/subscription_loader.dart')
        .readAsStringSync();
    expect(loader, contains('deepDanmuSearchUrl'));
  });

  testWidgets('v1.4.13 unselected nav item has no white focus frame', (
    tester,
  ) async {
    CupoFocusNavigationTracker.notePointerUse();
    final focusedSeen = <String, bool>{};
    Widget item(String label, {bool autofocus = false}) => CupoFocusableBox(
      autofocus: autofocus,
      onTap: () {},
      builder: (_, focused, hovered) {
        focusedSeen[label] = focused;
        return Container(
          width: 120,
          height: 40,
          decoration: BoxDecoration(
            border: Border.all(color: focused ? Colors.white : Colors.grey),
          ),
          child: Text(label),
        );
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [item('播放器设置', autofocus: true), item('站源与订阅')],
          ),
        ),
      ),
    );
    await tester.pump();
    // Pointer mode: autofocused first item must not show the ring.
    expect(focusedSeen['播放器设置'], isFalse);
    // Tapping another group moves focus; first item stays unframed.
    await tester.tap(find.text('站源与订阅'));
    await tester.pump();
    expect(focusedSeen['播放器设置'], isFalse);
    expect(focusedSeen['站源与订阅'], isFalse);
  });

  testWidgets('v1.4.13 settings switcher top-anchors new content', (
    tester,
  ) async {
    Widget page(Widget child) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: CupoFadeSlideSwitcher(rise: 0, child: child),
        ),
      ),
    );
    await tester.pumpWidget(
      page(
        const SizedBox(
          key: ValueKey('tall'),
          width: 200,
          height: 600,
          child: Text('tall'),
        ),
      ),
    );
    await tester.pumpWidget(
      page(
        const SizedBox(
          key: ValueKey('short'),
          width: 200,
          height: 100,
          child: Text('short'),
        ),
      ),
    );
    // Mid-transition: short content starts at the top, not centered
    // in the tall outgoing child's height (was: 上闪 on settle).
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getTopLeft(find.text('short')).dy, 0);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('short')).dy, 0);
  });
}
