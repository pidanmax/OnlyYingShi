import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:only_yingshi/core/player/danmaku.dart';
import 'package:only_yingshi/core/sources/subscription_loader.dart';
import 'package:only_yingshi/ui/widgets/cupo_snackbar.dart';

void main() {
  test('v1.3.9 snackbar unified above floating bar, no raw SnackBar', () {
    final helper = File('lib/ui/widgets/cupo_snackbar.dart').readAsStringSync();
    expect(helper.contains('viewPaddingOf'), isTrue);
    expect(helper.contains('safeBottom + 86'), isTrue);
    expect(helper.contains('SnackBarBehavior.floating'), isTrue);
    // Every prompt in the app goes through showCupoSnackBar; the only
    // raw showSnackBar/SnackBar( left is inside the helper itself.
    final offenders = <String>[];
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      if (e.path.endsWith('cupo_snackbar.dart')) continue;
      final src = e.readAsStringSync();
      if (src.contains('.showSnackBar(') || src.contains('SnackBar(content')) {
        offenders.add(e.path);
      }
    }
    expect(offenders, isEmpty, reason: 'raw SnackBar in $offenders');
    // Settings toast （已是当前猫源 screenshot) and bundle toast included.
    expect(
      File('lib/ui/pages/settings_page.dart')
          .readAsStringSync()
          .contains('showCupoSnackBar(context, text)'),
      isTrue,
    );
    expect(
      File('lib/ui/shell/cupo_shell.dart')
          .readAsStringSync()
          .contains('再按一次返回键退出 Only影视'),
      isTrue,
    );
  });

  test('v1.3.9 switch cat source reloads homepage recommendation', () {
    final sm = File('lib/core/sources/source_manager.dart').readAsStringSync();
    final switchBody = sm.substring(sm.indexOf('switchSavedSubscription'));
    expect(switchBody.contains('await loadHome(forceRefresh: true)'), isTrue);
    final browse = File('lib/ui/pages/browse_page.dart').readAsStringSync();
    expect(browse.contains('_maybeRetryHome'), isTrue);
    expect(browse.contains('_homeRetrySourceId'), isTrue);
  });

  testWidgets('v1.3.9 toast margin above floating bar', (tester) async {
    Future<double> marginBottom(Size size) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              viewPadding: const EdgeInsets.only(bottom: 20),
              // Shell rewrites padding.bottom to clearance; must not
              // double-count.
              padding: const EdgeInsets.only(bottom: 108),
            ),
            child: Scaffold(
              body: Builder(
                builder: (c) {
                  ctx = c;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      return cupoSnackBarMargin(ctx).bottom;
    }

    expect(await marginBottom(const Size(400, 800)), 106); // 20+86
    expect(await marginBottom(const Size(1280, 800)), 106); // unified
  });

  test('v1.3.9 danmaku matching: bare ep, totals, season', () {
    expect(DanmakuMatcher.extractEpisodeNumber('12集'), 12);
    expect(DanmakuMatcher.extractEpisodeNumber('第12期上'), 12);
    expect(DanmakuMatcher.extractEpisodeNumber('[03]'), 3);
    expect(DanmakuMatcher.extractEpisodeNumber('更新至12集'), isNull);
    expect(DanmakuMatcher.extractEpisodeNumber('全12集'), isNull);
    const ctx = DanmakuRequestContext(title: '庆余年 第二季', episodeNumber: 3);
    expect(
      DanmakuMatcher.score(
        candidateTitle: '庆余年 第一季',
        candidateEpisodeNumber: 3,
        context: ctx,
      ),
      -1,
    );
    expect(
      DanmakuMatcher.score(
        candidateTitle: '庆余年 第二季',
        candidateEpisodeNumber: 3,
        context: ctx,
      ),
      greaterThan(100),
    );
    final player = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(player.contains('_danmakuBackoff'), isTrue);
    expect(player.contains('attempt < 3'), isTrue);
    final loader = File('lib/core/player/danmaku.dart').readAsStringSync();
    expect(loader.contains('results.take(8)'), isTrue);
    expect(loader.contains('maxAttempts = 32'), isTrue);
  });

  test('v1.3.9 cat source md5 parse + auto update wiring', () {
    const hash = 'd41d8cd98f00b204e9800998ecf8427e';
    expect(SubscriptionLoader.parseMd5Manifest(hash), hash);
    expect(SubscriptionLoader.parseMd5Manifest('${hash.toUpperCase()}  index.js'), hash);
    expect(SubscriptionLoader.parseMd5Manifest('{"md5":"$hash"}'), hash);
    expect(SubscriptionLoader.parseMd5Manifest('no hash here'), '');
    final sm = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(sm.contains('checkCatSourceUpdate'), isTrue);
    expect(sm.contains('catSourceMd5ManifestUrl'), isTrue);
    expect(sm.contains('bundle_md5_by_url_v1'), isTrue);
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('checkCatSourceUpdate'), isTrue);
    expect(main.contains('Timer.periodic'), isTrue);
  });

  test('v1.3.9 version sync', () {
    expect(
      File('pubspec.yaml').readAsStringSync().contains('version: 1.4.22+63'),
      isTrue,
    );
    final upd = File('lib/core/update/update_service.dart').readAsStringSync();
    expect(upd.contains("kAppVersion = '1.4.22'"), isTrue);
    expect(upd.contains('kAppBuildNumber = 63'), isTrue);
  });
}
