import 'dart:async';

import 'package:chemomat/app_state.dart';
import 'package:chemomat/factory/factory_controller.dart';
import 'package:chemomat/l10n/app_localizations.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/progress.dart';
import 'package:chemomat/store/free_tier.dart';
import 'package:chemomat/store/shop_screen.dart';
import 'package:chemomat/store/shop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content;

/// A store that answers at once, or not at all (airplane mode).
class FakeBackend implements ShopBackend {
  FakeBackend({this.online = true, this.alreadyBought = const {}});
  final bool online;
  final Set<String> alreadyBought;
  final _events = StreamController<(String, ShopEvent)>.broadcast();
  int calls = 0;

  @override
  Future<bool> isAvailable() async {
    calls++;
    return online;
  }

  @override
  Future<Map<String, String>> prices(Set<String> products) async => {
    if (online)
      for (final p in products) p: FreeTier.isFull(p) ? '4,99 €' : '0,99 €',
  };

  @override
  Future<void> buy(String product) async => _events.add((product, ShopEvent.owned));

  @override
  Future<void> restore() async {
    for (final p in alreadyBought) {
      _events.add((p, ShopEvent.owned));
    }
  }

  @override
  Stream<(String, ShopEvent)> events() => _events.stream;
}

Widget wrap(Widget child) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('cs'),
  home: child,
);

void main() {
  test('no sale: the whole game is open and nothing waits', () {
    FreeTier.sale = false;
    addTearDown(() => FreeTier.sale = true);
    final lab = LabController(content, progress: ProgressStore());
    expect(content.experiments.values.where(lab.experimentPaid), isEmpty);
    expect(Pack.values.every(lab.owns), isTrue);
  });

  test('every pack experiment exists; the free Kitchen has the home ones', () {
    for (final id in FreeTier.experiments.keys) {
      expect(content.experiments.containsKey(id), isTrue, reason: id);
    }
    final free = content.experiments.values.where((x) => FreeTier.packOf(x) == null).toList();
    expect(free.length, greaterThanOrEqualTo(10));
    expect(free.every((x) => x.stars == 1), isTrue);
    expect(free.where((x) => x.home != null), hasLength(7));
    // The Mars experiments wait for the Mars map, which needs the Factory pack.
    for (final x in content.experiments.values.where((x) => x.unlock == 'map.mars')) {
      expect(FreeTier.packOf(x), Pack.factory, reason: x.id);
    }
  });

  test('a pack opens its experiments only; the full game opens all (§13)', () {
    final lab = LabController(content, progress: ProgressStore());
    final paid = content.experiments.values.where(lab.experimentPaid).toList();
    expect(paid, hasLength(FreeTier.experiments.length));
    // "Try it" on a card opens no locked experiment.
    for (final x in paid) {
      for (final card in x.rewardCards) {
        final y = lab.experimentFor(card);
        expect(y == null || !lab.experimentPaid(y), isTrue, reason: card);
      }
    }
    lab.own(Pack.metals.product);
    expect(lab.owns(Pack.metals), isTrue);
    expect(lab.owns(Pack.colors), isFalse);
    expect(paid.where(lab.experimentPaid).every((x) => FreeTier.packOf(x) != Pack.metals), isTrue);
    expect(lab.packsOwned, 1);
    expect(FreeTier.fullFor(lab.packsOwned), '${FreeTier.full}_s1');
    expect(ProgressStore.fromJson(lab.progress.toJson()).packs, {'metals'});

    lab.own('${FreeTier.full}_s1');
    expect(content.experiments.values.where(lab.experimentPaid), isEmpty);
    expect(ProgressStore.fromJson(lab.progress.toJson()).fullGame, isTrue);
  });

  test('the full game gets USD 1 cheaper per pack, down to the last tier', () {
    expect(FreeTier.fullFor(0), FreeTier.full);
    expect(FreeTier.fullFor(3), '${FreeTier.full}_s3');
    expect(FreeTier.fullFor(5), '${FreeTier.full}_s4');
    expect(Pack.ofProduct('com.ol1n.chemomat.pack.lab'), Pack.lab);
    expect(Pack.values.where((p) => p.onSale), hasLength(5)); // styles too, now that the art is in
  });

  test('the Factory stops after chapter 3 until its pack is bought', () {
    final lab = LabController(content, progress: ProgressStore());
    final f = FactoryController(content)..chapterLimit = FreeTier.chapters;
    linkLabAndFactory(lab, f);
    final s = f.state;
    s.contractsDone.addAll(
      content.factory.contractsOf(s.mapId).where((k) => k.chapter <= 3).map((k) => k.id),
    );
    expect(s.openContracts(), isEmpty);
    expect(s.waitsForFullGame, isTrue);
    f.chapterLimit = null;
    expect(s.openContracts().first.chapter, 4);
  });

  test('buying and restoring tell the game once each; offline asks nothing more', () async {
    final told = <String>[];
    final shop = Shop(FakeBackend(), owned: {}, onOwned: told.add);
    await shop.load({FreeTier.full, Pack.lab.product});
    expect(shop.status, ShopStatus.ready);
    expect(shop.prices[Pack.lab.product], '0,99 €');
    await shop.buy(Pack.lab.product);
    await pumpEventQueue();
    expect(shop.owned, {Pack.lab.product});
    expect(told, [Pack.lab.product]);

    final again = Shop(
      FakeBackend(alreadyBought: {Pack.lab.product, Pack.colors.product}),
      owned: {Pack.lab.product},
      onOwned: told.add,
    );
    await again.restore();
    await pumpEventQueue();
    expect(again.owned, {Pack.lab.product, Pack.colors.product});
    expect(told, [Pack.lab.product, Pack.colors.product]);

    final offline = FakeBackend(online: false);
    final off = Shop(offline, owned: {}, onOwned: told.add);
    expect(offline.calls, 0); // nothing is asked before a parent opens the page
    await off.load({FreeTier.full});
    expect(off.status, ShopStatus.unavailable);
    expect(told, hasLength(2));
  });

  testWidgets('the shop sits behind the parental gate', (tester) async {
    final lab = LabController(content, progress: ProgressStore());
    final shop = Shop(FakeBackend(), owned: {}, onOwned: lab.own);
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              TextButton(onPressed: () => openShop(context, shop, lab), child: const Text('go')),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byType(ShopScreen), findsNothing);
    // A wrong answer brings a new question, not the page.
    await tester.enterText(find.byType(TextField), '1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(ShopScreen), findsNothing);
    final q = RegExp(
      r'(\d+)\s*[×x·*]\s*(\d+)',
    ).firstMatch(tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' '))!;
    final answer = int.parse(q.group(1)!) * int.parse(q.group(2)!);
    await tester.enterText(find.byType(TextField), '$answer');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(ShopScreen), findsOneWidget);
    expect(find.textContaining('4,99 €'), findsOneWidget);
    expect(find.textContaining('0,99 €', skipOffstage: false), findsNWidgets(5));

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('pack.metals')),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(lab.owns(Pack.metals), isTrue);
    expect(find.text('Máš'), findsOneWidget);
  });
}
