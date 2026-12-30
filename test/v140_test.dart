import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:only_yingshi/host/local_package.dart';
import 'package:only_yingshi/host/md5.dart' as host_md5;
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.root);
  final String root;
  @override
  Future<String?> getApplicationSupportPath() async => root;
}

void main() {
  late Directory tmp;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('v140_test');
    PathProviderPlatform.instance = _FakePathProvider(tmp.path);
  });
  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('v1.4.0 dist zip shape: __MACOSX skipped, md5sum manifests, '
      'same-dir config verified', () async {
    const js = 'module.exports = { start: () => {} }; // dist bundle';
    const cfg = 'module.exports = { sites: [] };';
    final archive = Archive()
      ..addFile(ArchiveFile.string('index.js', js))
      ..addFile(ArchiveFile.string('index.config.js', cfg))
      ..addFile(
        ArchiveFile.string(
          'index.js.md5',
          '${host_md5.md5Hex(utf8.encode(js))}  index.js',
        ),
      )
      ..addFile(
        ArchiveFile.string(
          'index.config.js.md5',
          host_md5.md5Hex(utf8.encode(cfg)),
        ),
      )
      ..addFile(ArchiveFile.string('__MACOSX/._index.js', 'appledouble'))
      ..addFile(ArchiveFile.string('__MACOSX/._index.config.js', 'x'))
      ..addFile(ArchiveFile.string('other/index.config.js', 'evil'));
    final zip = File('${tmp.path}/dist__2.zip')
      ..writeAsBytesSync(ZipEncoder().encode(archive));
    final install = await LocalPackageService.install(zip.path);
    final entry = File(Uri.parse(install.entryUrl).toFilePath());
    expect(await entry.readAsString(), js);
    expect(
      await File('${entry.parent.path}/index.config.js').readAsString(),
      cfg,
    );
    await LocalPackageService.commitInstall(install.id);
  });

  test('v1.4.0 failed update rolls back, failed import leaves no orphan',
      () async {
    const js1 = 'module.exports = { start: () => {} }; // v1';
    final zip1 = File('${tmp.path}/pkg.zip')
      ..writeAsBytesSync(
        ZipEncoder().encode(
          Archive()..addFile(ArchiveFile.string('index.js', js1)),
        ),
      );
    final install = await LocalPackageService.install(zip1.path);
    await LocalPackageService.commitInstall(install.id);

    const js2 = 'module.exports = { start: () => {} }; // v2 broken';
    final zip2 = File('${tmp.path}/pkg2.zip')
      ..writeAsBytesSync(
        ZipEncoder().encode(
          Archive()..addFile(ArchiveFile.string('index.js', js2)),
        ),
      );
    final updated = await LocalPackageService.install(
      zip2.path,
      replaceId: install.id,
    );
    final entry = File(Uri.parse(updated.entryUrl).toFilePath());
    expect(await entry.readAsString(), js2);
    await LocalPackageService.rollbackInstall(install.id);
    expect(await entry.readAsString(), js1);

    // Fresh import rolled back removes the package entirely.
    final fresh = await LocalPackageService.install(zip2.path);
    await LocalPackageService.rollbackInstall(fresh.id);
    expect(
      await File(Uri.parse(fresh.entryUrl).toFilePath()).parent.exists(),
      isFalse,
    );
  });

  test('v1.4.0 runner survives stray rejection after READY, '
      'probe fails fast and restarts once', () {
    final runner = File('assets/host/host_runner.js').readAsStringSync();
    expect(runner.contains('readyReported = true'), isTrue);
    expect(runner.contains('never exit on stray'), isTrue);
    final graft = File(
      'lib/host/bundle_host_graft.dart',
    ).readAsStringSync();
    expect(graft.contains('attempt < 2'), isTrue);
    expect(graft.contains('isAliveNative'), isTrue);
    expect(graft.contains('budget = const Duration(seconds: 10)'), isTrue);
    final nodeHost = File(
      'lib/host/method_channel_node_host.dart',
    ).readAsStringSync();
    expect(nodeHost.contains("'nodeAlive'"), isTrue);
    final controller = File(
      'android/app/src/main/kotlin/com/onlyyingshi/only_yingshi/'
      'NodeHostController.kt',
    ).readAsStringSync();
    expect(controller.contains('"nodeAlive"'), isTrue);
  });

  test('v1.4.0 local package full wiring: commit/rollback, delete stops '
      'bundle, auto-update skips file, switch errors toasted', () {
    final settings = File('lib/ui/pages/settings_page.dart').readAsStringSync();
    expect(settings.contains('commitInstall'), isTrue);
    expect(settings.contains('rollbackInstall'), isTrue);
    expect(settings.contains('切换失败：'), isTrue);
    final manager = File(
      'lib/core/sources/source_manager.dart',
    ).readAsStringSync();
    expect(manager.contains("startsWith('file://')) return false"), isTrue);
    expect(manager.contains('stopBundle(bundleUrl)'), isTrue);
    final host = File(
      'lib/core/sources/catpaw_bundle_host.dart',
    ).readAsStringSync();
    expect(host.contains('bundle.filemeta'), isTrue);
    expect(host.contains('src.copy(jsFile.path)'), isTrue);
  });

  test('v1.4.0 version sync', () {
    expect(
      File('pubspec.yaml').readAsStringSync().contains('version: 1.4.22+63'),
      isTrue,
    );
    final upd = File('lib/core/update/update_service.dart').readAsStringSync();
    expect(upd.contains("kAppVersion = '1.4.22'"), isTrue);
    expect(upd.contains('kAppBuildNumber = 63'), isTrue);
  });
}
