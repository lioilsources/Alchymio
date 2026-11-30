import 'dart:convert';

import 'package:chem_content/io.dart';
import 'package:factory_core/factory_core.dart';
import 'package:test/test.dart';

final content = loadContentDir('../chem_content/data');
final catalog = FactoryCatalog(content);

void run(FactoryState f, int ticks) {
  for (var i = 0; i < ticks; i++) {
    f.step();
  }
}

/// A factory whose story is over: it has made hydrogen and soap before.
FactoryState storyDone([String map = 'map.k1']) {
  final f = FactoryState(catalog, map);
  f.contractsDone.addAll(content.factory.contractsOf(map).map((k) => k.id));
  f.recipesRun.addAll(['rx.elektrolyza_vody', 'rx.zmydelneni']);
  f.samples.addAll(['h2', 'o2', 'c18h35nao2', 'c3h8o3']);
  return f;
}

void main() {
  test('every recipe of chapters 7–8 and of Mars runs in its machine', () {
    final cases = [
      ('map.k1', 'm.stirred_reactor', 'rx.hydrolyza_sacharozy'),
      ('map.k1', 'm.fermentor', 'rx.kvaseni'),
      ('map.k1', 'm.fermentor', 'rx.ocet_vyroba'),
      ('map.k1', 'm.stirred_reactor', 'rx.esterifikace'),
      ('map.k1', 'm.stirred_reactor', 'rx.zmydelneni'),
      ('map.k1', 'm.distillation_column', 'pr.destilace_ropy'),
      ('map.k1', 'm.catalytic_reactor', 'pr.krakovani'),
      ('map.k1', 'm.polymerization_reactor', 'pr.polymerace'),
      ('map.k1', 'm.recycler', 'pr.recyklace'),
      ('map.mars', 'm.catalytic_reactor', 'rx.sabatier'),
      ('map.mars', 'm.fuel_cell', 'rx.h2_o2'),
    ];
    for (final (map, def, key) in cases) {
      final f = FactoryState(catalog, map)
        ..coins = 1 << 20
        ..unlocks.addAll([
          def,
          'land.k1',
          'land.k4',
          'cat.ni',
          'cat.h2so4',
          'cat.mat.drozdi',
          'cat.mat.octove_bakterie',
        ]);
      for (var i = 0; i < 4; i++) {
        f.build('m.solar_panel', 14 + 2 * i, 1);
      }
      final m = f.build(def, 16, 16) as MachineEntity;
      final d = catalog.machines[def]!;
      final i = d.recipes.indexWhere((r) => r.key == key);
      f.setRecipe(m.id, i);
      expect(m.recipe, i, reason: key);
      final r = f.recipeOf(m)!;
      if (r.catalysts.isNotEmpty) expect(f.setCatalyst(m.id, r.catalysts.first), isTrue);
      for (final a in r.inputs) {
        m.inBuf[a.id] = a.n;
      }
      run(f, r.cycle + 5);
      for (final a in r.outputs) {
        expect(m.outBuf[a.id] ?? 0, greaterThan(0), reason: '$key makes ${a.id}');
      }
    }
  });

  test('the Sabatier reaction is a Mars recipe only', () {
    final d = catalog.machines['m.catalytic_reactor']!;
    final r = d.recipes.firstWhere((r) => r.key == 'rx.sabatier');
    expect(FactoryState(catalog, 'map.k1').recipeLocked(d, r), isTrue);
    expect(FactoryState(catalog, 'map.mars').recipeLocked(d, r), isFalse);
  });

  test('a farm grows what its field gives and stands only on a field', () {
    final f = FactoryState(catalog, 'map.k1')
      ..coins = 10000
      ..unlocks.addAll(['m.farm', 'land.k1', 'land.k4']);
    expect(f.canBuild('m.farm', 30, 40), BuildCheck.needsSoil);
    final beet = f.build('m.farm', 8, 43) as MachineEntity;
    final oil = f.build('m.farm', 16, 43) as MachineEntity;
    run(f, 60);
    expect(beet.outBuf['c12h22o11'] ?? 0, greaterThan(0));
    expect(oil.outBuf['c57h110o6'] ?? 0, greaterThan(0));
  });

  test('on Mars the pump melts ice into water and the collector takes CO2', () {
    final f = FactoryState(catalog, 'map.mars');
    expect(f.coins, content.factory.maps['map.mars']!.startCoins);
    final pump = f.build('m.pump', 0, 0) as MachineEntity;
    final air = f.build('m.air_collector', 10, 10) as MachineEntity;
    f.build('m.solar_panel', 20, 20);
    run(f, 20);
    expect(pump.outBuf.keys, ['h2o']);
    expect(air.outBuf.keys, ['co2']);
  });

  test('after the story, endless contracts come one after another (§5.10)', () {
    final f = storyDone();
    final k = f.openContracts().single;
    expect(k.kind, isNot('story'));
    expect(k.id, 'gen.map.k1.0.0');
    // The same factory always gets the same series.
    expect(jsonEncode(storyDone().openContracts().single.toJson()), jsonEncode(k.toJson()));
    for (final w in k.wants.keys) {
      expect(['h2', 'c18h35nao2', 'c3h8o3'], contains(w));
    }
    k.wants.forEach((s, n) => f.storage[s] = n.toDouble());
    final coins = f.coins;
    expect(f.deliver(k.id), isTrue);
    expect(f.coins, greaterThanOrEqualTo(coins + k.coins));
    final next = f.openContracts().single;
    expect(next.id, 'gen.map.k1.0.1');
    // A hundred contracts on, it still offers one and asks for more.
    for (var i = 0; i < 100; i++) {
      final c = f.openContracts().single;
      c.wants.forEach((s, n) => f.storage[s] = n.toDouble());
      expect(f.deliver(c.id), isTrue);
    }
    final late = f.openContracts().single;
    expect(late.wants.values.reduce((a, b) => a + b), greaterThan(k.wants.values.first));
  });

  test('a speed contract that runs out is replaced, nothing else is lost', () {
    final f = storyDone();
    // Find the first speed contract of the series.
    for (var i = 0; i < 200 && f.openContracts().single.kind != 'speed'; i++) {
      final c = f.openContracts().single;
      c.wants.forEach((s, n) => f.storage[s] = n.toDouble());
      f.deliver(c.id);
    }
    final k = f.openContracts().single;
    expect(k.kind, 'speed');
    final coins = f.coins;
    run(f, k.ticks! + 20);
    expect(f.openContracts().single.id, isNot(k.id));
    expect(f.endlessMissed, 1);
    expect(f.coins, coins);
  });

  test('story contracts of one map do not show up on another', () {
    final mars = FactoryState(catalog, 'map.mars');
    expect(mars.openContracts().map((k) => k.id), ['c.mars.voda', 'c.mars.kyslik']);
    final k1 = FactoryState(catalog, 'map.k1');
    expect(k1.openContracts().every((k) => k.map == null), isTrue);
  });

  test('Mars opens with the last contract of chapter 8; a New factory keeps the Portfolio', () {
    final w = FactoryWorld(catalog);
    expect(w.openMaps.map((m) => m.id), ['map.k1']);
    expect(w.enter('map.mars'), isFalse);
    final s = w.state;
    s.contractsDone.addAll(content.factory.contractsOf('map.k1').map((k) => k.id));
    s.unlocks.addAll(['map.mars', 'bp.rx.s_horeni']);
    s.delivered['nacl'] = 150;
    s.medals['nacl'] = {'bronze', 'silver'};
    expect(w.enter('map.mars'), isTrue);
    expect(w.state.unlocks, contains('bp.rx.s_horeni'));
    expect(w.enter('map.k1'), isTrue);

    expect(w.canRestart('map.k1'), isTrue);
    final again = w.newFactory('map.k1')!;
    expect(again.generation, 1);
    expect(again.contractsDone, isEmpty);
    expect(again.coins, content.factory.startCoins);
    expect(again.delivered['nacl'], 150);
    expect(again.medals['nacl'], contains('silver'));
    expect(again.unlocks, containsAll(['bp.rx.s_horeni', 'map.mars']));
    expect(w.isOpen('map.mars'), isTrue);
    final first = content.factory.contractsOf('map.k1').first;
    expect(again.coinsFor(first), (first.coins * (1 + restartBonus)).round());

    final back = FactoryWorld.fromJson(
      catalog,
      jsonDecode(jsonEncode(w.toJson())) as Map<String, Object?>,
    );
    expect(back.states.keys, unorderedEquals(['map.k1', 'map.mars']));
    expect(back.active, 'map.k1');
    expect(back.state.generation, 1);
    expect(back.delivered['nacl'], 150);
  });

  test('a save from before M6 (one map) loads into the world', () {
    final old = FactoryState(catalog, 'map.k1')..coins = 777;
    final w = FactoryWorld.fromJson(
      catalog,
      jsonDecode(jsonEncode(old.toJson())) as Map<String, Object?>,
    );
    expect(w.active, 'map.k1');
    expect(w.state.coins, 777);
  });
}
