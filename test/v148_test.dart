import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/models/playback_models.dart';
import 'package:only_yingshi/core/models/vod_item.dart';
import 'package:only_yingshi/core/update/update_service.dart';

void main() {
  test('v1.4.8 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 1.4.22+63'));
  });
  test('v1.4.8 tracking calendar temporarily removed', () {
    final s = File('lib/ui/pages/library_page.dart').readAsStringSync();
    expect(s.contains('_TrackingCalendarCard'), isFalse);
    expect(s.contains('updateCalendarByDay'), isFalse);
    // Background favorite episode checks remain for a future restore.
    expect(s.contains('_checkFavoriteUpdates'), isTrue);
  });
  test('v1.4.8 episode increase detected, baseline no fake update', () {
    final t0 = DateTime(2026, 12, 20).millisecondsSinceEpoch;
    var fav = FavoriteItem(vodKey: 's::1', siteKey: 's', siteName: '站',
        vodId: '1', title: '剧', addedAt: t0);
    fav = fav.withEpisodeCheck(10, t0); // baseline
    expect(fav.episodeCount, 10);
    expect(fav.updateLog, isEmpty);
    fav = fav.withEpisodeCheck(10, t0 + 86400000); // no change
    expect(fav.updateLog, isEmpty);
    final t1 = DateTime(2026, 12, 29).millisecondsSinceEpoch;
    fav = fav.withEpisodeCheck(12, t1); // +2 detected on 29th
    expect(fav.updateLog.single.count, 12);
    expect(DateTime.fromMillisecondsSinceEpoch(fav.updateLog.single.at).day, 29);
    fav = fav.withEpisodeCheck(13, t1 + 3600000); // same day merges
    expect(fav.updateLog.length, 1);
    expect(fav.updateLog.single.count, 13);
    fav = fav.withEpisodeCheck(5, t1 + 86400000); // decrease re-baselines
    expect(fav.episodeCount, 5);
    expect(fav.updateLog.length, 1);
    // JSON round-trip keeps snapshot + log (old data without fields ok).
    final back = FavoriteItem.fromJson(fav.toJson());
    expect(back.episodeCount, 5);
    expect(back.updateLog.single.count, 13);
    final old = FavoriteItem.fromJson({'vodKey': 's::2', 'siteKey': 's',
        'vodId': '2', 'title': '旧', 'addedAt': t0});
    expect(old.episodeCount, 0);
    expect(old.updateLog, isEmpty);
  });
  test('v1.4.8 episode count from routes then remarks', () {
    VodItem vod(int eps, String remarks) => VodItem(id: '1', siteKey: 's',
        siteName: '站', title: '剧', remarks: remarks, playSources: [
          PlaySource(name: '线1', episodes: [
            for (var i = 0; i < eps; i++) PlayEpisode(name: '第${i + 1}集', url: 'u$i')]),
          const PlaySource(name: '线2', episodes: [PlayEpisode(name: '第1集', url: 'x')]),
        ]);
    expect(FavoriteItem.episodeCountOf(vod(12, '')), 12);
    expect(FavoriteItem.episodeCountOf(vod(0, '更新至第8集')), 8);
    expect(FavoriteItem.episodeCountOf(vod(0, 'HD')), 1); // route2 has 1 ep
  });
  test('v1.4.8 check wired: library entry + detail + favorite baseline', () {
    final lib = File('lib/ui/pages/library_page.dart').readAsStringSync();
    expect(lib.contains('_checkFavoriteUpdates'), isTrue);
    expect(lib.contains('recordFavoriteEpisodeCheck'), isTrue);
    expect(lib.contains('预估更新'), isFalse);
    final det = File('lib/ui/pages/detail_page.dart').readAsStringSync();
    expect(det.contains('episodeCount: FavoriteItem.episodeCountOf(_vod)'), isTrue);
    expect(det.contains('recordFavoriteEpisodeCheck'), isTrue);
  });
}
