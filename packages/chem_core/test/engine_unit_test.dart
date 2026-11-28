import 'package:chem_core/chem_core.dart';
import 'package:test/test.dart';

Substance sub(
  String id,
  String formula,
  MatterState state, {
  Solubility soluble = Solubility.yes,
  double acidEq = 0,
  Strength? strength,
  int? ph,
}) => Substance(
  id: id,
  formula: Formula.parse(formula),
  names: const {'cs': 'x', 'en': 'x'},
  state: state,
  color: '#FFFFFF',
  soluble: soluble,
  cls: SubstanceClass.molecular,
  acidEq: acidEq,
  strength: strength,
  phStep: ph,
  hazards: const [],
  safety: Safety.school,
  source: 'test',
);

ChemData tiny(List<Reaction> rx) => ChemData(
  substances: {
    for (final s in [
      sub('h2o', 'H2O', MatterState.l),
      sub('zn', 'Zn', MatterState.s, soluble: Solubility.no),
      sub('hcl', 'HCl', MatterState.g, acidEq: 1, strength: Strength.strong),
      sub('naoh', 'NaOH', MatterState.s, acidEq: -1, strength: Strength.strong),
      sub('zncl2', 'ZnCl2', MatterState.s),
      sub('h2', 'H2', MatterState.g, soluble: Solubility.no),
      sub('ch3cooh', 'CH3COOH', MatterState.l, acidEq: 1, strength: Strength.weak, ph: 3),
    ])
      s.id: s,
  },
  materials: const {},
  reactions: rx,
);

final znHcl = Reaction(
  id: 'rx.zn_hcl',
  equation: Equation.parse('zn + 2 hcl -> zncl2 + h2'),
  conditions: const Conditions(medium: Medium.aq),
  rate: Rate.medium,
  heat: 8,
  safety: Safety.school,
  card: 'c',
);

void main() {
  test('limiting reactant and gas escape', () {
    final data = tiny([znHcl]);
    final e = ReactionEngine(data);
    final v = Vessel(capacityMl: 50)
      ..add('zn', 2)
      ..add('hcl', 2)
      ..add('h2o', 2);
    final events = <FxEvent>[];
    for (var i = 0; i < 200; i++) {
      events.addAll(e.step(v, 0.1));
    }
    expect(v.amount('zn'), closeTo(1, 1e-9));
    expect(v.amount('hcl'), 0);
    expect(v.amount('zncl2'), closeTo(1, 1e-9));
    expect(v.amount('h2'), 0);
    expect(v.exchange['h2'], closeTo(1, 1e-9));
    expect(events.whereType<Discovered>().length, 1);
    expect(events.whereType<GasEvolved>().first.inLiquid, isTrue);
  });

  test('aq condition needs water', () {
    final e = ReactionEngine(tiny([znHcl]));
    final v = Vessel(capacityMl: 50)
      ..add('zn', 1)
      ..add('hcl', 2);
    e.step(v, 10);
    expect(v.amount('zn'), 1);
  });

  test('rate limits progress per step', () {
    final e = ReactionEngine(tiny([znHcl]));
    final v = Vessel(capacityMl: 50, closure: Closure.closed)
      ..add('zn', 1)
      ..add('hcl', 2)
      ..add('h2o', 2);
    e.step(v, 3); // medium: 6 s per unit
    expect(v.amount('zn'), closeTo(0.5, 1e-9));
  });

  test('temperature: burner caps at boiling with water, cools to ambient', () {
    final e = ReactionEngine(tiny(const []));
    final v = Vessel(capacityMl: 50, closure: Closure.closed)..add('h2o', 2);
    for (var i = 0; i < 300; i++) {
      e.step(v, 0.1, const LabEnv(burnerLevel: 3));
    }
    expect(v.temperature, closeTo(100, 1e-6));
    for (var i = 0; i < 3000; i++) {
      e.step(v, 0.1);
    }
    expect(v.temperature, closeTo(Tuning.ambientC, 0.5));
  });

  test('open vessel boils dry', () {
    final e = ReactionEngine(tiny(const []));
    final v = Vessel(capacityMl: 50)..add('h2o', 1);
    final events = <FxEvent>[];
    for (var i = 0; i < 600; i++) {
      events.addAll(e.step(v, 0.1, const LabEnv(burnerLevel: 3)));
    }
    expect(v.hasWater(), isFalse);
    expect(events.whereType<EvaporatedDry>(), isNotEmpty);
  });

  group('pH', () {
    final data = tiny(const []);
    int? ph(Map<String, double> c) {
      final v = Vessel(capacityMl: 100);
      c.forEach(v.add);
      return phStep(v, data);
    }

    test('strong acid and base by concentration', () {
      expect(ph({'hcl': 1, 'h2o': 1}), 1);
      expect(ph({'hcl': 1, 'h2o': 3}), 3);
      expect(ph({'hcl': 1, 'h2o': 30}), 5);
      expect(ph({'naoh': 1, 'h2o': 1}), 13);
      expect(ph({'hcl': 1, 'naoh': 1, 'h2o': 2}), 7);
    });

    test('weak substance gives its own step', () {
      expect(ph({'ch3cooh': 1, 'h2o': 1}), 3);
      expect(ph({'h2o': 1}), 7);
      expect(ph({'zn': 1}), isNull);
    });
  });
}
