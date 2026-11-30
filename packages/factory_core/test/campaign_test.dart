// Plays the Factory from the start through chapter 3 the way a player
// could (§14 M4 acceptance): only the start unlocks, coins from contracts,
// blueprints from real LAB discoveries in the chemistry engine. No debug
// unlocking anywhere.

import 'package:chem_content/io.dart';
import 'package:chem_core/chem_core.dart';
import 'package:factory_core/factory_core.dart';
import 'package:test/test.dart';

final content = loadContentDir('../chem_content/data');
final catalog = FactoryCatalog(content);

/// A target for a line: a machine's input, the warehouse or a chimney.
sealed class Target {}

class ToMachine extends Target {
  ToMachine(this.m);
  final MachineEntity m;
}

class ToWarehouse extends Target {}

class ToChimney extends Target {}

/// The end of a line at [cell], its last piece pointing [dir] (into a pipe).
class ToCell extends Target {
  ToCell(this.cell, this.dir);
  final Cell cell;
  final Dir dir;
}

class Play {
  Play() : f = FactoryState(catalog, 'map.k1');
  final FactoryState f;

  /// Entities of the current stage, demolished (full refund) when it is done.
  final List<int> stage = [];

  MachineEntity put(String def, int x, int y, {String? recipe, int rot = 0, bool keep = false}) {
    final check = f.canBuild(def, x, y, rot: rot);
    expect(check, BuildCheck.ok, reason: '$def at $x,$y (coins ${f.coins})');
    final m = f.build(def, x, y, rot: rot) as MachineEntity;
    if (!keep) stage.add(m.id);
    if (recipe != null) {
      final d = catalog.machines[def]!;
      final i = d.recipes.indexWhere((r) => r.key == recipe);
      expect(i, isNonNegative, reason: '$def has $recipe');
      f.setRecipe(m.id, i);
      expect(m.recipe, i, reason: '$recipe is not locked');
    }
    return m;
  }

  Port _out(MachineEntity m, String s) =>
      f.portsOf(m).firstWhere((p) => !p.input && f.portSubstance(m, p) == s);

  /// Lays a belt or pipe from [from]'s output of [s] (or the warehouse
  /// dispenser when [from] is null) to [to], around everything built.
  void link(MachineEntity? from, String s, Target to, {bool Function(Cell)? avoid}) {
    final Cell start;
    if (from == null) {
      f.warehouse.dispense = s;
      start = stepCell(f.warehouse.outPortCell, Dir.s);
    } else {
      start = _out(from, s).outside;
    }
    route(start, s, to, avoid: avoid);
  }

  /// Lays a part by hand (a splitter, a short piece of pipe).
  Entity part(String def, int x, int y, Dir dir) {
    final e = f.build(def, x, y, dir: dir);
    expect(e, isNotNull, reason: '$def at $x,$y');
    stage.add(e!.id);
    return e;
  }

