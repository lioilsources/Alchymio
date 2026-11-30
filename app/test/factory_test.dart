import 'dart:convert';

import 'package:chemomat/app_state.dart';
import 'package:chemomat/factory/factory_controller.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/progress.dart';
import 'package:factory_core/factory_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content;

/// Builds like a child: pick a piece in the toolbar, tap or drag on the map.
void lay(FactoryController c, String def, List<(int, int)> cells) {
  if (c.selected != def) c.pick(def);
  expect(c.selected, def, reason: '$def unlocked');
  if (c.isLine(def)) {
    c.lineStart(cells.first);
    for (final cell in cells.skip(1)) {
      c.lineTo(cell);
    }
    c.lineEnd();
  } else {
    for (final cell in cells) {
      expect(c.tap(cell), BuildCheck.ok, reason: '$def at $cell');
    }
  }
}

void minutes(FactoryController c, double m) {
  for (var i = 0; i < m * 60 * 10; i++) {
    c.advance(0.1);
  }
}

void main() {
  test('a new player finishes contracts 1–3 within 15 minutes', () {
    final c = FactoryController(content);
    var played = 0.0;
    // Follow the guide hand: every guided piece, in order. A single tap
    // lays a belt or pipe; the rotate button turns it first.
    while (c.nextGuide != null) {
      final g = c.nextGuide!;
      c.rotation = c.isLine(g.def) ? (g.dir.index + 3) % 4 : 0;
      if (c.selected != g.def) c.pick(g.def);
      expect(c.tap((g.x, g.y)), BuildCheck.ok, reason: '${g.def} at ${g.x},${g.y}');
    }
    c.rotation = 0;
    minutes(c, 4);
    played += 4;
    final first = c.state.openContracts();
    expect(c.deliver(first[0].id), isTrue, reason: 'salt');
    expect(c.deliver(first[1].id), isTrue, reason: 'water');
    // Oxygen: air collector → separator; nitrogen out of the chimney.
    lay(c, 'm.solar_panel', [(7, 1)]);
    lay(c, 'm.air_collector', [(14, 4)]);
    lay(c, 'm.air_separator', [(18, 4)]);
    // Drag ends on the next building, so the last pipe points into it.
    lay(c, 'p.pipe', [(16, 4), (18, 4)]);
    lay(c, 'm.chimney', [(20, 4)]);
    lay(c, 'p.pipe', [(20, 5), (20, 15), (13, 15)]);
    expect(c.state.at((13, 15)), isA<Storage>());
    minutes(c, 6);
    played += 6;
    final oxygen = c.state.openContracts().first;
    expect(oxygen.id, 'c.k1.kyslik');
    expect(c.deliver(oxygen.id), isTrue, reason: 'oxygen ${c.state.storage['o2']}');
    expect(played, lessThanOrEqualTo(15));
  });

  test('the factory survives the save file unchanged', () {
    final c = FactoryController(content);
    lay(c, 'm.solar_panel', [(5, 1)]);
    lay(c, 'm.pump', [(4, 10)]);
    lay(c, 'p.pipe', [(5, 10), (6, 10), (7, 10)]);
    minutes(c, 0.5);
    final p = ProgressStore()
      ..factory = c.state.toJson()
      ..factorySavedAt = DateTime(2026, 11, 28, 12);
    final q = ProgressStore.fromJson(p.toJson());
    final back = FactoryState.fromJson(
      c.catalog,
      jsonDecode(jsonEncode(q.factory)) as Map<String, Object?>,
    );
    expect(back.fingerprint(), c.state.fingerprint());
    expect(q.factorySavedAt, DateTime(2026, 11, 28, 12));
  });

  test('drawing a belt with a finger follows the drag', () {
    final c = FactoryController(content);
    lay(c, 'p.belt', [(6, 3), (9, 3), (9, 5)]);
    expect((c.state.at((6, 3)) as Belt).dir, Dir.e);
    expect((c.state.at((9, 3)) as Belt).dir, Dir.s);
    expect((c.state.at((9, 5)) as Belt).dir, Dir.s);
    expect(c.state.at((7, 4)), isNull);
  });

  test('locked pieces cannot be picked', () {
    final c = FactoryController(content);
    c.pick('m.furnace');
    expect(c.selected, isNull);
    expect(c.palette, containsAll(['p.belt', 'm.pump', 'm.furnace']));
  });

  test('LAB and Factory feed each other: samples, blueprints, cards', () {
    final lab = LabController(content)..wearGoggles();
    final f = FactoryController(content);
    linkLabAndFactory(lab, f);

    // A warehouse sample of 10 packets puts the bottle on the shelf.
    expect(lab.shelfIds, isNot(contains('bottle.h2so4_zr')));
    f.state.storage['h2so4'] = 9;
    f.state.warehouse.dispense = null;
    f.state.samples.add('h2so4');
    f.advance(0.1);
    expect(lab.shelfIds, contains('bottle.h2so4_zr'));
    expect(f.drainNews().map((n) => n.id), contains('bottle.h2so4_zr'));

    // A discovery in the LAB unlocks the furnace recipe for sulphur.
    final furnace = f.catalog.machines['m.furnace']!;
    final burn = furnace.recipes.indexWhere((r) => r.key == 'rx.s_horeni');
    expect(f.state.recipeLocked(furnace, furnace.recipes[burn]), isTrue);
    lab.onBlueprint!('rx.s_horeni');
    expect(f.state.recipeLocked(furnace, furnace.recipes[burn]), isFalse);

    // Building a machine opens its Lexikon card.
    f.state.coins = 1000;
    f.state.build('m.evaporator', 6, 6);
    f.advance(0.1);
    expect(lab.progress.cards, contains('mach.evaporator'));
  });

  test('Mars opens for Factory and LAB; each map keeps its own factory (§14 M6)', () {
    final lab = LabController(content)..wearGoggles();
    final f = FactoryController(content);
    linkLabAndFactory(lab, f);
    final mars = content.experiments['exp.rezava_planeta']!;
    expect(lab.experimentOpen(mars), isFalse);
    expect(lab.experimentFor('spell.horeni_zeleza'), isNull);

    final k1 = f.state;
    k1.contractsDone.addAll(content.factory.contractsOf('map.k1').map((k) => k.id));
    k1.unlocks.add('map.mars');
    f.advance(0.1);
    expect(f.drainNews().map((n) => n.kind), contains('map'));
    expect(lab.experimentOpen(mars), isTrue);

    // On the harbour map the Sabatier recipe is hidden; on Mars it is there.
    k1.coins = 5000;
    k1.unlocks.add('m.catalytic_reactor');
    final r1 = k1.build('m.catalytic_reactor', 8, 6) as MachineEntity;
    final sab = f.catalog.machines['m.catalytic_reactor']!.recipes.indexWhere(
      (r) => r.key == 'rx.sabatier',
    );
    expect(f.recipeShown(r1, sab), isFalse);
    f.enterMap('map.mars');
    expect(f.state.mapId, 'map.mars');
    expect(f.state.coins, content.factory.maps['map.mars']!.startCoins);
    f.state.unlocks.add('m.catalytic_reactor');
    final r2 = f.state.build('m.catalytic_reactor', 18, 14) as MachineEntity;
    expect(f.recipeShown(r2, sab), isTrue);
    expect(f.state.openContracts().first.id, 'c.mars.voda');
    expect(f.nextGuide, isNull);

    // Both maps go through the save file.
    storeFactory(lab, f, DateTime(2027));
    final back = FactoryController(content)
      ..world = FactoryWorld.fromJson(
        f.catalog,
        jsonDecode(jsonEncode(lab.progress.factory)) as Map<String, Object?>,
      );
    expect(back.world.states.keys, containsAll(['map.k1', 'map.mars']));
    expect(back.state.mapId, 'map.mars');
    expect(
      back.world.states['map.k1']!.coins,
      5000 - content.machines['m.catalytic_reactor']!.cost,
    );
  });

  test('a New factory starts the map again with a bonus and keeps the Portfolio', () {
    final f = FactoryController(content);
    f.state.contractsDone.addAll(content.factory.contractsOf('map.k1').map((k) => k.id));
    f.state.delivered['nacl'] = 30;
    expect(f.world.canRestart('map.k1'), isTrue);
    expect(f.newFactory(), isTrue);
    expect(f.state.generation, 1);
    expect(f.state.contractsDone, isEmpty);
    expect(f.world.delivered['nacl'], 30);
    expect(f.nextGuide, isNull);
    final k = f.state.openContracts().first;
    expect(f.state.coinsFor(k), greaterThan(k.coins));
  });
}
