import 'dart:async';

import 'package:chemomat/app_state.dart';
import 'package:chemomat/factory/factory_controller.dart';
import 'package:chemomat/l10n/app_localizations.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/progress.dart';
import 'package:chemomat/store/free_tier.dart';
import 'package:chemomat/store/full_game_screen.dart';
import 'package:chemomat/store/shop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content;

/// A store that answers at once, or not at all (airplane mode).
class FakeBackend implements ShopBackend {
  FakeBackend({this.online = true, this.alreadyBought = false});
  final bool online;
  final bool alreadyBought;
  final _events = StreamController<ShopEvent>.broadcast();
  int calls = 0;

  @override
  Future<bool> isAvailable() async {
    calls++;
    return online;
  }

  @override
  Future<String?> price(String product) async => online ? '0,99 €' : null;

  @override
  Future<void> buy(String product) async => _events.add(ShopEvent.owned);

  @override
  Future<void> restore() async {
    if (alreadyBought) _events.add(ShopEvent.owned);
  }

  @override
  Stream<ShopEvent> events(String product) => _events.stream;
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
  test('no sale: the whole game is open and nothing waits (owner, 2026-12-02)', () {
    expect(FreeTier.sale, isFalse);
    final lab = LabController(content, progress: ProgressStore());
    expect(content.experiments.values.where(lab.experimentPaid), isEmpty);
    expect(FreeTier.open(false), isTrue);
  });

  group('with a sale', () {
    setUp(() => FreeTier.sale = true);
    tearDown(() => FreeTier.sale = false);
    _saleTests();
  });
}

void _saleTests() {
  test('the free game: three-star experiments wait, the rest plays (§13)', () {
    final lab = LabController(content, progress: ProgressStore());
    final paid = content.experiments.values.where(lab.experimentPaid).toList();
    expect(paid, isNotEmpty);
    expect(paid.every((x) => x.stars > FreeTier.stars), isTrue);
    // "Try it" on a card of a paid experiment opens no paid experiment.
    for (final x in paid) {
      for (final card in x.rewardCards) {
        final y = lab.experimentFor(card);
        expect(y == null || !lab.experimentPaid(y), isTrue, reason: card);
      }
    }
    lab.setFullGame();
    expect(content.experiments.values.where(lab.experimentPaid), isEmpty);
    expect(ProgressStore.fromJson(lab.progress.toJson()).fullGame, isTrue);
  });

  test('the Factory stops after chapter 3 until the game is bought', () {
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

  test('buying and restoring tell the game once; offline asks nothing more', () async {
    var told = 0;
    final shop = Shop(FakeBackend(), FreeTier.product, owned: false, onOwned: () => told++);
    await shop.load();
    expect(shop.status, ShopStatus.ready);
    expect(shop.price, '0,99 €');
    await shop.buy();
    await pumpEventQueue();
    expect(shop.owned, isTrue);
    expect(told, 1);

    final again = Shop(
      FakeBackend(alreadyBought: true),
      FreeTier.product,
      owned: false,
      onOwned: () => told++,
    );
    await again.restore();
    await pumpEventQueue();
    expect(again.owned, isTrue);
    expect(told, 2);

    final offline = FakeBackend(online: false);
    final off = Shop(offline, FreeTier.product, owned: false, onOwned: () => told++);
    expect(offline.calls, 0); // nothing is asked before a parent opens the page
    await off.load();
    expect(off.status, ShopStatus.unavailable);
    expect(told, 2);
  });

  testWidgets('the full-game page sits behind the parental gate', (tester) async {
    final shop = Shop(FakeBackend(), FreeTier.product, owned: false, onOwned: () {});
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openFullGame(context, shop, content),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byType(FullGameScreen), findsNothing);
    // A wrong answer brings a new question, not the page.
    await tester.enterText(find.byType(TextField), '1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(FullGameScreen), findsNothing);
    final q = RegExp(
      r'(\d+)\s*[×x·*]\s*(\d+)',
    ).firstMatch(tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' '))!;
    final answer = int.parse(q.group(1)!) * int.parse(q.group(2)!);
    await tester.enterText(find.byType(TextField), '$answer');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(FullGameScreen), findsOneWidget);
    expect(find.textContaining('0,99 €'), findsOneWidget);
  });
}
