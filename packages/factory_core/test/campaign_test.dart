// Plays the Factory from the start to the last contract of chapter 8 and
// then Mars, the way a player could (§14 M4 acceptance): only the start
// unlocks, coins from contracts, blueprints from real LAB discoveries in the
// chemistry engine. No debug unlocking anywhere.

import 'package:chem_core/chem_core.dart';
import 'package:factory_core/factory_core.dart';
import 'package:test/test.dart';

import 'play.dart';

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

/// Chapters 1 to 3, by hand-made layouts, in the free game.
void playFreeChapters(Play p) {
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
}

/// Delivers the next contract, which must be [id].
void deliver(Play p, String id, Map<String, int> ticks) {
  expect(p.f.openContracts().first.id, id);
  ticks[id] = p.deliverNext();
}

/// Chapters 4 to 8, after [playFreeChapters]. Goods needed later are made
/// ahead: each stage takes at most one thing from the warehouse, plus one
/// through a tank.
void playFullChapters(Play p) {
  final f = p.f;
  final ticks = <String, int>{};
  void done(String id) => deliver(p, id, ticks);
  for (var x = 20; x < 40; x += 2) {
    p.put('m.solar_panel', x, 0, keep: true);
  }

  // Salt and water for soda, lye, hydrogen and sugar.
  p.plan('salt', () {
    for (final ev in [p.coastSaltWorks(), p.coastSaltWorks()]) {
      p.link(ev, 'nacl', ToWarehouse());
      p.link(ev, 'h2o', ToWarehouse());
    }
  });
  p.stock('nacl', 262);
  p.stock('h2o', 900);

  // 18: iron from the blast furnace.
  p.plan('c.k4.zelezo', () {
    final ore = p.source('fe2o3'), coal = p.source('c');
    final bf = p.machine('m.blast_furnace', recipe: 'rx.vysoka_pec_souhrn');
    p.link(bf, 'co2', ToChimney());
    p.link(ore, 'fe2o3', ToMachine(bf));
    p.link(coal, 'c', ToMachine(bf));
    p.link(bf, 'fe', ToWarehouse());
  });
  done('c.k4.zelezo');

  // 19: copper from roasted malachite.
  p.plan('c.k4.med', () {
    final ore = p.source('cu2co3_oh_2'), coal = p.source('c');
    final roast = p.machine('m.furnace', recipe: 'rx.malachit_rozklad');
    final smelt = p.machine('m.furnace', recipe: 'rx.med_redukce');
    p.link(roast, 'co2', ToChimney());
    p.link(roast, 'h2o', ToChimney());
    p.link(smelt, 'co2', ToChimney());
    p.link(ore, 'cu2co3_oh_2', ToMachine(roast));
    p.link(roast, 'cuo', ToMachine(smelt));
    p.link(coal, 'c', ToMachine(smelt));
    p.link(smelt, 'cu', ToWarehouse());
  });
  done('c.k4.med');

  // 20: aluminium from molten bauxite.
  p.plan('c.k4.hlinik', () {
    final ore = p.source('al2o3'), coal = p.source('c');
    final el = p.machine('m.electrolyzer', recipe: 'rx.hlinik');
    p.link(el, 'co2', ToChimney());
    p.link(ore, 'al2o3', ToMachine(el));
    p.link(coal, 'c', ToMachine(el));
    p.link(el, 'al', ToWarehouse());
  });
  done('c.k4.hlinik');

  // 21: soda; 64 more for the glass.
  p.plan('c.k5.soda', () {
    final lime = p.source('caco3');
    final tower = p.machine('m.solvay_tower', recipe: 'rx.solvay_souhrn');
    p.link(tower, 'cacl2', ToChimney());
    p.link(lime, 'caco3', ToMachine(tower));
    p.link(null, 'nacl', ToMachine(tower), dose: 212);
    p.link(tower, 'na2co3', ToWarehouse());
  });
  done('c.k5.soda');
  p.stock('na2co3', 64);

  // 22: glass; 41 more for the laboratory glass.
  p.plan('c.k5.sklo', () {
    final sand = p.source('sio2'), lime = p.source('caco3');
    final works = p.machine('m.glassworks', recipe: 'rx.sklo');
    p.link(works, 'co2', ToChimney());
    p.link(sand, 'sio2', ToMachine(works));
    p.link(lime, 'caco3', ToMachine(works));
    p.link(null, 'na2co3', ToMachine(works), dose: 64);
    p.link(works, 'na2o_cao_6sio2', ToWarehouse());
  });
  done('c.k5.sklo');
  p.stock('na2o_cao_6sio2', 41);

  // 23: laboratory glass.
  p.plan('c.k5.labsklo', () {
    final works = p.machine('m.glassworks', recipe: 'pr.laboratorni_sklo');
    p.link(null, 'na2o_cao_6sio2', ToMachine(works), dose: 41);
    p.link(works, 'mat.lab_sklo', ToWarehouse());
  });
  done('c.k5.labsklo');

  // 24: hydrogen from natural gas; 440 more for all the ammonia.
  p.plan('c.k6.vodik', () {
    final gas = p.source('ch4');
    final ref = p.machine('m.catalytic_reactor', recipe: 'rx.reforming', catalyst: 'ni');
    p.link(ref, 'co', ToChimney());
    p.link(gas, 'ch4', ToMachine(ref));
    p.link(null, 'h2o', ToMachine(ref), dose: 200);
    p.link(ref, 'h2', ToWarehouse());
  });
  done('c.k6.vodik');
  p.stock('h2', 440);

  // 25: ammonia; 206 more for nitric acid, ammonium sulphate and urea.
  p.plan('c.k6.cpavek', () {
    final sep = p.airSomewhere(vent: 'o2');
    final haber = p.machine('m.catalytic_reactor', recipe: 'rx.haber', catalyst: 'fe');
    p.link(sep, 'n2', ToMachine(haber));
    p.link(null, 'h2', ToMachine(haber), dose: 420);
    p.link(haber, 'nh3', ToWarehouse());
  });
  done('c.k6.cpavek');
  p.stock('nh3', 206);

  // 26: nitric acid.
  p.plan('c.k6.dusicna', () {
    final sep = p.airSomewhere(vent: 'n2');
    final cat = p.machine('m.catalytic_reactor', recipe: 'rx.ostwald', catalyst: 'pt');
    p.link(cat, 'h2o', ToChimney());
    p.link(sep, 'o2', ToMachine(cat));
    p.link(null, 'nh3', ToMachine(cat), dose: 33);
    p.link(cat, 'hno3', ToWarehouse());
  });
  done('c.k6.dusicna');

  // 27: sulphuric acid step by step, then ammonium sulphate.
  p.plan('so2', () {
    final sulphur = p.source('s');
    final sep = p.airSomewhere(vent: 'n2');
    final burner = p.machine('m.furnace', recipe: 'rx.s_horeni');
    p.link(sulphur, 's', ToMachine(burner));
    p.link(sep, 'o2', ToMachine(burner));
    p.link(burner, 'so2', ToWarehouse());
  });
  p.stock('so2', 52);
  p.plan('so3', () {
    final sep = p.airSomewhere(vent: 'n2');
    final cat = p.machine('m.catalytic_reactor', recipe: 'rx.kontakt', catalyst: 'v2o5');
    p.link(sep, 'o2', ToMachine(cat));
    p.link(null, 'so2', ToMachine(cat), dose: 51);
    p.link(cat, 'so3', ToWarehouse());
  });
  p.stock('so3', 48);
  p.plan('h2so4', () {
    final ev = p.coastSaltWorks();
    final abs = p.machine('m.absorber', recipe: 'rx.absorpce_so3');
    p.link(ev, 'nacl', ToWarehouse());
    p.link(ev, 'h2o', ToMachine(abs));
    p.link(null, 'so3', ToMachine(abs), dose: 47);
    p.link(abs, 'h2so4', ToWarehouse());
  });
  p.stock('h2so4', 44);
  late MachineEntity reactor;
  p.plan('c.k6.siran', () {
    reactor = p.machine('m.stirred_reactor', recipe: 'rx.siran_amonny');
    p.link(reactor, 'nh4_2so4', ToWarehouse());
    p.tankFor(reactor, 'h2so4', second: 'nh3');
  });
  p.fillTank(reactor, 'h2so4', 42, second: 'nh3', dose: 84);
  done('c.k6.siran');

  // 28: urea, with carbon dioxide from a lime kiln.
  p.plan('c.k6.mocovina', () {
    final lime = p.source('caco3');
    final kiln = p.machine('m.furnace', recipe: 'rx.paleni_vapna');
    final cat = p.machine('m.catalytic_reactor', recipe: 'rx.mocovina');
    p.link(kiln, 'cao', ToChimney());
    p.link(cat, 'h2o', ToChimney());
    p.link(lime, 'caco3', ToMachine(kiln));
    p.link(kiln, 'co2', ToMachine(cat));
    p.link(null, 'nh3', ToMachine(cat), dose: 84);
    p.link(cat, 'co_nh2_2', ToWarehouse());
  });
  done('c.k6.mocovina');

  // 29: sugar from the field.
  p.plan('c.k7.cukr', () {
    p.link(p.source('c12h22o11'), 'c12h22o11', ToWarehouse());
  });
  done('c.k7.cukr');

  // 30: alcohol; 112 more for vinegar and the fruit scent.
  p.plan('c.k7.lih', () {
    final beet = p.source('c12h22o11');
    final split = p.machine('m.stirred_reactor', recipe: 'rx.hydrolyza_sacharozy');
    final yeast = p.machine('m.fermentor', recipe: 'rx.kvaseni', catalyst: 'mat.drozdi');
    p.link(yeast, 'co2', ToChimney());
    p.link(beet, 'c12h22o11', ToMachine(split));
    p.link(split, 'c6h12o6', ToMachine(yeast));
    p.link(null, 'h2o', ToMachine(split), dose: 60);
    p.link(yeast, 'c2h5oh', ToWarehouse());
  });
  done('c.k7.lih');
  p.stock('c2h5oh', 112);

  // 31: vinegar; 34 more for the scent.
  p.plan('c.k7.ocet', () {
    final sep = p.airSomewhere(vent: 'n2');
    final vat = p.machine('m.fermentor', recipe: 'rx.ocet_vyroba', catalyst: 'mat.octove_bakterie');
    p.link(vat, 'h2o', ToChimney());
    p.link(sep, 'o2', ToMachine(vat));
    p.link(null, 'c2h5oh', ToMachine(vat), dose: 77);
    p.link(vat, 'ch3cooh', ToWarehouse());
  });
  done('c.k7.ocet');
  p.stock('ch3cooh', 34);

  // 32: the fruit scent from vinegar and alcohol.
  p.plan('c.k7.vune', () {
    reactor = p.machine('m.stirred_reactor', recipe: 'rx.esterifikace', catalyst: 'h2so4');
    p.link(reactor, 'h2o', ToChimney());
    p.link(reactor, 'ch3cooc2h5', ToWarehouse());
    p.tankFor(reactor, 'ch3cooh', second: 'c2h5oh');
  });
  p.fillTank(reactor, 'ch3cooh', 33, second: 'c2h5oh', dose: 33);
  done('c.k7.vune');

  // 33: lye from brine, then soap from fat.
  p.plan('naoh', () {
    final ev = p.coastSaltWorks();
    final brine = p.machine('m.electrolyzer', recipe: 'rx.elektrolyza_solanky');
    p.link(brine, 'cl2', ToChimney());
    p.link(brine, 'h2', ToChimney());
    p.link(ev, 'nacl', ToWarehouse());
    p.link(ev, 'h2o', ToMachine(brine));
    p.link(null, 'nacl', ToMachine(brine));
    p.link(brine, 'naoh', ToWarehouse());
  });
  p.stock('naoh', 38);
  p.plan('c.k7.mydlo', () {
    final field = p.source('c57h110o6');
    final kettle = p.machine('m.stirred_reactor', recipe: 'rx.zmydelneni');
    p.link(field, 'c57h110o6', ToMachine(kettle));
    p.link(null, 'naoh', ToMachine(kettle), dose: 37);
    p.link(kettle, 'c3h8o3', ToWarehouse());
    p.link(kettle, 'c18h35nao2', ToWarehouse());
  });
  done('c.k7.mydlo');

  // 34–35: petrol and asphalt from crude oil; 98 more petrol for ethene.
  p.plan('c.k8.benzin', () {
    final oil = p.source('mat.ropa');
    final column = p.machine('m.distillation_column', recipe: 'pr.destilace_ropy');
    p.link(column, 'mat.rafinerni_plyn', ToChimney());
    p.link(column, 'mat.nafta', ToChimney());
    p.link(oil, 'mat.ropa', ToMachine(column));
    p.link(column, 'mat.benzin', ToWarehouse());
    p.link(column, 'mat.asfalt', ToWarehouse());
  });
  done('c.k8.benzin');
  done('c.k8.asfalt');
  p.stock('mat.benzin', 98);

  // 36: ethene; 111 more for the plastic.
  p.plan('c.k8.ethen', () {
    final cracker = p.machine('m.catalytic_reactor', recipe: 'pr.krakovani');
    p.link(null, 'mat.benzin', ToMachine(cracker), dose: 97);
    p.link(cracker, 'c2h4', ToWarehouse());
  });
  done('c.k8.ethen');
  p.stock('c2h4', 111);

  // 37: polyethylene.
  p.plan('c.k8.polyethylen', () {
    final poly = p.machine('m.polymerization_reactor', recipe: 'pr.polymerace');
    p.link(null, 'c2h4', ToMachine(poly), dose: 110);
    p.link(poly, 'mat.polyethylen', ToWarehouse());
  });
  done('c.k8.polyethylen');

  // 38: PET from the dump.
  p.plan('c.k8.recyklace', () {
    final dump = p.source('mat.plastovy_odpad');
    final recycler = p.machine('m.recycler', recipe: 'pr.recyklace');
    p.link(dump, 'mat.plastovy_odpad', ToMachine(recycler));
    p.link(recycler, 'mat.polyethylen', ToWarehouse());
    p.link(recycler, 'mat.pet', ToWarehouse());
  });
  done('c.k8.recyklace');
  p.clearStage();
  // ignore: avoid_print
  print('ticks per contract: $ticks, layouts tried: ${p.tries}, coins ${f.coins}');
}

