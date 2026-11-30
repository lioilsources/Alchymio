import 'dart:convert';

import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadReal();
  Formula f(String id) => c.substances[id]!.formula;

  test('every derived reaction balances and has existing products (§11.9)', () {
    expect(c.familyOf, isNotEmpty);
    for (final id in c.familyOf.keys) {
      final r = c.reactions[id]!;
      expect(r.equation.imbalance(f), isEmpty, reason: id);
      for (final s in r.equation.ids) {
        expect(c.substances, contains(s), reason: '$id: $s');
      }
      expect(c.cards[r.card], isNotNull, reason: id);
    }
  });

  test('neutralisation and carbonate + acid give the textbook equations', () {
    String eq(String id) => c.reactions[id]!.equation.text;
    expect(eq('fam.neutralization.h2so4.naoh'), 'h2so4 + 2 naoh -> na2so4 + 2 h2o');
    expect(eq('fam.carbonate_acid.nahco3.hcl'), 'nahco3 + hcl -> nacl + co2 + h2o');
    expect(eq('fam.carbonate_acid.na2co3.hcl'), 'na2co3 + 2 hcl -> 2 nacl + co2 + h2o');
  });

  test('hand-written reactions win over the rule', () {
    // HCl + NaOH and baking soda + vinegar are in reactions.json with their own cards.
    expect(c.familyOf.keys.where((id) => id.contains('hcl.naoh')), isEmpty);
    expect(c.familyOf.keys.where((id) => id.contains('nahco3.ch3cooh')), isEmpty);
  });

  test('a pair without a salt in the data is left out and listed', () {
    expect(c.familySkipped.any((s) => s.startsWith('c6h8o7 + naoh')), isTrue);
  });

  test('the whole game unlocks from the start: chapters 1–3, blueprints, bottles', () {
    final g = GameReach.of(c);
    final k3 = [
      for (final k in c.factory.contracts)
        if (k.chapter <= 3) k.id,
    ];
    expect(g.contractsDone, containsAll(k3));
    expect(g.unlocks, containsAll(['bp.rx.s_horeni', 'bp.rx.skalice_vyroba', 'cat.v2o5']));
    expect(g.bottles, contains('bottle.h2so4_zr'));
    expect(g.experiments, containsAll(c.experiments.keys));
  });

  test('organic substances burn to CO2 and water with the smallest coefficients', () {
    String eq(String id) => c.reactions[id]!.equation.text;
    expect(eq('fam.combustion.c6h12o6'), 'c6h12o6 + 6 o2 -> 6 co2 + 6 h2o');
    expect(eq('fam.combustion.c12h22o11'), 'c12h22o11 + 12 o2 -> 12 co2 + 11 h2o');
    expect(eq('fam.combustion.c57h110o6'), '2 c57h110o6 + 163 o2 -> 114 co2 + 110 h2o');
    expect(eq('fam.combustion.c2h4'), 'c2h4 + 3 o2 -> 2 co2 + 2 h2o');
    expect(c.reactions['fam.combustion.c2h4']!.conditions.ignite, isTrue);
    // Fully burnt already; hand-written burning of spirit and methane wins.
    expect(c.reactions.containsKey('fam.combustion.h2co3'), isFalse);
    expect(c.reactions.containsKey('fam.combustion.c2h5oh'), isFalse);
    expect(c.reactions.containsKey('fam.combustion.ch4'), isFalse);
  });

  test('chapter 8 opens Mars; its contracts and experiments are reachable', () {
    final g = GameReach.of(c);
    expect(g.contractsDone, contains('c.k8.recyklace'));
    final mars = c.factory.maps['map.mars']!;
    expect(g.mapOpen(mars), isTrue);
    expect(g.maps['map.mars']!.done, [for (final k in c.factory.contractsOf('map.mars')) k.id]);
    expect(g.maps['map.mars']!.recipes, contains('rx.sabatier'));
    expect(g.maps['map.k1']!.recipes, isNot(contains('rx.sabatier')));
    expect(g.experiments, containsAll(['exp.rezava_planeta', 'exp.kamen_z_marsu']));
  });

  test('point 11: a biome with too few experiments fails', () {
    final files = rawFiles();
    final ex = (jsonDecode(files['experiments.json']!) as List).cast<Map<String, Object?>>();
    for (final x in ex) {
      if (x['id'] == 'exp.kamen_z_marsu') (x['needs'] as Map).remove('unlock');
    }
    files['experiments.json'] = jsonEncode(ex);
    final r = validate(ChemContent.fromStrings(files));
    expect(r.errors.any((e) => e.message.contains('fewer than 5 own experiments')), isTrue);
  });

  test('point 6 finds a contract that can never be done', () {
    final files = rawFiles();
    final fj = jsonDecode(files['factory.json']!) as Map<String, Object?>;
    final contracts = (fj['contracts'] as List).cast<Map<String, Object?>>();
    // Without the sulphur deposit nothing of chapter 3 opens.
    final hasici = contracts.firstWhere((k) => k['id'] == 'c.k2.hasici');
    ((hasici['reward'] as Map)['unlock'] as List).remove('dep.sira');
    files['factory.json'] = jsonEncode(fj);
    final r = validate(ChemContent.fromStrings(files));
    expect(
      r.errors.any((e) => e.id == 'c.k3.vinar' && e.message.contains('cannot make so2')),
      isTrue,
    );
  });
}
