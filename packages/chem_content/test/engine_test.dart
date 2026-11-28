import 'dart:math';

import 'package:chem_core/chem_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

final content = loadReal();
final data = content.chemData;

/// Env and starting temperature that satisfy one condition set.
(LabEnv, double) envFor(Conditions c) {
  final temp = switch (c.temp) {
    TempLevel.warm => 50.0,
    TempLevel.hot => 150.0,
    _ => Tuning.ambientC,
  };
  return (
    LabEnv(
      burnerLevel: c.temp == TempLevel.warm || c.temp == TempLevel.hot ? 3 : 0,
      inFlame: c.temp == TempLevel.flame,
      ignite: c.ignite,
      inHood: true,
      current: c.current,
      pressure: c.pressure,
      furnace: c.temp == TempLevel.furnace,
      melt: c.melt,
    ),
    temp,
  );
}

/// Runs one reaction alone in a closed vessel and returns the vessel.
Vessel runAlone(Reaction r, {bool reverse = false}) {
  final c = reverse ? r.reverse!.conditions : r.conditions;
  final reactants = reverse ? r.equation.right : r.equation.left;
  final (env, temp) = envFor(c);
  final v = Vessel(capacityMl: 1000, closure: Closure.closed, temperature: temp);
  for (final t in reactants) {
    v.add(t.id, t.coef.toDouble(), fine: c.fine);
  }
  if (c.medium == Medium.aq && !reactants.any((t) => t.id == 'h2o')) v.add('h2o', 10);
  if (c.catalysts.isNotEmpty) v.add(c.catalysts.first, 1);
  final engine = ReactionEngine(data, reactions: [r]);
  for (var i = 0; i < 600; i++) {
    engine.step(v, 0.1, env);
  }
  return v;
}

double atoms(Vessel v, String el, {bool withExchange = false}) {
  var n = 0.0;
  void count(Map<String, double> m, double sign) => m.forEach((id, amount) {
    final s = data.substances[id];
    if (s != null) n += sign * amount * (s.formula.composition[el] ?? 0);
  });
  count(v.contents, 1);
  if (withExchange) count(v.exchange, 1);
  return n;
}

