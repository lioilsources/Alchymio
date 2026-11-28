import 'package:chem_core/chem_core.dart';
import 'package:test/test.dart';

void main() {
  group('Formula.parse', () {
    test('simple and grouped formulas', () {
      expect(Formula.parse('H2O').composition, {'H': 2, 'O': 1});
      expect(Formula.parse('Ca(OH)2').composition, {'Ca': 1, 'O': 2, 'H': 2});
      expect(Formula.parse('(NH4)2SO4').composition, {'N': 2, 'H': 8, 'S': 1, 'O': 4});
      expect(Formula.parse('Cu2CO3(OH)2').composition, {'Cu': 2, 'C': 1, 'O': 5, 'H': 2});
      expect(Formula.parse('C57H110O6').composition, {'C': 57, 'H': 110, 'O': 6});
    });

    test('hydrates with a dot', () {
      final f = Formula.parse('CuSO4.5H2O');
      expect(f.composition, {'Cu': 1, 'S': 1, 'O': 9, 'H': 10});
      expect(f.anhydrous, {'Cu': 1, 'S': 1, 'O': 4});
      expect(Formula.parse('Na2O.CaO.6SiO2').composition, {'Na': 2, 'O': 14, 'Ca': 1, 'Si': 6});
    });

    test('molar mass is computed', () {
      expect(Formula.parse('H2O').molarMass, closeTo(18.015, 0.001));
      expect(Formula.parse('H2SO4').molarMass, closeTo(98.07, 0.01));
      expect(Formula.parse('CuSO4.5H2O').molarMass, closeTo(249.68, 0.02));
    });

    test('rejects bad input', () {
      for (final bad in ['', 'Xx2', 'H2(O', 'H2)O', 'h2o', 'H0', 'Ca()', 'CuSO4.', '2']) {
        expect(() => Formula.parse(bad), throwsA(isA<ChemParseException>()), reason: bad);
      }
    });
  });

  test('idFor follows §8.2', () {
    expect(Formula.idFor('H2SO4'), 'h2so4');
    expect(Formula.idFor('Ca(OH)2'), 'ca_oh_2');
    expect(Formula.idFor('CuSO4.5H2O'), 'cuso4_5h2o');
    expect(Formula.idFor('(NH4)2SO4'), 'nh4_2so4');
    expect(Formula.idFor('Na2O.CaO.6SiO2'), 'na2o_cao_6sio2');
  });

  test('pretty uses subscripts but keeps hydrate multipliers', () {
    expect(Formula.parse('CuSO4.5H2O').pretty, 'CuSO₄·5H₂O');
    expect(Formula.parse('Ca(OH)2').pretty, 'Ca(OH)₂');
  });

  test('hillKey orders C, H, then alphabet', () {
    expect(Formula.hillKey(Formula.parse('CH3COOH').composition), 'C2H4O2');
    expect(Formula.hillKey(Formula.parse('NaCl').composition), 'ClNa');
  });

  test('Ion.parse reads charges', () {
    expect(Ion.parse('SO4^2-').charge, -2);
    expect(Ion.parse('Na+').charge, 1);
    expect(Ion.parse('Ca^2+').charge, 2);
    expect(Ion.parse('NH4+').formula.composition, {'N': 1, 'H': 4});
    expect(() => Ion.parse('Na'), throwsA(isA<ChemParseException>()));
  });

  test('elements table is complete', () {
    expect(elements.length, 118);
    expect(elements['Og']!.z, 118);
  });

  group('Equation', () {
    Formula f(String id) => Formula.parse(
      const {
        'h2': 'H2', 'o2': 'O2', 'h2o': 'H2O', 'zn': 'Zn', 'hcl': 'HCl', //
        'zncl2': 'ZnCl2',
      }[id]!,
    );

    test('parses coefficients', () {
      final e = Equation.parse('zn + 2 hcl -> zncl2 + h2');
      expect(e.left.map((t) => '${t.coef}${t.id}'), ['1zn', '2hcl']);
      expect(e.imbalance(f), isEmpty);
    });

    test('unbalanced oxygen is reported', () {
      expect(Equation.parse('h2 + o2 -> h2o').imbalance(f), {'O': -1});
      expect(Equation.parse('2 h2 + o2 -> 2 h2o').imbalance(f), isEmpty);
    });

    test('rejects malformed equations', () {
      for (final bad in ['h2 + o2', 'h2 -> h2o -> o2', 'H2 -> h2', '0 h2 -> h2', 'h2 + -> h2']) {
        expect(() => Equation.parse(bad), throwsA(isA<ChemParseException>()), reason: bad);
      }
    });
  });
}
