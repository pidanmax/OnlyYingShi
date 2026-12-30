import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:only_yingshi/core/update/update_service.dart';
import 'package:only_yingshi/ui/theme/cupo_theme.dart';
import 'package:only_yingshi/ui/widgets/tv_focusable.dart';

Color? _pillFill(WidgetTester tester, String label) {
  final container = tester.widget<AnimatedContainer>(
    find.ancestor(
      of: find.text(label),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (container.decoration as BoxDecoration?)?.color;
}

void main() {
  test('v144 version sync', () {
    expect(kAppVersion, '1.4.22');
    expect(kAppBuildNumber, 63);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 1.4.22+63'),
    );
  });

  testWidgets(
    'capsule mid-swipe: outgoing focused pill never paints over red',
    (tester) async {
      // Reproduces the reported frame: red capsule halfway between
      // pill 1 and pill 2, selection already flipped to pill 2,
      // pill 1 still holds focus. Before the fix pill 1 filled
      // opaque surfaceElevated and the red jumped under black.
      final node1 = FocusNode();
      addTearDown(node1.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                Positioned(
                  left: 55,
                  top: 0,
                  width: 110,
                  height: 38,
                  child: DecoratedBox(
                    key: const ValueKey('browse_category_indicator'),
                    decoration: BoxDecoration(
                      color: CupoColors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Row(
                  children: [
                    CupoFocusPill(
                      label: '热门电影',
                      selected: false,
                      focusNode: node1,
                      selectedColor: Colors.transparent,
                      backgroundColor: Colors.transparent,
                      focusedBackgroundColor: Colors.transparent,
                      onSelect: () {},
                    ),
                    const SizedBox(width: 10),
                    CupoFocusPill(
                      label: '热播剧集',
                      selected: true,
                      selectedColor: Colors.transparent,
                      backgroundColor: Colors.transparent,
                      focusedBackgroundColor: Colors.transparent,
                      onSelect: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      node1.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(node1.hasFocus, isTrue);
      // Neither pill may paint any fill over the capsule behind.
      expect(_pillFill(tester, '热门电影'), Colors.transparent);
      expect(_pillFill(tester, '热播剧集'), Colors.transparent);
      expect(
        find.byKey(const ValueKey('browse_category_indicator')),
        findsOneWidget,
      );
    },
  );

  testWidgets('default focused pill fill unchanged elsewhere', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CupoFocusPill(
            label: '筛选',
            selected: false,
            focusNode: node,
            onSelect: () {},
          ),
        ),
      ),
    );
    node.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_pillFill(tester, '筛选'), CupoColors.surfaceElevated);
  });

  test('unselected category pills share one uniform fill', () {
    final s = File('lib/ui/pages/browse_page.dart').readAsStringSync();
    // Every pill gets the same surface fill layer behind the capsule;
    // 热门电影 must not differ from the tabs after it.
    expect(s, contains('browse_category_unselected_bg_'));
    expect(s, contains('color: CupoColors.surface'));
    final bgAt = s.indexOf('browse_category_unselected_bg_');
    final capsuleAt = s.indexOf('browse_category_indicator');
    expect(bgAt, lessThan(capsuleAt));
  });

  test('browse category pills transparent in every state', () {
    final s = File('lib/ui/pages/browse_page.dart').readAsStringSync();
    expect(s, contains('focusedBackgroundColor:\n                                                      Colors.transparent'));
    final pill = File('lib/ui/widgets/tv_focusable.dart').readAsStringSync();
    expect(pill, contains('widget.focusedBackgroundColor'));
    expect(
      pill.contains('? CupoColors.surfaceElevated\n            : widget.backgroundColor'),
      isFalse,
    );
  });
}
