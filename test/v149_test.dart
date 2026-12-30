import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:only_yingshi/core/sources/source_manager.dart';
import 'package:only_yingshi/core/storage/storage_service.dart';
import 'package:only_yingshi/core/update/update_service.dart';
import 'package:only_yingshi/ui/pages/library_page.dart';
import 'package:only_yingshi/ui/theme/cupo_theme.dart';

void main() {
  test('v1.4.9 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 1.4.22+63'));
  });
  test('v1.4.9 watch time + heatmap row/column wiring', () {
    final s = File('lib/ui/pages/library_page.dart').readAsStringSync();
    expect(s.contains('library_watch_heatmap_row'), isTrue);
    expect(s.contains('library_watch_heatmap_column'), isTrue);
    expect(s.contains('constraints.maxWidth >= 900'), isTrue);
    expect(s.contains('CrossAxisAlignment.stretch'), isTrue);
  });

  test('v1.4.9 config center is complete, not only pan QR', () {
    final page = File('lib/host/bundle_web_page.dart').readAsStringSync();
    expect(page.contains('config_center_section_'), isTrue);
    expect(page.contains('站源管理'), isTrue);
    expect(page.contains('源信息与导入导出'), isTrue);
    expect(page.contains("'网盘登录', '站源管理', '弹幕服务', '源信息与导入导出'"), isTrue);
    expect(page.contains('_danmuSection'), isTrue);
    expect(page.contains('Mac 内嵌打开不跳浏览器'), isTrue);
    // Original bundle config center embedded unmodified on Mac:
    // gate includes macOS, native page is fallback only.
    expect(page.contains('Platform.isAndroid || Platform.isIOS || Platform.isMacOS'), isTrue);
    expect(page.contains('setSiteEnabled'), isTrue);
    expect(page.contains('reorderSites'), isTrue);
    expect(page.contains('_exportConfigJson'), isTrue);
    expect(page.contains('_importConfigJson'), isTrue);
    // Home (shell) and settings entries pass the manager through.
    expect(File('lib/ui/shell/cupo_shell.dart').readAsStringSync()
        .contains('sourceManager: widget.sourceManager'), isTrue);
  });
  test('v1.4.9 switch subscription cannot hang on update/home', () {
    final s = File('lib/core/sources/source_manager.dart').readAsStringSync();
    final start = s.indexOf('Future<bool> switchSavedSubscription');
    final body = s.substring(start, start + 2600);
    expect(body.contains('unawaited(checkCatSourceUpdate())'), isTrue);
    expect(body.contains('.timeout(const Duration(seconds: 25))'), isTrue);
    expect(body.contains('await checkCatSourceUpdate();'), isFalse);
  });

  Future<void> pumpAt(WidgetTester tester, Size size) async {
    final dir = Directory.systemTemp.createTempSync('v149_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final manager = SourceManager(storage: StorageService(supportDirectory: dir));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: CupoTheme.build(),
      home: Scaffold(
        body: LibraryPage(
          sourceManager: manager,
          onResumeHistory: (_) {},
          onOpenDetail: (_) {},
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('v1.4.9 landscape: watch time and heatmap same row',
      (tester) async {
    await pumpAt(tester, const Size(1400, 900));
    expect(find.byKey(const ValueKey('library_watch_heatmap_row')),
        findsOneWidget);
    final watch = tester.getTopLeft(find.text('观影时光'));
    final heat = tester.getTopLeft(find.text('观影热力图'));
    expect((watch.dy - heat.dy).abs(), lessThan(2));
    expect(heat.dx, greaterThan(watch.dx + 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('v1.4.9 portrait: watch time above heatmap', (tester) async {
    await pumpAt(tester, const Size(420, 900));
    expect(find.byKey(const ValueKey('library_watch_heatmap_column')),
        findsOneWidget);
    final watch = tester.getTopLeft(find.text('观影时光'));
    final heat = tester.getTopLeft(find.text('观影热力图'));
    expect(heat.dy, greaterThan(watch.dy + 100));
    expect((watch.dx - heat.dx).abs(), lessThan(2));
    expect(tester.takeException(), isNull);
  });
}
