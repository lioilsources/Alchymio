import 'dart:io';

import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/progress.dart';
import 'package:chemomat/settings_screen.dart';
import 'package:chemomat/store/free_tier.dart';
import 'package:chemomat/store/rating.dart';
import 'package:chemomat/store/shop.dart';
import 'package:chemomat/store/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content, play;
import 'store_test.dart' show FakeBackend, wrap;

void main() {
  test('a won experiment is the core action', () {
    var done = 0;
    play('exp.sopka', onDone: () => done++);
    expect(done, 1);
  });

  testWidgets('a purchase in the shop is the parent-zone happy moment', (tester) async {
    final lab = LabController(content, progress: ProgressStore());
    final shop = Shop(FakeBackend(), owned: {}, onOwned: lab.own);
    final bought = <String>[];
    var left = 0;
    await tester.pumpWidget(
      wrap(ShopScreen(shop: shop, lab: lab, onBought: bought.add, onLeft: () => left++)),
    );
    await tester.pumpAndSettle();
    expect(bought, isEmpty);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('pack.metals')),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(bought, [Pack.metals.product]);
    await tester.pumpWidget(const SizedBox());
    expect(left, 1, reason: 'a waiting prompt must not reach the child');
  });

  testWidgets('leaving the shop without buying asks for nothing', (tester) async {
    final lab = LabController(content, progress: ProgressStore());
    final shop = Shop(FakeBackend(), owned: {}, onOwned: lab.own);
    final bought = <String>[];
    var left = 0;
    await tester.pumpWidget(
      wrap(ShopScreen(shop: shop, lab: lab, onBought: bought.add, onLeft: () => left++)),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    expect(bought, isEmpty);
    expect(left, 1);
  });

  testWidgets('"Rate the app" sits behind the parental gate', (tester) async {
    final lab = LabController(content, progress: ProgressStore());
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              SettingsScreen(controller: lab, onSave: () {}, onRate: () => rateApp(context)),
        ),
      ),
    );
    expect(find.text('Ohodnotit appku'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rateApp')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget, reason: 'the gate asks first');
  });

  test('the review state survives in its own file', () async {
    final dir = Directory.systemTemp.createTempSync('liveops');
    addTearDown(() => dir.deleteSync(recursive: true));
    await FileLiveOpsStore(dir).write('liveops_core_actions', '3');
    expect(await FileLiveOpsStore(dir).read('liveops_core_actions'), '3');
    await FileLiveOpsStore(dir).remove('liveops_core_actions');
    expect(await FileLiveOpsStore(dir).read('liveops_core_actions'), isNull);
    File('${dir.path}/liveops.json').writeAsStringSync('{broken');
    expect(await FileLiveOpsStore(dir).read('x'), isNull);
  });
}