void main() {
  group('each reaction in the right ratio leaves only products', () {
    for (final r in content.reactions.values) {
      test(r.id, () {
        final v = runAlone(r);
        final c = r.conditions;
        for (final t in r.equation.left) {
          if (t.id == 'h2o' && c.medium == Medium.aq) continue;
          expect(v.amount(t.id), closeTo(0, 1e-6), reason: 'reactant ${t.id} left over');
        }
        for (final t in r.equation.right) {
          final extraWater =
              t.id == 'h2o' && c.medium == Medium.aq && !r.equation.left.any((l) => l.id == 'h2o')
              ? 10
              : 0;
          expect(v.amount(t.id), closeTo(t.coef + extraWater, 1e-6), reason: 'product ${t.id}');
        }
      });
    }
    for (final r in content.reactions.values.where((r) => r.reverse != null)) {
      test('${r.id} reverse', () {
        final v = runAlone(r, reverse: true);
        for (final t in r.equation.left) {
          expect(v.amount(t.id), closeTo(t.coef, 1e-6), reason: t.id);
        }
      });
    }
  });

  group('M0 acceptance', () {
    Vessel tube() => Vessel(capacityMl: 30);
    void run(ReactionEngine e, Vessel v, {double seconds = 60, LabEnv env = const LabEnv()}) {
      for (var t = 0.0; t < seconds; t += 0.1) {
        e.step(v, 0.1, env);
      }
    }

    test('1 Zn + 2 HCl ends with neither zinc nor acid', () {
      final v = tube()
        ..addReagent(content.reagents['bottle.zn']!, 1)
        ..addReagent(content.reagents['bottle.hcl']!, 2);
      run(ReactionEngine(data), v);
      expect(v.amount('zn'), 0);
      expect(v.amount('hcl'), 0);
      expect(v.amount('zncl2'), closeTo(1, 1e-9));
      expect(v.exchange['h2'], closeTo(1, 1e-9));
    });

    test('2 Zn + 2 HCl leaves one zinc', () {
      final v = tube()
        ..addReagent(content.reagents['bottle.zn']!, 2)
        ..addReagent(content.reagents['bottle.hcl']!, 2);
      run(ReactionEngine(data), v);
      expect(v.amount('zn'), closeTo(1, 1e-9));
      expect(v.amount('hcl'), 0);
    });
  });

  group('LAB behaviour on real data', () {
    test('volcano: CO2 bubbles out of the liquid', () {
      final v = Vessel(capacityMl: 250)
        ..addReagent(content.reagents['bottle.soda']!, 2)
        ..addReagent(content.reagents['bottle.saponat']!, 1)
        ..addReagent(content.reagents['bottle.ocet']!, 2);
      final e = ReactionEngine(data);
      final events = <FxEvent>[];
      for (var i = 0; i < 100; i++) {
        events.addAll(e.step(v, 0.1));
      }
      expect(events.whereType<GasEvolved>().every((g) => g.inLiquid), isTrue);
      expect(v.exchange['co2'], closeTo(2, 1e-9));
      expect(v.amount('nahco3'), 0);
      expect(events.whereType<HeatChanged>().first.deltaC, lessThan(0));
    });

    test('peroxide needs a catalyst', () {
      final e = ReactionEngine(data);
      final plain = Vessel(capacityMl: 250)..addReagent(content.reagents['bottle.peroxid']!, 2);
      for (var i = 0; i < 100; i++) {
        e.step(plain, 0.1);
      }
      expect(plain.amount('h2o2'), 2);
      final yeast = Vessel(capacityMl: 250)
        ..addReagent(content.reagents['bottle.peroxid']!, 2)
        ..addReagent(content.reagents['bottle.drozdi']!, 1);
      for (var i = 0; i < 200; i++) {
        e.step(yeast, 0.1);
      }
      expect(yeast.amount('h2o2'), 0);
      expect(yeast.amount('mat.drozdi'), 1);
      expect(yeast.exchange['o2'], closeTo(1, 1e-9));
    });

    test('burning sulfur outside the hood does not run', () {
      final e = ReactionEngine(data);
      final v = Vessel(capacityMl: 10)..addReagent(content.reagents['bottle.s']!, 1);
      final events = e.step(v, 1, const LabEnv(inFlame: true));
      expect(events.whereType<HoodRequired>(), isNotEmpty);
      expect(v.amount('s'), 1);
      e.step(v, 30, const LabEnv(inFlame: true, inHood: true));
      expect(v.amount('s'), 0);
      expect(v.exchange['so2'], closeTo(1, 1e-9));
      expect(v.exchange['o2'], closeTo(-1, 1e-9)); // oxygen came from the air
    });

    test('bleach + acid raises the alarm', () {
      final v = Vessel(capacityMl: 250)
        ..addReagent(content.reagents['bottle.chlornan']!, 1)
        ..addReagent(content.reagents['bottle.hcl']!, 2);
      final events = ReactionEngine(data).step(v, 0.5);
      expect(events.whereType<Alarm>().map((a) => a.rx), contains('rx.chlornan_kyselina'));
    });

    test('blue, white, blue: heat dry, cool, add water', () {
      final e = ReactionEngine(data);
      final dish = Vessel(capacityMl: 50)..addReagent(content.reagents['bottle.skalice']!, 1);
      for (var i = 0; i < 1200; i++) {
        e.step(dish, 0.1, const LabEnv(burnerLevel: 3));
      }
      expect(dish.amount('cuso4_5h2o'), closeTo(0, 1e-6));
      expect(dish.amount('cuso4'), closeTo(1, 1e-6));
      expect(dish.hasWater(), isFalse);
      for (var i = 0; i < 3000; i++) {
        e.step(dish, 0.1);
      }
      dish.addReagent(content.reagents['bottle.voda']!, 3); // 6 water
      for (var i = 0; i < 100; i++) {
        e.step(dish, 0.1);
      }
      expect(dish.amount('cuso4_5h2o'), closeTo(1, 1e-6));
      expect(dish.amount('h2o'), closeTo(1, 1e-6));
    });

    test('red cabbage rainbow gives four colours', () {
      final colors = <String?>{};
      for (final bottle in ['bottle.ocet', 'bottle.voda', 'bottle.soda', 'bottle.mydlova_voda']) {
        final v = Vessel(capacityMl: 30)
          ..addReagent(content.reagents[bottle]!, 1)
          ..addReagent(content.reagents['bottle.zeli']!, 1);
        colors.add(liquidColor(v, data));
      }
      expect(colors.length, 4);
      expect(colors, isNot(contains(null)));
    });

    test('magic pink: phenolphthalein in base, cleared by acid', () {
      final e = ReactionEngine(data);
      final v = Vessel(capacityMl: 250)
        ..addReagent(content.reagents['bottle.naoh']!, 1)
        ..addReagent(content.reagents['bottle.voda']!, 1)
        ..addReagent(content.reagents['bottle.fenolftalein']!, 1);
      expect(indicatorColor(v, data), '#D6338A');
      v.addReagent(content.reagents['bottle.hcl']!, 1);
      e.step(v, 0.1);
      expect(phStep(v, data), 7);
      expect(indicatorColor(v, data), '#FFFFFF00');
    });

    test('starch + iodine turns blue-black', () {
      final v = Vessel(capacityMl: 30)
        ..addReagent(content.reagents['bottle.voda']!, 1)
        ..addReagent(content.reagents['bottle.skrob']!, 1)
        ..addReagent(content.reagents['bottle.jod']!, 0.1);
      expect(liquidColor(v, data), '#1B1F4A');
    });

    test('copper + acid explains why nothing happens', () {
      final v = Vessel(capacityMl: 30)
        ..addReagent(content.reagents['bottle.cu']!, 1)
        ..addReagent(content.reagents['bottle.hcl']!, 1);
      final e = ReactionEngine(data);
      final events = e.step(v, 5);
      expect(events.whereType<ReactionProgressed>(), isEmpty);
      expect(e.explainNothing(v)?.id, 'nr.cu_hcl');
    });
  });

  group('properties', () {
    final bottles = content.reagents.values.toList();
    final elementsUsed = {for (final s in data.substances.values) ...s.formula.composition.keys};
    final envs = [
      const LabEnv(),
      const LabEnv(burnerLevel: 3),
      const LabEnv(inFlame: true, inHood: true),
      const LabEnv(ignite: true, inHood: true),
      const LabEnv(burnerLevel: 2, inHood: true),
    ];

    test('atoms are conserved in a closed vessel (random runs)', () {
      final rnd = Random(42);
      for (var run = 0; run < 300; run++) {
        final v = Vessel(capacityMl: 500, closure: Closure.closed);
        for (var k = 0; k < 2 + rnd.nextInt(4); k++) {
          v.addReagent(bottles[rnd.nextInt(bottles.length)], 1 + rnd.nextInt(3).toDouble());
        }
        final before = {for (final el in elementsUsed) el: atoms(v, el)};
        final e = ReactionEngine(data);
        for (var s = 0; s < 80; s++) {
          e.step(v, rnd.nextDouble(), envs[rnd.nextInt(envs.length)]);
        }
        for (final el in elementsUsed) {
          expect(atoms(v, el), closeTo(before[el]!, 1e-6), reason: 'run $run element $el');
        }
        expect(v.contents.values.every((n) => n > 0 && n.isFinite), isTrue);
      }
    });

    test('open vessel: contents + exchange conserve atoms', () {
      final rnd = Random(7);
      for (var run = 0; run < 200; run++) {
        final v = Vessel(capacityMl: 500);
        for (var k = 0; k < 2 + rnd.nextInt(3); k++) {
          v.addReagent(bottles[rnd.nextInt(bottles.length)], 1 + rnd.nextInt(2).toDouble());
        }
        final before = {for (final el in elementsUsed) el: atoms(v, el)};
        final e = ReactionEngine(data);
        for (var s = 0; s < 60; s++) {
          e.step(v, rnd.nextDouble(), envs[rnd.nextInt(envs.length)]);
        }
        for (final el in elementsUsed) {
          expect(
            atoms(v, el, withExchange: true),
            closeTo(before[el]!, 1e-6),
            reason: 'run $run element $el',
          );
        }
      }
    });

    test('every pair of bottles mixes without crashing', () {
      final e = ReactionEngine(data);
      for (final a in bottles) {
        for (final b in bottles) {
          final v = Vessel(capacityMl: 250)
            ..addReagent(a, 1)
            ..addReagent(b, 1);
          for (final env in envs) {
            e.step(v, 0.5, env);
          }
          phStep(v, data);
          liquidColor(v, data);
          e.explainNothing(v);
          expect(v.temperature.isFinite, isTrue);
        }
      }
    });
  });
}
