import 'dart:math' as math;

import 'package:chem_core/chem_core.dart';

import 'families.dart';
import 'loader.dart';

/// One test the detective can run on the unknown sample.
class UnknownTest {
  const UnknownTest(this.id, this.kind, [this.bottle]);

  /// `paper` (indicator paper), `flame` (flame test) or `reagent` (a drop
  /// of [bottle] into a tube with the sample).
  final String id;
  final String kind;
  final String? bottle;

  factory UnknownTest.fromJson(Map<String, Object?> j) =>
      UnknownTest(j['id'] as String, j['kind'] as String, j['bottle'] as String?);
}

/// `unknowns.json`: which bottles may be the sample and which tests exist.
class UnknownSetup {
  const UnknownSetup({this.candidates = const [], this.tests = const [], this.options = 4});
  final List<String> candidates;
  final List<UnknownTest> tests;

  /// How many answers the child chooses from.
  final int options;

  factory UnknownSetup.fromJson(Map<String, Object?> j) => UnknownSetup(
    candidates: ((j['candidates'] as List?) ?? const []).cast<String>(),
    tests: [
      for (final t in (j['tests'] as List? ?? const []))
        UnknownTest.fromJson((t as Map).cast<String, Object?>()),
    ],
    options: j['options'] as int? ?? 4,
  );
}

/// The daily unknown sample (§14 M5): a bottle without a label, a few tests
/// and a choice of answers. Generated on the device from the date (no
/// network, U7). The answers are picked so that the tests the player has
/// tell them apart: there is always exactly one solution.
class UnknownPuzzle {
  UnknownPuzzle(this.seed, this.answer, this.options, this.tests);

  final int seed;

  /// The bottle in the tube.
  final String answer;

  /// Bottles to choose from, the answer among them.
  final List<String> options;

  /// Tests the player can use for this puzzle.
  final List<UnknownTest> tests;

  static int seedFor(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

  /// The puzzle of [day] with the bottles on the shelf ([shelf]).
  static UnknownPuzzle? forDay(ChemContent c, DateTime day, Set<String> shelf) {
    final setup = c.unknowns;
    final tests = [
      for (final t in setup.tests)
        if (t.bottle == null || shelf.contains(t.bottle)) t,
    ];
    final pool = [
      for (final b in setup.candidates)
        if (shelf.contains(b)) b,
    ];
    final seed = seedFor(day);
    final rng = math.Random(seed);
    pool.shuffle(rng);
    final sigs = {for (final b in pool) b: signature(c, b, tests)};
    final picked = <String>[];
    for (final b in pool) {
      if (picked.every((p) => sigs[p] != sigs[b])) picked.add(b);
      if (picked.length == setup.options) break;
    }
    if (picked.length < 2) return null;
    final answer = picked[rng.nextInt(picked.length)];
    picked.sort();
    return UnknownPuzzle(seed, answer, picked, tests);
  }

  /// What every test shows for [bottle], joined into one comparable string.
  static String signature(ChemContent c, String bottle, List<UnknownTest> tests) =>
      [for (final t in tests) _observed(c, bottle, t)].join(' | ');

  /// Observations depend only on content, bottle and test: computed once.
  static final _cache = Expando<Map<String, String>>();

  static String _observed(ChemContent c, String bottle, UnknownTest t) =>
      (_cache[c] ??= {}).putIfAbsent('$bottle/${t.id}', () => observe(c, bottle, t));

  /// What one test shows: the same chemistry the LAB table runs.
  static String observe(ChemContent c, String bottle, UnknownTest t) {
    final data = c.chemData;
    final sample = c.reagents[bottle]!;
    switch (t.kind) {
      case 'flame':
        for (final id in sample.perDose.keys) {
          final cat = c.substances[id]?.aq?.cation;
          final el = cat == null ? null : cationElement(cat);
          final col = el == null ? null : c.familyTables.flameColors[el];
          if (col != null) return 'flame $col';
        }
        return 'flame none';
      case 'paper':
        final v = _tube(c, sample);
        return 'ph ${phStep(v, data)}';
      default:
        final v = _tube(c, sample);
        final engine = ReactionEngine(data);
        final seen = <String>{};
        v.addReagent(c.reagents[t.bottle]!, 1);
        for (var k = 0; k < 200; k++) {
          for (final e in engine.step(v, 0.1)) {
            if (e is PrecipitateFormed) seen.add('solid ${data.substances[e.substance]?.color}');
            if (e is GasEvolved) seen.add('gas');
          }
        }
        final color = liquidColor(v, data);
        if (color != null) seen.add('color $color');
        return (seen.toList()..sort()).join(',');
    }
  }

  /// A tube with one dose of the sample and some water.
  static Vessel _tube(ChemContent c, Reagent sample) {
    final v = Vessel(capacityMl: 30)..addReagent(sample, 1);
    final water = c.reagents['bottle.voda'];
    if (water != null) v.addReagent(water, 1);
    return v;
  }
}
