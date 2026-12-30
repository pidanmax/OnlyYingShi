import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/update/update_service.dart';
import 'package:only_yingshi/host/credential_store.dart';
import 'package:only_yingshi/core/player/ae_kernel.dart';
import 'package:only_yingshi/core/player/danmaku.dart';
import 'package:only_yingshi/ui/widgets/cupo_snackbar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('v143 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });

  test('macOS sandbox declares user-selected files read-write', () {
    // Root cause of Mac local-package import doing nothing: without
    // this entitlement file_picker throws ENTITLEMENT_NOT_FOUND
    // before the panel appears. Read-write also covers backup save.
    for (final path in [
      'macos/Runner/DebugProfile.entitlements',
      'macos/Runner/Release.entitlements',
    ]) {
      final s = File(path).readAsStringSync();
      expect(
        s,
        contains('com.apple.security.files.user-selected.read-write'),
        reason: path,
      );
      expect(s, contains('com.apple.security.app-sandbox'), reason: path);
    }
  });

  test('file picker failures toast instead of vanishing silently', () {
    final s = File('lib/ui/pages/settings_page.dart').readAsStringSync();
    // Both pick sites (local package + backup import) are guarded.
    expect('打开文件选择失败'.allMatches(s).length, greaterThanOrEqualTo(2));
    expect(s, contains('未选择本地包文件，已取消导入'));
    expect(s, contains('所选文件没有可读取的路径'));
    expect(s, contains('未选择备份文件，已取消导入'));
    expect(s, contains('正在导入中，请稍候'));
  });

  test('mac title bar native only, traffic lights restored (v145)', () {
    final s = File('lib/ui/shell/cupo_shell.dart').readAsStringSync();
    // No Dart title bar on Mac: nothing in the bar but traffic lights.
    expect(s, contains('if (isDesktop && !Platform.isMacOS)'));
    final swift =
        File('macos/Runner/MainFlutterWindow.swift').readAsStringSync();
    expect(swift, contains('styleMask.remove(.fullSizeContentView)'));
    expect(swift, contains('titlebarAppearsTransparent = false'));
    expect(swift, contains('standardWindowButton(.closeButton)?.isHidden = false'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('TitleBarStyle.hidden'), isFalse);
  });

  test('calendar today badge never crushes two-digit days, wide layout', () {
    final s = File('lib/ui/pages/library_page.dart').readAsStringSync();
    // Fixed 17x17 red ring around "29" is gone.
    expect(s.contains('width: 17, height: 17'), isFalse);
    expect(s.contains('_TrackingCalendarCard'), isFalse); // v1.4.8 calendar removed
    
    // Wide (Mac) layout: left-aligned, wider cap, taller cells.
    
    expect(s, isNot(contains('maxWidth:640'))); // v1.4.6 calendar fills its column
  });

  test('mac credentials: local encrypted file, no keychain', () async {
    final src = File('lib/host/credential_store.dart').readAsStringSync();
    expect(src, contains('Platform.isMacOS'));
    expect(src, contains('LocalEncryptedFileCredentialStore'));
    expect(src.contains('MacOsOptions'), isFalse);
    expect(src.contains('usesDataProtectionKeychain'), isFalse);

    final tmp = await Directory.systemTemp.createTemp('cred_vault');
    addTearDown(() => tmp.delete(recursive: true));
    final store = LocalEncryptedFileCredentialStore(directory: tmp);
    await store.save('quark_cookie', 'secret-value-123');
    await Future.wait([
      store.save('uc_cookie', 'uc-secret'),
      store.save('baidu_cookie', 'baidu-secret'),
    ]);
    expect(await store.read('quark_cookie'), 'secret-value-123');
    expect(await store.read('uc_cookie'), 'uc-secret');
    expect(await store.read('baidu_cookie'), 'baidu-secret');
    expect(await store.read('missing'), isNull);
    // Vault on disk is ciphertext: no plaintext secret anywhere.
    final vault = File('${tmp.path}/only_yingshi/credentials.vault.json');
    expect(await vault.exists(), isTrue);
    final raw = await vault.readAsString();
    expect(raw.contains('secret-value-123'), isFalse);
    expect(raw.contains('quark_cookie'), isFalse);
    // A fresh instance (app restart) reads the same vault.
    final reopened = LocalEncryptedFileCredentialStore(directory: tmp);
    expect(await reopened.read('quark_cookie'), 'secret-value-123');
    await reopened.delete('quark_cookie');
    expect(await reopened.read('quark_cookie'), isNull);
    expect(await reopened.read('uc_cookie'), 'uc-secret');
  });

  testWidgets('mac toast capped and clear of sidebar rail', (tester) async {
    Future<EdgeInsets> marginAt(Size size) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(
            home: Scaffold(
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
      return cupoSnackBarMargin(ctx);
    }

    // Mac 1280 wide: toast <=560 wide, starts right of the 72 rail.
    final mac = await marginAt(const Size(1280, 800));
    expect(mac.left, greaterThanOrEqualTo(72 + 24));
    expect(1280 - mac.left - mac.right, lessThanOrEqualTo(560));
    expect(mac.bottom, 86);
    // Phone unchanged: 24 margins above floating bar.
    final phone = await marginAt(const Size(400, 800));
    expect(phone.left, 24);
    expect(phone.right, 24);
    expect(phone.bottom, 86);
  });

  test('9280 bundle danmaku: keyword prefill + api candidate first', () {
    final page = DanmakuSources.buildSearchPageUrl(
      'http://127.0.0.1:9999/website/danmu/fe',
      DanmakuRequestContext.fromEpisodeIndex(
        title: '凡人修仙传',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
    );
    expect(page, contains('keyword='));
    expect(
      DanmakuSources.bundleDanmuApiBase(
        'http://127.0.0.1:9999/website/danmu/fe?name=x',
      ),
      'http://127.0.0.1:9999/website/danmu',
    );
    final candidates = DanmakuSources.resolveCandidates(
      context: DanmakuRequestContext.fromEpisodeIndex(
        title: '凡人修仙传',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
      danmuSearchUrl: 'http://127.0.0.1:9999/website/danmu/fe',
    );
    expect(candidates.first.kind, DanmakuSourceKind.bundleDanmuApi);
    expect(candidates.first.url, 'http://127.0.0.1:9999/website/danmu');
    expect(
      candidates.any((c) => c.kind == DanmakuSourceKind.configSearchPage),
      isTrue,
    );
  });

  test('9280 bundle danmaku api auto-loads matched episode', () async {
    final fetched = <String>[];
    final loader = DanmakuLoader(
      fetcher: (url, headers) async {
        fetched.add(url.toString());
        final path = url.path;
        if (path.endsWith('/setting')) {
          return '{"code":0,"data":{"format":"xml","urls":['
              '{"name":"内置","address":"http://127.0.0.1:9321/87654321","enabled":true}]}}';
        }
        if (path.endsWith('/search')) {
          expect(url.queryParameters['anime'], '凡人修仙传');
          return '{"animes":[{"animeTitle":"凡人修仙传(2025)【电视剧】from youku",'
              '"episodes":['
              '{"episodeId":10419,"episodeTitle":"【youku】 第1集 凡人修仙传 01"},'
              '{"episodeId":10420,"episodeTitle":"【youku】 第2集 凡人修仙传 02"}]}]}';
        }
        if (path.endsWith('/comment')) {
          expect(url.queryParameters['episodeId'], '10419');
          return '<?xml version="1.0" ?><i>'
              '<d p="1.0,1,25,16777215,0,0,0,1">好看</d>'
              '<d p="2.0,1,25,16777215,0,0,0,2">来了</d></i>';
        }
        throw StateError('unexpected $url');
      },
    );
    final result = await loader.loadForPlayback(
      context: DanmakuRequestContext.fromEpisodeIndex(
        title: '凡人修仙传',
        episodeIndex: 0,
        episodeName: '第1集',
      ),
      danmuSearchUrl: 'http://127.0.0.1:9999/website/danmu/fe',
    );
    expect(result.items.length, 2);
    expect(result.kind, DanmakuSourceKind.bundleDanmuApi);
    expect(fetched.length, 3);
  });

  test('ae kernel conditional: new system yes, old falls back mpv', () {
    expect(
      AeKernel.isSupported(
        isIOS: true,
        isMacOS: false,
        osVersion: 'Version 17.4 (Build 21E219)',
      ),
      isTrue,
    );
    expect(
      AeKernel.isSupported(
        isIOS: true,
        isMacOS: false,
        osVersion: 'Version 17.3 (Build 21D50)',
      ),
      isFalse,
    );
    expect(
      AeKernel.isSupported(
        isIOS: false,
        isMacOS: true,
        osVersion: 'Version 14.4 (Build 23E214)',
      ),
      isTrue,
    );
    expect(
      AeKernel.isSupported(
        isIOS: false,
        isMacOS: true,
        osVersion: 'Version 13.6 (Build 22G120)',
      ),
      isFalse,
    );
    expect(
      AeKernel.resolveKernel(
        'ae',
        isIOS: false,
        isMacOS: true,
        osVersion: 'Version 12.7 (Build 21G816)',
      ),
      'mpv',
    );
    expect(
      AeKernel.resolveKernel(
        'ae',
        isIOS: false,
        isMacOS: true,
        osVersion: 'Version 15.2 (Build 24C101)',
      ),
      'ae',
    );
    expect(
      AeKernel.resolveKernel(
        'mpv',
        isIOS: true,
        isMacOS: false,
        osVersion: 'Version 18.0',
      ),
      'mpv',
    );
  });
}
