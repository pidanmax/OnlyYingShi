import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:only_yingshi/core/update/update_service.dart';
import 'package:only_yingshi/ui/widgets/player_touch_gesture_layer.dart';

void main() {
  test('v1.4.10 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });

  test('v1.4.10 volume bar UI + percent wiring', () {
    final s = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(s.contains("ValueKey('player_osd_volume_slider')"), isTrue);
    expect(s.contains("ValueKey('player_osd_volume_percent')"), isTrue);
    expect(s.contains(r"'${_volume.round()}%'"), isTrue);
    expect(s.contains('trackHeight: 3'), isTrue);
    expect(s.contains('activeTrackColor: CupoColors.red'), isTrue);
  });

  testWidgets('v1.4.10 mouse left-button horizontal drag seeks', (
    tester,
  ) async {
    Duration? committed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerTouchGestureLayer.realtime(
            onTap: () {},
            onDoubleTapDown: (_) {},
            allowHorizontalSeek: true,
            readProgress: () =>
                (const Duration(seconds: 60), const Duration(seconds: 600)),
            onHorizontalSeekCommit: (d) => committed = d,
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      const Offset(200, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryButton,
    );
    await gesture.moveBy(const Offset(120, 0));
    await tester.pump();
    final hud = tester.widget<AnimatedOpacity>(
      find.byKey(const ValueKey('player_gesture_hud_opacity')),
    );
    expect(hud.opacity, 1.0);
    await gesture.up();
    await tester.pump();
    expect(committed, isNotNull);
    expect(committed!.inSeconds, greaterThan(60));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('v1.4.10 mouse vertical drag does not seek', (tester) async {
    Duration? committed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerTouchGestureLayer.realtime(
            onTap: () {},
            onDoubleTapDown: (_) {},
            allowHorizontalSeek: true,
            readProgress: () =>
                (const Duration(seconds: 60), const Duration(seconds: 600)),
            onHorizontalSeekCommit: (d) => committed = d,
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      const Offset(600, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryButton,
    );
    await gesture.moveBy(const Offset(0, -120));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    // Vertical mouse drag locks horizontal axis with ~0 dx: commit stays ~60s,
    // and crucially no volume HUD appears.
    expect(
      find.byKey(const ValueKey('player_gesture_hud_volume')),
      findsNothing,
    );
    // Seek HUD may be in tree at opacity 0; it must not be visible.
    final hud = tester.widget<AnimatedOpacity>(
      find.byKey(const ValueKey('player_gesture_hud_opacity')),
    );
    expect(hud.opacity, 0.0);
    expect(committed, isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  test('v1.4.10 title bar slightly lighter, no separator, dark gray label', () {
    final swift = File('macos/Runner/MainFlutterWindow.swift')
        .readAsStringSync();
    expect(swift.contains('titlebarSeparatorStyle = .none'), isTrue);
    expect(swift.contains('0x0D / 255.0'), isTrue);
    expect(swift.contains('0x8E / 255.0'), isTrue);
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('Color(0xFF0D0E12)'),
    );
    final shell = File('lib/ui/shell/cupo_shell.dart').readAsStringSync();
    expect(shell.contains('Color(0xFF0D0E12)'), isTrue);
  });

  test('v1.4.10 danmaku search single box auto current title', () {
    final s = File('lib/ui/pages/player_page.dart').readAsStringSync();
    expect(s.contains('_danmakuSearchEpisodeController'), isFalse);
    expect(s.contains("hintText: '集数'"), isFalse);
    final sheet = s.indexOf('Future<void> _showDanmakuSettingsSheet');
    final auto = s.indexOf('_danmakuSearchTitleController.text = currentTitle');
    expect(auto, greaterThan(sheet));
    expect(s.contains('TitleCleaner.cleanTitle(widget.vod.title)'), isTrue);
  });
}
