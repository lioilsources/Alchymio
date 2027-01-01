import 'dart:convert';

import 'package:chem_content/io.dart';
import 'package:factory_core/factory_core.dart';
import 'package:test/test.dart';

final content = loadContentDir('../chem_content/data');
final catalog = FactoryCatalog(content);

FactoryState fresh() => FactoryState(catalog, 'map.k1');

void run(FactoryState f, int ticks) {
  for (var i = 0; i < ticks; i++) {
    f.step();
  }
}

void line(FactoryState f, String def, List<(int, int, Dir)> cells) {
  for (final (x, y, d) in cells) {
    expect(f.build(def, x, y, dir: d), isNotNull, reason: '$def at $x,$y');
  }
}

/// Sea water → evaporator → salt on a belt and water in a pipe → warehouse.
FactoryState saltWorks() {
  final f = fresh();
  expect(f.build('m.solar_panel', 5, 1), isNotNull);
  expect(f.build('m.pump', 4, 10), isNotNull);
  line(f, 'p.pipe', [(5, 10, Dir.e), (6, 10, Dir.e)]);
  expect(f.build('m.evaporator', 7, 10), isNotNull);
  line(f, 'p.belt', [
    (9, 10, Dir.e),
    (10, 10, Dir.e),
    (11, 10, Dir.s),
    (11, 11, Dir.s),
    (11, 12, Dir.s),
    (11, 13, Dir.s),
  ]);
  line(f, 'p.pipe', [
    (9, 11, Dir.s),
    (9, 12, Dir.s),
    (9, 13, Dir.s),
    (9, 14, Dir.e),
    (10, 14, Dir.e),
  ]);
  return f;
}

