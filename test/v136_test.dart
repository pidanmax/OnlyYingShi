import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/live/live_models.dart';
import 'package:only_yingshi/core/models/site_config.dart';
import 'package:only_yingshi/core/sources/catpaw_bundle_host.dart';
import 'package:only_yingshi/host/pan_providers.dart';

SiteConfig site({
  String key = 'k',
  String name = '站',
  String apiUrl = 'https://x.example/index.js#catpaw_api=/spider/k/3',
  String siteType = '',
}) => SiteConfig(key: key, name: name, apiUrl: apiUrl, siteType: siteType);

void main() {
  test('v1.3.6 live spider site recognized by type/name, not playlist', () {
    final live = site(
      key: 'zhibo',
      name: '综合直播',
      apiUrl: 'https://x.example/index.js#catpaw_api=/spider/zhibo/3',
    );
    expect(live.isLiveSite, isTrue);
    expect(live.isLiveSpiderSite, isTrue);
    expect(live.isContentSite, isFalse);
    // Renamed live site still classified by type field.
    final renamed = site(name: '电视台', siteType: 'live');
    expect(renamed.isLiveSite, isTrue);
    expect(renamed.isLiveSpiderSite, isTrue);
    const src = LiveSourceConfig(
      name: '综合直播',
      url: 'u',
      origin: LiveSourceOrigin.site,
      siteKey: 'zhibo',
    );
    expect(src.isSpiderSite, isTrue);
    expect(LiveSourceConfig.fromJson(src.toJson()).siteKey, 'zhibo');
    const ch = LiveChannel(name: 'CCTV', url: '', siteKey: 'zhibo', vodId: '1');
    expect(ch.isSpiderChannel, isTrue);
    final mgr = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(mgr.contains('_fetchLiveSpiderChannels'), isTrue);
    expect(mgr.contains('resolveLiveChannelUrl'), isTrue);
  });

  test('v1.3.6 push/webpage sites excluded from content by type', () {
    expect(site(siteType: 'push').isPushSite, isTrue);
    expect(site(siteType: 'push').isContentSite, isFalse);
    expect(site(siteType: 'webpage').isWebPageSite, isTrue);
    expect(site(siteType: 'webpage').isContentSite, isFalse);
    // Renamed push site via spider route still classified.
    expect(
      site(
        name: '投屏',
        apiUrl: 'https://x.example/index.js#catpaw_api=/spider/push/3',
      ).isPushSite,
      isTrue,
    );
    expect(site().isContentSite, isTrue);
    // siteType survives JSON round-trip; numeric type ignored.
    expect(SiteConfig.fromJson(site(siteType: 'push').toJson()).isPushSite, isTrue);
    expect(
      SiteConfig.fromJson({
        'key': 'a',
        'name': 'b',
        'apiUrl': 'https://x.example/a.js',
        'type': 3,
      }).siteType,
      '',
    );
  });

  test('v1.3.6 pan providers all have qr + guangya, login prompt', () {
    expect(kPanProviders.map((p) => p.id), contains('guangya'));
    for (final p in kPanProviders) {
      expect(p.qrEndpoint, isNotNull, reason: p.id);
      expect(p.endpoint.startsWith('/'), isTrue, reason: p.id);
    }
    expect(panProviderForError('还没有配置光鸭 Cookie')?.id, 'guangya');
    final mgr = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(mgr.contains('源配置中心扫码登录网盘'), isTrue);
    final browse = File('lib/ui/pages/browse_page.dart').readAsStringSync();
    expect(browse.contains('widget.sourceManager.homeError'), isTrue);
  });

  test('v1.3.6 douban info home 500 fallback + init retry', () {
    final mgr = File('lib/core/sources/source_manager.dart').readAsStringSync();
    expect(mgr.contains('site.isInfoSite'), isTrue);
    expect(mgr.contains('_doubanDiscovery.fetchHome()'), isTrue);
    final engine = File(
      'lib/core/sources/catvod_js_engine.dart',
    ).readAsStringSync();
    expect(engine.contains('on TimeoutException'), isTrue);
    expect(engine.contains("action: 'init'"), isTrue);
  });

  test('v1.3.6 remote shell parse + cache real bundle', () {
    const shell = '''
const CONFIG_URL = 'https://cfg.example/nodejs.txt';
const FALLBACK = { url: 'https://cdn.example/real.jpg', md5: 'cc4b77c11395a37ce222e363ecb7cfd1', size: 6847011 };
''';
    final parsed = CatPawBundleHost.parseRemoteShell(shell);
    expect(parsed, isNotNull);
    expect(parsed!.configUrl, 'https://cfg.example/nodejs.txt');
    expect(parsed.fallbackMd5, 'cc4b77c11395a37ce222e363ecb7cfd1');
    // Normal large bundle is not a shell.
    expect(CatPawBundleHost.parseRemoteShell('x' * (200 * 1024)), isNull);
    expect(CatPawBundleHost.parseRemoteShell('const a = 1;'), isNull);
    final host = File(
      'lib/core/sources/catpaw_bundle_host.dart',
    ).readAsStringSync();
    expect(host.contains('_resolveRemoteShell'), isTrue);
  });

  test('v1.3.6 danmaku auto loopback resolve + retry', () {
    final player = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(player.contains('resolveBundleLoopbackUrl'), isTrue);
    expect(player.contains('result.items.isEmpty && !manual'), isTrue);
  });

  test('v1.3.6 switch cat source glass list select, not tap-switch', () {
    final settings = File(
      'lib/ui/pages/settings_page.dart',
    ).readAsStringSync();
    expect(settings.contains('settings_subscription_switch_btn'), isTrue);
    expect(settings.contains('_showSwitchSubscriptionDialog'), isTrue);
    expect(settings.contains('showCupoGlassDialog<String>'), isTrue);
    expect(settings.contains('subscription_switch_confirm_btn'), isTrue);
    expect(settings.contains("title: '切换猫源'"), isTrue);
    // 切换猫源 is the second option: 添加订阅 row comes first.
    expect(
      settings.indexOf('settings_subscription_add_btn'),
      lessThan(settings.indexOf('settings_subscription_switch_btn')),
    );
  });

  test('v1.3.6 version sync', () {
    expect(
      File('pubspec.yaml').readAsStringSync().contains('version: 1.4.22+63'),
      isTrue,
    );
    final upd = File(
      'lib/core/update/update_service.dart',
    ).readAsStringSync();
    expect(upd.contains("kAppVersion = '1.4.22'"), isTrue);
    expect(upd.contains('kAppBuildNumber = 63'), isTrue);
  });
}
