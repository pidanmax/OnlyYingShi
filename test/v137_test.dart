import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/core/cloud/pan_resolver.dart';

void main() {
  test('v1.3.7 single filter entry: strip pill wide-only', () {
    final b = File('lib/ui/pages/browse_page.dart').readAsStringSync();
    expect(b.contains('CupoBreakpoints.isWide(context)'), isTrue);
    final shell = File('lib/ui/shell/cupo_shell.dart').readAsStringSync();
    expect(shell.contains("ValueKey('browse_filter_toggle')"), isTrue);
  });

  test('v1.3.7 bare parse token is not directly playable', () {
    expect(
      PanResolver.isDirectlyPlayableUrl(
        '6b89cd14c170*0XXy00y7SrmfsbJwOKapMd0BaKIeZpl9MDZHEqJH+Fg=*a32df3c***eyJyb290IjoiMCJ9',
      ),
      isFalse,
    );
    expect(PanResolver.isDirectlyPlayableUrl('https://x.example/a.m3u8'), isTrue);
    expect(PanResolver.isDirectlyPlayableUrl('//x.example/a.m3u8'), isTrue);
    expect(PanResolver.normalizePlayableUrl('//x.example/a.m3u8'),
        'https://x.example/a.m3u8');
    expect(PanResolver.isDirectlyPlayableUrl('/storage/emulated/0/a.mp4'), isTrue);
    expect(PanResolver.isDirectlyPlayableUrl(''), isFalse);
  });

  test('v1.3.7 guazi 500 error is human readable with switch hint', () {
    final msg = PanResolver.formatErrorMessage(
      StateError(
        'CatPawNode /spider/guazi/3/play failed (HTTP 500): '
        '{"statusCode":500,"error":"Internal Server Error",'
        '"message":"瓜子新游客播放仍被媒体服务器拒绝（HTTP 403）"}',
      ),
      providerName: '视频源',
    );
    expect(msg.contains('瓜子新游客播放仍被媒体服务器拒绝'), isTrue);
    expect(msg.contains('切换线路'), isTrue);
    expect(msg.contains('Bad state'), isFalse);
    expect(msg.contains('statusCode'), isFalse);
  });

  test('v1.3.7 local file open error hidden', () {
    final msg = PanResolver.formatErrorMessage(
      'Failed to open /data/user/0/com.onlyyingshi.only_yingshi/files/abc*def***ghi.',
    );
    expect(msg.contains('/data/'), isFalse);
    expect(msg.contains('切换线路'), isTrue);
  });

  test('v1.3.7 calendar compact no big blank', () {
    final l = File('lib/ui/pages/library_page.dart').readAsStringSync();
    expect(l.contains('mainAxisExtent:58'), isFalse);
    expect(l.contains('maxWidth:640'), isFalse);
  });

  test('v1.3.7 version sync', () {
    expect(
      File('pubspec.yaml').readAsStringSync().contains('version: 1.4.22+63'),
      isTrue,
    );
    final upd = File('lib/core/update/update_service.dart').readAsStringSync();
    expect(upd.contains("kAppVersion = '1.4.22'"), isTrue);
    expect(upd.contains('kAppBuildNumber = 63'), isTrue);
  });
}