  void route(Cell start, String s, Target to, {bool Function(Cell)? avoid}) {
    if (to is ToChimney) {
      final c = f.build('m.chimney', start.$1, start.$2);
      expect(c, isNotNull, reason: 'chimney at $start');
      stage.add(c!.id);
      return;
    }
    // Goals: cell → direction of the last piece.
    final goals = <Cell, Dir>{};
    final w = f.warehouse;
    if (to is ToMachine) {
      final p = f.portsOf(to.m).firstWhere((p) => p.input && f.portSubstance(to.m, p) == s);
      goals[p.outside] = p.side.opposite;
    } else if (to is ToCell) {
      goals[to.cell] = to.dir;
    } else {
      for (var i = 0; i < 3; i++) {
        goals[(w.x - 1, w.y + i)] = Dir.e;
        goals[(w.x + 3, w.y + i)] = Dir.w;
        goals[(w.x + i, w.y - 1)] = Dir.s;
        if (i != 1) goals[(w.x + i, w.y + 3)] = Dir.n;
      }
    }
    final def = catalog.isSolid(s) ? 'p.belt' : 'p.pipe';
    // Cells around the warehouse are kept for lines that end there.
    bool ring(Cell c) => c.$1 >= w.x - 1 && c.$1 <= w.x + 3 && c.$2 >= w.y - 1 && c.$2 <= w.y + 3;
    // Cells in front of machine ports are kept for their own lines.
    final ports = <Cell>{
      for (final m in f.entities.whereType<MachineEntity>())
        for (final q in f.portsOf(m))
          if (f.portSubstance(m, q) != null) q.outside,
      stepCell(w.outPortCell, Dir.s),
    };
    bool free(Cell c) =>
        f.inMap(c) &&
        (c == start || goals.containsKey(c) || !ports.contains(c)) &&
        c.$1 < f.buildWidth &&
        f.at(c) == null &&
        !'~#'.contains(f.tile(c)) &&
        (c == start || goals.containsKey(c) || !ring(c)) &&
        (c == start || avoid == null || !avoid(c));
    expect(free(start), isTrue, reason: 'line for $s starts on a free cell $start');
    // Dijkstra: straight lines, away from machine sides (ports stay open).
    bool nearMachine(Cell c) => Dir.values.any((d) {
      final e = f.at(stepCell(c, d));
      return e is MachineEntity || e is Storage;
    });
    final best = <(Cell, Dir?), int>{(start, null): 0};
    final prev = <(Cell, Dir?), (Cell, Dir?)?>{(start, null): null};
    // Bucket queue: costs are small integers.
    final buckets = <List<(Cell, Dir?)>>[
      [(start, null)],
    ];
    (Cell, Dir?)? endKey;
    for (var cost = 0; cost < buckets.length && endKey == null; cost++) {
      for (var bi = 0; bi < buckets[cost].length; bi++) {
        final (c, din) = buckets[cost][bi];
        if (cost > (best[(c, din)] ?? 1 << 30)) continue;
        if (goals.containsKey(c)) {
          endKey = (c, din);
          break;
        }
        for (final d in Dir.values) {
          final n = stepCell(c, d);
          if (!free(n)) continue;
          final k = (n, d);
          final nearPort = Dir.values.any((e) => ports.contains(stepCell(n, e)));
          final step =
              1 + (din != null && din != d ? 3 : 0) + (nearMachine(n) ? 2 : 0) + (nearPort ? 6 : 0);
          if (cost + step < (best[k] ?? 1 << 30)) {
            best[k] = cost + step;
            prev[k] = (c, din);
            while (buckets.length <= cost + step) {
              buckets.add([]);
            }
            buckets[cost + step].add(k);
          }
        }
      }
    }
    expect(endKey, isNotNull, reason: 'no route for $s from $start\n${dump()}');
    final path = <Cell>[];
    for (var k = endKey; k != null; k = prev[k]) {
      path.insert(0, k.$1);
    }
    for (var i = 0; i < path.length; i++) {
      final c = path[i];
      final dir = i + 1 < path.length ? _dir(c, path[i + 1]) : goals[c]!;
      final e = f.build(def, c.$1, c.$2, dir: dir);
      expect(e, isNotNull, reason: '$def at $c (coins ${f.coins})');
      stage.add(e!.id);
    }
  }

  String dump() => [
    for (var y = 0; y < f.map.height; y++)
      [
        for (var x = 0; x < f.map.width; x++)
          switch (f.at((x, y))) {
            null => f.tile((x, y)),
            Belt(:final dir) || Pipe(:final dir) => const ['^', '>', 'v', '<'][dir.index],
            Storage() => 'W',
            final e => e.def.substring(2, 3).toUpperCase(),
          },
      ].join(),
  ].join('\n');

  Dir _dir(Cell a, Cell b) =>
      Dir.values.firstWhere((d) => stepCell(a, d) == b, orElse: () => throw StateError('$a $b'));

  /// Runs until the next open contract can be delivered, then delivers it.
  int deliverNext({int maxTicks = 60000}) {
    final k = f.openContracts().first;
    var t = 0;
    while (!f.canDeliver(k) && t < maxTicks) {
      f.step();
      t++;
    }
    final have = {for (final s in k.wants.keys) s: f.storage[s]?.toStringAsFixed(1)};
    final machines = [
      for (final m in f.entities.whereType<MachineEntity>())
        '${m.def}@${m.x},${m.y} ${m.status.name} in ${m.inBuf} out ${m.outBuf}',
    ].join('\n');
    expect(
      f.deliver(k.id),
      isTrue,
      reason:
          '${k.id} after $t ticks, warehouse $have, energy ${f.energyFactor}\n$machines\n${dump()}',
    );
    return t;
  }

  void clearStage() {
    for (final id in stage.reversed) {
      f.demolish(id);
    }
    stage.clear();
    f.warehouse.dispense = null;
  }

  /// A pump and an evaporator on the coast; returns the evaporator.
  MachineEntity saltWorks(int y) {
    final px = f.map.rows[y].lastIndexOf('~');
    final pump = put('m.pump', px, y);
    final evap = put('m.evaporator', px + 2, y);
    link(pump, 'mat.morska_voda', ToMachine(evap));
    return evap;
  }

