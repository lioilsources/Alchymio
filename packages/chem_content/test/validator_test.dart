import 'dart:convert';

import 'package:chem_content/chem_content.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// Loads real data with one file edited.
ValidationReport broken(String file, void Function(List<Object?> list) edit) {
  final files = rawFiles();
  final list = jsonDecode(files[file]!) as List<Object?>;
  edit(list);
  files[file] = jsonEncode(list);
  return validate(ChemContent.fromStrings(files));
}

Map<String, Object?> rec(List<Object?> list, String id) =>
    list.cast<Map<String, Object?>>().firstWhere((r) => r['id'] == id);

Matcher hasError(String id, String text) => predicate<ValidationReport>(
  (r) => r.errors.any((e) => e.id == id && e.message.contains(text)),
  'an error for $id containing "$text"',
);

void main() {
  test('real content passes with 59 reactions', () {
    final r = validate(loadReal());
    expect(r.errors.map((e) => e.toString()), isEmpty);
    expect(r.reactionCount, 59);
    expect(r.processCount, 7);
  });

  test('h2 + o2 -> h2o fails on oxygen', () {
    final r = broken('reactions.json', (l) => rec(l, 'rx.h2_o2')['eq'] = 'h2 + o2 -> h2o');
    expect(r, hasError('rx.h2_o2', 'O (left has 1 more)'));
    expect(r.errors.where((e) => e.id == 'rx.h2_o2').single.message, isNot(contains('H ')));
  });

  test('unknown substance in an equation', () {
    final r = broken(
      'reactions.json',
      (l) => rec(l, 'rx.zn_hcl')['eq'] = 'zn + 2 hcl -> zncl2 + h3',
    );
    expect(r, hasError('rx.zn_hcl', 'unknown substance "h3"'));
  });

  test('a material cannot be in an equation', () {
    final r = broken('reactions.json', (l) => rec(l, 'rx.kvaseni')['eq'] = 'mat.drozdi -> c2h5oh');
    // "mat.drozdi" is not even a valid term; the loader reports it.
    expect(r.errors.any((e) => e.id == 'rx.kvaseni'), isTrue);
  });

  test('missing card and unparsable formula', () {
    final r = broken('reactions.json', (l) => rec(l, 'rx.sklo')['card'] = 'spell.nic');
    expect(r, hasError('rx.sklo', 'card "spell.nic" missing'));
    final f = broken('substances.json', (l) => rec(l, 'h2o')['formula'] = 'H2Q');
    expect(f, hasError('h2o', 'unknown element "Q"'));
  });

  test('simplified reaction needs a card that admits it', () {
    final r = broken('reactions.json', (l) => rec(l, 'rx.zn_hcl')['simplified'] = true);
    expect(r, hasError('rx.zn_hcl', 'does not admit it'));
  });

  test('process must be nominal', () {
    final r = broken('processes.json', (l) => rec(l, 'pr.odparka')['nominal'] = false);
    expect(r, hasError('pr.odparka', 'nominal'));
  });

  test('id must follow the formula', () {
    final r = broken('substances.json', (l) => rec(l, 'nacl')['formula'] = 'KCl');
    expect(r, hasError('nacl', 'id should be "kcl"'));
  });

  test('ion charges must cancel and match the formula', () {
    final r = broken('substances.json', (l) {
      (rec(l, 'na2so4')['aq'] as Map)['n'] = [1, 1];
    });
    expect(r, hasError('na2so4', 'charges do not cancel'));
  });

  test('recipe needs a machine with the right caps', () {
    final r = broken('machines.json', (l) {
      (rec(l, 'm.catalytic_reactor')['caps'] as List).remove('catalyst_slot');
    });
    expect(r, hasError('m.catalytic_reactor', 'rx.kontakt needs caps it lacks: catalyst_slot'));
  });

  test('forbidden formulas and names are rejected', () {
    final r = broken('substances.json', (l) {
      l.add({
        ...rec(l, 'kno3'),
        'id': 'nh4no3',
        'formula': 'NH4NO3',
        'names': {'cs': 'dusičnan amonný', 'en': 'ammonium nitrate'},
        'aq': {
          'cation': 'NH4+',
          'anion': 'NO3-',
          'n': [1, 1],
        },
      });
    });
    expect(r, hasError('nh4no3', 'forbidden formula'));
    final n = broken('cards.json', (l) {
      (rec(l, 'spell.sopka')['kid_name'] as Map)['cs'] = 'Sopka z TNT';
    });
    expect(n.errors.any((e) => e.message.contains('forbidden term "TNT"')), isTrue);
  });

  test('forbidden names match whole words only', () {
    final n = broken('cards.json', (l) {
      (rec(l, 'spell.sopka')['kid_name'] as Map)['cs'] = 'Termiti a vlkodlaci';
    });
    expect(n.errors, isEmpty);
  });

  test('broken JSON is reported, not thrown', () {
    final files = rawFiles()..['reactions.json'] = '[{';
    final r = validate(ChemContent.fromStrings(files));
    expect(
      r.errors.any((e) => e.file == 'reactions.json' && e.message.contains('invalid JSON')),
      isTrue,
    );
  });

  group('point 7: texts for everything the LAB can unlock', () {
    test('a reachable spell without a hint fails', () {
      final r = broken('cards.json', (l) => rec(l, 'spell.sopka').remove('hint'));
      expect(r, hasError('spell.sopka', 'missing "hint"'));
    });

    test('a missing English depth fails', () {
      final r = broken('cards.json', (l) {
        ((rec(l, 'spell.oslnivy_horcik')['why'] as Map)['master'] as Map).remove('en');
      });
      expect(r, hasError('spell.oslnivy_horcik', 'why.master'));
    });

    test('Factory-only cards do not need texts yet', () {
      final reach = LabReach.of(loadReal());
      expect(reach.cards, isNot(contains('spell.haber')));
      expect(reach.cards, contains('spell.modra_bila_modra'));
      expect(reach.reactions, contains('rx.skalice_dehydratace:reverse'));
    });
  });

  group('point 8: home guides', () {
    test('home_ok without a guide fails', () {
      final r = broken('experiments.json', (l) => rec(l, 'exp.sopka').remove('home'));
      expect(r, hasError('exp.sopka', 'point 8'));
    });

    test('a school experiment cannot offer a home guide', () {
      final r = broken(
        'experiments.json',
        (l) => rec(l, 'exp.oslnivy_horcik')['home'] = 'home.sopka',
      );
      expect(r, hasError('exp.oslnivy_horcik', 'only home_ok'));
    });

    test('salt crystals at home never use a flame (DECISIONS §2.3)', () {
      final g = loadReal().homeGuides['home.krystaly_soli']!;
      final text = [...g.steps['cs']!, ...g.items['cs']!].join(' ').toLowerCase();
      expect(text, isNot(contains('kahan')));
      expect(text, isNot(contains('zapal')));
    });
  });

  test('flame step needs equipment held in the flame', () {
    final r = broken('experiments.json', (l) {
      final x = rec(l, 'exp.oslnivy_horcik');
      (x['steps'] as List).last = {'do': 'flame', 'in': 'eq.burner'};
      ((x['needs'] as Map)['equipment'] as List).add('eq.burner');
    });
    expect(r, hasError('exp.oslnivy_horcik', 'cannot be held in the flame'));
  });
}