void main() {
  test('salt works fill the warehouse and finish the first contract', () {
    final f = saltWorks();
    run(f, 3000);
    expect(f.storage['nacl'], greaterThan(20));
    expect(f.storage['h2o'], greaterThan(150));
    // Ratios are real: 9 packets of water per packet of salt.
    expect(f.delivered['h2o']! / f.delivered['nacl']!, closeTo(9, 1));
    final first = f.openContracts().first;
    expect(first.id, 'c.k1.sul');
    final coins = f.coins;
    expect(f.deliver(first.id), isTrue);
    expect(f.coins, coins + 120); // with the clean-production bonus
    expect(f.unlocks, contains('m.air_collector'));
    expect(f.openContracts().first.id, 'c.k1.voda');
  });

  test('same state and inputs give the same fingerprint after 10 000 ticks', () {
    final a = saltWorks(), b = saltWorks();
    run(a, 10000);
    run(b, 10000);
    expect(a.fingerprint(), b.fingerprint());
  });

  test('save and load give an identical state that runs on identically', () {
    final a = saltWorks();
    run(a, 1234);
    final text = jsonEncode(a.toJson());
    final b = FactoryState.fromJson(catalog, jsonDecode(text) as Map<String, Object?>);
    expect(b.fingerprint(), a.fingerprint());
    run(a, 2000);
    run(b, 2000);
    expect(b.fingerprint(), a.fingerprint());
  });

  test('a belt carries 2 packets per second, a pipe 2 per second', () {
    final f = fresh();
    f.storage['nacl'] = 500;
    f.warehouse.dispense = 'nacl';
    line(f, 'p.belt', [(12, 17, Dir.s), (12, 18, Dir.s)]);
    expect(f.build('m.chimney', 12, 19), isNotNull);
    run(f, 1000);
    expect(f.vented['nacl'], closeTo(196, 5)); // minus the first trip down the belt

    final g = fresh();
    g.storage['h2o'] = 500;
    g.warehouse.dispense = 'h2o';
    line(g, 'p.pipe', [(12, 17, Dir.s), (12, 18, Dir.s)]);
    expect(g.build('m.chimney', 12, 19), isNotNull);
    run(g, 1000);
    expect(g.vented['h2o'], closeTo(200, 2));
    expect(g.ecoScore, 100); // water is harmless
  });

  test('a pipe keeps one substance and refuses another', () {
    final f = fresh();
    final p = f.build('p.pipe', 6, 6, dir: Dir.e) as Pipe;
    expect(f.offer((6, 6), Dir.w, 'o2', 1), 1);
    expect(f.offer((6, 6), Dir.w, 'n2', 1), 0);
    expect(p.mismatch, isTrue);
    expect(f.offer((6, 6), Dir.w, 'nacl', 1), 0); // solids never enter pipes
  });

  test('electrolysis uses the real ratio 2 H2O → 2 H2 + O2', () {
    final f = fresh()..unlocks.add('m.electrolyzer');
    f.coins = 1000;
    f.build('m.solar_panel', 5, 1);
    f.build('m.solar_panel', 7, 1);
    final m = f.build('m.electrolyzer', 8, 6) as MachineEntity;
    f.setRecipe(m.id, 0);
    expect(f.recipeOf(m)!.key, 'rx.elektrolyza_vody');
    m.inBuf['h2o'] = 4;
    run(f, 25);
    expect(m.outBuf['h2'], 2);
    expect(m.outBuf['o2'], 1);
    expect(m.inBuf['h2o'], 2);
  });

  test('too little energy slows every machine by the same share', () {
    int ticksToFinish(int panels) {
      final f = fresh()..unlocks.add('m.electrolyzer');
      f.coins = 1000;
      for (var i = 0; i < panels; i++) {
        f.build('m.solar_panel', 5 + 2 * i, 1);
      }
      final m = f.build('m.electrolyzer', 8, 6) as MachineEntity;
      f.setRecipe(m.id, 0);
      m.inBuf['h2o'] = 2;
      var t = 0;
      while ((m.outBuf['h2'] ?? 0) < 2 && t < 500) {
        f.step();
        t++;
      }
      return t;
    }

    expect(ticksToFinish(2), lessThan(23));
    final slow = ticksToFinish(1); // 20 of 30 → two thirds of the speed
    expect(slow, inInclusiveRange(28, 34));
  });

  test('offline production follows steady flows and stops at two hours', () {
    final f = saltWorks();
    run(f, 2000);
    final rate = f.steadyRates()['nacl']!;
    expect(rate, greaterThan(0));
    final copy = FactoryState.fromJson(catalog, f.toJson());
    final twoHours = f.catchUp(2 * 3600)['nacl']!;
    final tenHours = copy.catchUp(10 * 3600)['nacl']!;
    expect(tenHours, twoHours);
    expect(twoHours, closeTo(rate * 72000, 1e-6));
  });

  test('a loop from the warehouse back to it makes nothing while the game is closed', () {
    final f = fresh();
    f.storage['h2o'] = 100;
    f.warehouse.dispense = 'h2o';
    line(f, 'p.pipe', [(12, 17, Dir.s), (12, 18, Dir.w), (11, 18, Dir.n), (11, 17, Dir.n)]);
    run(f, 2000);
    expect(f.delivered['h2o'], greaterThan(300)); // the water really goes round
    final before = f.storage['h2o']!;
    expect(f.catchUp(3600), isEmpty);
    expect(f.storage['h2o'], closeTo(before, 1e-6));
  });

  test('goods made from the warehouse stock use it up while the game is closed', () {
    final f = fresh()..unlocks.add('m.electrolyzer');
    f.coins = 1000;
    f.build('m.solar_panel', 5, 1);
    f.build('m.solar_panel', 7, 1);
    f.storage['h2o'] = 400;
    f.warehouse.dispense = 'h2o';
    line(f, 'p.pipe', [(12, 17, Dir.s), (12, 18, Dir.s)]);
    final m = f.build('m.electrolyzer', 11, 19, rot: 1) as MachineEntity;
    f.setRecipe(m.id, 0);
    expect(f.build('m.chimney', 11, 21), isNotNull); // oxygen
    line(f, 'p.pipe', [(12, 21, Dir.e), for (var y = 21; y >= 17; y--) (13, y, Dir.n)]);
    run(f, 1500);
    final water = f.storage['h2o']!, hydrogen = f.storage['h2']!;
    expect(water, inInclusiveRange(150, 300));
    expect(hydrogen, greaterThan(50));
    f.catchUp(7200);
    // 2 H2O → 2 H2 + O2: no more hydrogen than there was water.
    expect(f.storage['h2o'], closeTo(0, 1e-6));
    expect(f.storage['h2']! - hydrogen, closeTo(water, water * 0.1));
  });

  test('a line that lost its pump makes nothing while the game is closed', () {
    final f = saltWorks();
    run(f, 2000);
    f.demolish(f.at((4, 10))!.id);
    expect(f.catchUp(3600), isEmpty);
    run(f, 400); // the rest of the sea water still runs through
    expect(f.catchUp(3600), isEmpty);
  });

  test('vented goods add up to the same number after loading', () {
    final f = fresh()..vented.addAll({'so2': 0.1, 'co2': 0.2, 'cl2': 0.3});
    final back = FactoryState.fromJson(catalog, f.toJson());
    expect(back.harmfulVented, f.harmfulVented);
  });

  test('building rules: water, rock, plot, deposits, coins', () {
    final f = fresh();
    expect(f.canBuild('m.pump', 10, 10), BuildCheck.needsWater);
    expect(f.canBuild('m.pump', 1, 10), BuildCheck.ok);
    expect(f.canBuild('m.evaporator', 1, 10), BuildCheck.blocked);
    expect(f.canBuild('m.evaporator', 10, 3), BuildCheck.blocked); // rock
    expect(f.canBuild('p.belt', 25, 3), BuildCheck.outOfPlot);
    expect(f.canBuild('m.drill', 20, 5), BuildCheck.locked);
    f.unlocks.add('m.drill');
    expect(f.canBuild('m.drill', 20, 5), BuildCheck.needsDeposit); // coal not unlocked yet
    f.unlocks.add('dep.uhli');
    expect(f.canBuild('m.drill', 20, 5), BuildCheck.ok);
    expect(f.canBuild('m.drill', 6, 5), BuildCheck.needsDeposit);
    expect(f.canBuild('m.evaporator', 11, 14), BuildCheck.blocked); // warehouse
    f.coins = 10;
    expect(f.canBuild('m.evaporator', 6, 6), BuildCheck.noCoins);
  });

  test('demolishing refunds the full price; the warehouse stays', () {
    final f = fresh();
    final before = f.coins;
    final e = f.build('m.evaporator', 6, 6)!;
    expect(f.coins, before - 60);
    expect(f.demolish(e.id), isTrue);
    expect(f.coins, before);
    expect(f.demolish(f.warehouse.id), isFalse);
  });

  test('ports turn with the machine', () {
    final unrotated = layoutPorts(2, 2, 1, 2, (0, 0), 0);
    expect(unrotated.first.side, Dir.w);
    expect(unrotated.first.cell, (0, 0));
    final turned = layoutPorts(2, 2, 1, 2, (0, 0), 1);
    expect(turned.first.side, Dir.n);
    expect(turned.first.cell, (1, 0));
    expect(turned[1].side, Dir.s);
  });

  test('the bigger plot opens the whole map', () {
    final f = fresh();
    expect(f.buildWidth, 24);
    for (final k in content.factory.contracts.take(8)) {
      k.wants.forEach((s, n) => f.storage[s] = n.toDouble());
      expect(f.deliver(k.id), isTrue, reason: k.id);
    }
    final hospital = f.openContracts().first;
    expect(hospital.id, 'c.k2.nemocnice');
    f.storage['o2'] = 200;
    f.deliver(hospital.id);
    expect(f.buildWidth, 32);
  });

  test('100 machines and 800 packets: one second of simulation stays cheap', () {
    final f = fresh()
      ..coins = 1 << 30
      ..unlocks.addAll(['m.stirred_reactor', 'm.electrolyzer']);
    var machines = 0;
    for (var y = 0; y < 30 && machines < 100; y += 3) {
      for (var x = 5; x < 23 && machines < 100; x += 2) {
        if (f.build('m.solar_panel', x, y) != null) machines++;
      }
    }
    var packets = 0;
    for (var y = 0; y < 32 && packets < 800; y++) {
      for (var x = 0; x < 24 && packets < 800; x++) {
        final b = f.build('p.belt', x, y, dir: Dir.e);
        if (b is Belt) {
          b.slots.setAll(0, ['nacl', 'nacl', 'nacl', 'nacl']);
          packets += 4;
        }
      }
    }
    final sw = Stopwatch()..start();
    run(f, 600);
    sw.stop();
    // A minute of game time; the app needs 10 ticks per frame-second.
    expect(sw.elapsedMilliseconds, lessThan(3000), reason: '${sw.elapsedMilliseconds} ms');
  });

  test('every recipe of chapters 4–6 runs in its machine', () {
    final keys = {
      'm.blast_furnace': 'rx.vysoka_pec_souhrn',
      'm.furnace': 'rx.med_redukce',
      'm.electrolyzer': 'rx.hlinik',
      'm.solvay_tower': 'rx.solvay_souhrn',
      'm.glassworks': 'rx.sklo',
      'm.catalytic_reactor': 'rx.haber',
      'm.stirred_reactor': 'rx.siran_amonny',
    };
    final more = {'m.glassworks': 'pr.laboratorni_sklo', 'm.catalytic_reactor': 'rx.ostwald'};
    for (final (def, key) in [...keys.entries, ...more.entries].map((e) => (e.key, e.value))) {
      final f = fresh()
        ..coins = 1 << 20
        ..unlocks.addAll([def, 'land.k1', 'land.k4', 'cat.fe', 'cat.pt', 'cat.ni']);
      for (var i = 0; i < 4; i++) {
        f.build('m.solar_panel', 5 + 2 * i, 1);
      }
      final m = f.build(def, 8, 20) as MachineEntity;
      final d = catalog.machines[def]!;
      final i = d.recipes.indexWhere((r) => r.key == key);
      f.setRecipe(m.id, i);
      expect(m.recipe, i, reason: key);
      final r = f.recipeOf(m)!;
      if (r.catalysts.isNotEmpty) expect(f.setCatalyst(m.id, r.catalysts.first), isTrue);
      for (final a in r.inputs) {
        m.inBuf[a.id] = a.n;
      }
      for (var t = 0; t < r.cycle + 5; t++) {
        f.step();
      }
      for (final a in r.outputs) {
        expect(m.outBuf[a.id] ?? 0, greaterThan(0), reason: '$key makes ${a.id}');
      }
    }
  });

  test('the land grows: 24 columns, then 32×32, then 48×48', () {
    final f = fresh();
    expect((f.buildWidth, f.buildHeight), (24, 32));
    f.unlocks.add('land.k1');
    expect((f.buildWidth, f.buildHeight), (32, 32));
    f.unlocks.add('land.k4');
    expect((f.buildWidth, f.buildHeight), (48, 48));
    f.coins = 1000;
    expect(f.canBuild('m.evaporator', 40, 40), BuildCheck.ok);
  });
}