/// The story of Mars, on its own map with its own coins.
void playMars(Play p) {
  final ticks = <String, int>{};
  void done(String id) => deliver(p, id, ticks);
  for (var x = 16; x < 32; x += 2) {
    p.put('m.solar_panel', x, 0, keep: true);
  }

  // Water from the ice.
  p.plan('c.mars.voda', () => p.link(p.pump(), 'h2o', ToWarehouse()));
  done('c.mars.voda');

  // Oxygen for the crew; the hydrogen and more oxygen for the fuel.
  p.plan('c.mars.kyslik', () {
    final ice = p.pump();
    final el = p.machine('m.electrolyzer', recipe: 'rx.elektrolyza_vody');
    p.link(ice, 'h2o', ToMachine(el));
    p.link(el, 'h2', ToWarehouse());
    p.link(el, 'o2', ToWarehouse());
  });
  done('c.mars.kyslik');
  p.stock('h2', 690);
  p.stock('o2', 201);

  // Methane from the air (Sabatier); its water covers the night.
  p.plan('c.mars.methan', () {
    final air = p.machine('m.air_collector');
    final cat = p.machine('m.catalytic_reactor', recipe: 'rx.sabatier', catalyst: 'ni');
    p.link(air, 'co2', ToMachine(cat));
    p.link(null, 'h2', ToMachine(cat), dose: 680);
    p.link(cat, 'ch4', ToWarehouse());
    p.link(cat, 'h2o', ToWarehouse());
  });
  done('c.mars.methan');
  done('c.mars.noc');
  done('c.mars.palivo');
  p.clearStage();
  // ignore: avoid_print
  print('ticks per contract: $ticks, layouts tried: ${p.tries}, coins ${p.f.coins}');
}

void main() {
  test(
    'chapters 1 to 3 play through without debug unlocking, in the free game',
    () => playFreeChapters(Play()),
  );

  test('chapters 4 to 8 and Mars play through to the last contract', () {
    final world = FactoryWorld(catalog);
    final p = Play(state: world.state);
    playFreeChapters(p);
    playFullChapters(p);
    List<String> story(String map) => [for (final k in content.factory.contractsOf(map)) k.id];
    expect(p.f.contractsDone, story('map.k1'));
    expect(p.f.storyDone, isTrue);
    expect(p.f.openContracts().single.kind, isNot('story'));

    expect(world.enter('map.mars'), isTrue, reason: 'the last contract opens Mars');
    final mars = Play(state: world.state);
    playMars(mars);
    expect(mars.f.contractsDone, story('map.mars'));
    expect(mars.f.storyDone, isTrue);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