  MachineEntity air(int x, int y) {
    final col = put('m.air_collector', x, y);
    final sep = put('m.air_separator', x + 3, y);
    link(col, 'mat.vzduch', ToMachine(sep));
    return sep;
  }
}

/// Runs a LAB vessel in the chemistry engine and returns what was discovered.
Set<String> lab(
  List<(String, double)> bottles,
  LabEnv env, {
  double ml = 30,
  double seconds = 60,
  Set<String>? shelf,
}) {
  final engine = ReactionEngine(content.chemData);
  final v = Vessel(capacityMl: ml);
  final found = <String>{};
  for (final (b, n) in bottles) {
    final r = content.reagents[b]!;
    if (shelf != null) expect(shelf, contains(b), reason: '$b is on the shelf');
    v.addReagent(r, n);
  }
  for (var t = 0.0; t < seconds; t += 0.1) {
    for (final e in engine.step(v, 0.1, env)) {
      if (e is Discovered) found.add(e.rx);
    }
  }
  return found;
}

/// Bottles on the LAB shelf for a Factory state (§5.8).
Set<String> shelf(FactoryState f) => {
  for (final b in content.reagents.values)
    if (!b.later || (b.storage != null && f.samples.contains(b.storage))) b.id,
};

void main() {
  test('chapters 1 to 3 play through without debug unlocking, in the free game', () {
    final p = Play();
    // A clean install that has bought nothing (§13, M7 acceptance).
    final f = p.f..chapterLimit = 3;
    final ticks = <String, int>{};

    void done(String id, int t) {
      ticks[id] = t;
      p.clearStage();
    }

    p.put('m.solar_panel', 6, 0, keep: true);
    p.put('m.solar_panel', 8, 0, keep: true);

    // 1–2: salt, then water.
    final evap = p.saltWorks(10);
    p.link(evap, 'nacl', ToWarehouse());
    p.link(evap, 'h2o', ToWarehouse());
    ticks['c.k1.sul'] = p.deliverNext();
    ticks['c.k1.voda'] = p.deliverNext();
    p.clearStage();

    // 3–4: oxygen, then nitrogen.
    var sep = p.air(5, 5);
    p.link(sep, 'o2', ToWarehouse());
    p.link(sep, 'n2', ToWarehouse());
    ticks['c.k1.kyslik'] = p.deliverNext();
    ticks['c.k1.dusik'] = p.deliverNext();
    p.clearStage();

    // 5: hydrogen from water (electrolysis).
    p.put('m.solar_panel', 10, 0, keep: true);
    final ev = p.saltWorks(10);
    final el = p.put('m.electrolyzer', 14, 6, recipe: 'rx.elektrolyza_vody');
    p.link(ev, 'h2o', ToMachine(el));
    p.link(el, 'o2', ToChimney());
    p.link(el, 'h2', ToWarehouse());
    p.link(ev, 'nacl', ToWarehouse());
    done('c.k2.balon', p.deliverNext());
    expect(f.unlocks, containsAll(['m.furnace', 'dep.uhli']));

    // 6: carbon dioxide from burning coal.
    var drill = p.put('m.drill', 20, 5);
    var furnace = p.put('m.furnace', 16, 7, recipe: 'rx.c_horeni');
    p.link(drill, 'c', ToMachine(furnace));
    sep = p.air(5, 5);
    p.link(sep, 'o2', ToMachine(furnace));
    p.link(sep, 'n2', ToChimney());
    p.link(furnace, 'co2', ToWarehouse());
    done('c.k2.limonada', p.deliverNext());

    // 7: quicklime.
    drill = p.put('m.drill', 17, 22);
    furnace = p.put('m.furnace', 17, 18, recipe: 'rx.paleni_vapna');
    p.link(drill, 'caco3', ToMachine(furnace));
    p.link(furnace, 'cao', ToWarehouse());
    p.link(furnace, 'co2', ToWarehouse());
    final limeKiln = [...p.stage];
    p.stage.clear();
    done('c.k2.vapno', p.deliverNext());

    // 8: slaked lime (the kiln keeps running).
    final ev8 = p.saltWorks(19);
    p.link(ev8, 'nacl', ToWarehouse());
    final mix = p.put('m.stirred_reactor', 12, 21, recipe: 'rx.haseni_vapna');
    p.link(null, 'cao', ToMachine(mix));
    p.link(ev8, 'h2o', ToMachine(mix));
    p.link(mix, 'ca_oh_2', ToWarehouse());
    done('c.k2.hasene', p.deliverNext());
    p.stage.addAll(limeKiln);
    p.clearStage();

    // 9–10: lots of oxygen and carbon dioxide.
    for (final x in [14, 16, 18]) {
      p.put('m.solar_panel', x, 0, keep: true);
    }
    final o2a = p.air(5, 5);
    p.link(o2a, 'o2', ToWarehouse());
    p.link(o2a, 'n2', ToChimney());
    done('c.k2.nemocnice', p.deliverNext());
    expect(f.buildWidth, 32);
    drill = p.put('m.drill', 20, 5);
    furnace = p.put('m.furnace', 16, 7, recipe: 'rx.c_horeni');
    p.link(drill, 'c', ToMachine(furnace));
    sep = p.air(5, 5);
    p.link(sep, 'o2', ToMachine(furnace));
    p.link(sep, 'n2', ToChimney());
    p.link(furnace, 'co2', ToWarehouse());
    done('c.k2.hasici', p.deliverNext());
    expect(f.unlocks, containsAll(['chapter.3', 'dep.sira']));

    // The furnace recipe for sulphur is a blueprint from the LAB: burn
    // sulphur in a crucible in the fume hood.
    final s = f.catalog.machines['m.furnace']!.recipes.firstWhere((r) => r.key == 'rx.s_horeni');
    expect(f.recipeLocked(catalog.machines['m.furnace']!, s), isTrue);
    final burnt = lab([('bottle.s', 1)], const LabEnv(inFlame: true, inHood: true), ml: 20);
    expect(burnt, contains('rx.s_horeni'));
    f.unlocks.add(FactoryState.blueprintUnlock('rx.s_horeni'));

    // 11: sulphur dioxide.
    MachineEntity sulphurBurner() {
      final d = p.put('m.drill', 26, 3);
      final b = p.put('m.furnace', 22, 4, recipe: 'rx.s_horeni');
      p.link(d, 's', ToMachine(b));
      final a = p.air(14, 3);
      p.link(a, 'o2', ToMachine(b));
      p.link(a, 'n2', ToChimney());
      return b;
    }

    var sb = sulphurBurner();
    p.link(sb, 'so2', ToWarehouse());
    done('c.k3.vinar', p.deliverNext());

    // 12: sulphuric acid (contact process with the V2O5 catalyst).
    sb = sulphurBurner();
    final cat = p.put('m.catalytic_reactor', 22, 9, recipe: 'rx.kontakt');
    expect(f.setCatalyst(cat.id, 'v2o5'), isTrue);
    p.link(sb, 'so2', ToMachine(cat));
    final o2b = p.air(14, 7);
    p.link(o2b, 'o2', ToMachine(cat));
    p.link(o2b, 'n2', ToChimney());
    final abs = p.put('m.absorber', 27, 11, recipe: 'rx.absorpce_so3');
    p.link(cat, 'so3', ToMachine(abs));
    final ev12 = p.saltWorks(19);
    p.link(ev12, 'nacl', ToWarehouse());
    p.link(ev12, 'h2o', ToMachine(abs));
    p.link(abs, 'h2so4', ToWarehouse());
    final acidPlant = [...p.stage];
    p.stage.clear();
    done('c.k3.akumulatory', p.deliverNext());
    expect(f.samples, contains('h2so4'));

    // 13: gypsum from the scrubber (desulphurisation).
    // Some acid in stock for the blue vitriol later.
    for (var t = 0; t < 60000 && (f.storage['h2so4'] ?? 0) < 40; t++) {
      f.step();
    }
    p.stage.addAll(acidPlant);
    p.clearStage();
    final scr = p.put('m.scrubber', 24, 22, recipe: 'rx.odsireni');
    p.link(scr, 'co2', ToChimney());
    p.link(scr, 'caso4_2h2o', ToWarehouse());
    drill = p.put('m.drill', 17, 22);
    p.link(drill, 'caco3', ToMachine(scr));
    final ev13 = p.saltWorks(19);
    p.link(ev13, 'nacl', ToWarehouse());
    p.link(ev13, 'h2o', ToMachine(scr));
    sb = sulphurBurner();
    p.link(sb, 'so2', ToMachine(scr));
    final o2c = p.air(14, 7);
    p.link(o2c, 'o2', ToMachine(scr));
    p.link(o2c, 'n2', ToChimney());
    done('c.k3.sadra', p.deliverNext());

    // 14–15: brine electrolysis: sodium hydroxide, then chlorine.
    final ev14 = p.saltWorks(10);
    final brine = p.put('m.electrolyzer', 11, 10, recipe: 'rx.elektrolyza_solanky');
    p.link(ev14, 'nacl', ToMachine(brine));
    p.link(null, 'h2o', ToMachine(brine));
    p.link(ev14, 'h2o', ToWarehouse()); // nine times more water than salt
    p.link(brine, 'naoh', ToWarehouse());
    p.link(brine, 'cl2', ToWarehouse());
    p.link(brine, 'h2', ToWarehouse());
    ticks['c.k3.mydlo'] = p.deliverNext();
    done('c.k3.bazen', p.deliverNext());

    // 16: hydrogen chloride burnt from hydrogen and chlorine.
    final ev16 = p.saltWorks(10);
    // Brine electrolysis takes one water per salt; the evaporator gives
    // nine. A splitter sends the extra water to the warehouse.
    final br = p.put('m.electrolyzer', 11, 10, recipe: 'rx.elektrolyza_solanky');
    final hclBurner = p.put('m.furnace', 15, 11, recipe: 'rx.synteza_hcl');
    p.link(ev16, 'nacl', ToMachine(br));
    p.part('p.splitter', 8, 11, Dir.e);
    p.part('p.pipe', 9, 11, Dir.e);
    p.part('p.pipe', 10, 11, Dir.e);
    p.route((8, 12), 'h2o', ToWarehouse());
    p.link(br, 'naoh', ToChimney()); // enough lye from contract 14
    p.link(br, 'h2', ToWarehouse());
    p.link(br, 'cl2', ToMachine(hclBurner));
    p.link(hclBurner, 'hcl', ToWarehouse());
    p.link(null, 'h2', ToMachine(hclBurner)); // hydrogen from the warehouse
    done('c.k3.rez', p.deliverNext());

    // 17: blue vitriol. Its reactor recipe is a blueprint from the LAB,
    // where sulphuric acid now stands on the shelf thanks to the warehouse.
    final bottles = shelf(f);
    expect(bottles, contains('bottle.h2so4_zr'));
    final engine = ReactionEngine(content.chemData);
    final tube = Vessel(capacityMl: 30)..addReagent(content.reagents['bottle.malachit']!, 1);
    final seen = <String>{};
    void heat(double s) {
      for (var t = 0.0; t < s; t += 0.1) {
        for (final e in engine.step(tube, 0.1, const LabEnv(burnerLevel: 2))) {
          if (e is Discovered) seen.add(e.rx);
        }
      }
    }

    heat(60);
    tube.addReagent(content.reagents['bottle.h2so4_zr']!, 1);
    heat(60);
    expect(seen, containsAll(['rx.malachit_rozklad', 'rx.skalice_vyroba']));
    f.unlocks.add(FactoryState.blueprintUnlock('rx.skalice_vyroba'));

    // Reactor and crystalliser face west (turned twice): copper oxide
    // comes from the east, water from the coast in the west. The reactor's
    // own water goes to the warehouse, or it would block the crystalliser.
    final md = p.put('m.drill', 27, 25, rot: 2);
    final roast = p.put('m.furnace', 24, 25, recipe: 'rx.malachit_rozklad', rot: 2);
    final vit = p.put('m.stirred_reactor', 20, 22, recipe: 'rx.skalice_vyroba', rot: 2);
    final cry = p.put('m.crystallizer', 14, 22, recipe: 'rx.skalice_dehydratace:reverse', rot: 2);
    final ev17 = p.saltWorks(19);
    p.link(md, 'cu2co3_oh_2', ToMachine(roast));
    p.link(vit, 'cuso4', ToMachine(cry));
    p.link(cry, 'cuso4_5h2o', ToWarehouse());
    p.link(vit, 'h2o', ToChimney()); // water is harmless
    p.link(ev17, 'nacl', ToWarehouse());
    p.link(ev17, 'h2o', ToMachine(cry));
    p.link(roast, 'cuo', ToMachine(vit));
    // The acid goes round the south, not round the warehouse.
    p.link(null, 'h2so4', ToMachine(vit), avoid: (c) => c.$2 < 18);
    p.link(roast, 'co2', ToChimney());
    p.link(roast, 'h2o', ToChimney());
    done('c.k3.skalice', p.deliverNext());

    final k3 = [
      for (final k in content.factory.contractsOf(f.mapId))
        if (k.chapter <= 3) k.id,
    ];
    expect(f.contractsDone, k3);
    expect(f.unlocks, contains('chapter.4'));
    // The story goes on in the full game; buying it opens chapter 4.
    expect(f.openContracts(), isEmpty);
    expect(f.waitsForFullGame, isTrue);
    f.chapterLimit = null;
    expect(f.openContracts().first.chapter, 4);
    // ignore: avoid_print
    print('ticks per contract: $ticks, coins ${f.coins}, eco ${f.ecoScore}');
  });
}
