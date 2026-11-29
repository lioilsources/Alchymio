import 'package:chem_content/chem_content.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadReal();
  final shelf = {
    for (final b in c.reagents.values)
      if (!b.later) b.id,
  };

  test('every day of a year has a puzzle with exactly one solution', () {
    for (var d = 0; d < 366; d++) {
      final day = DateTime(2027, 1, 1).add(Duration(days: d));
      final p = UnknownPuzzle.forDay(c, day, shelf)!;
      expect(p.options, contains(p.answer));
      expect(p.options.length, c.unknowns.options);
      final sig = UnknownPuzzle.signature(c, p.answer, p.tests);
      final matching = p.options.where((o) => UnknownPuzzle.signature(c, o, p.tests) == sig);
      expect(matching, [p.answer], reason: '$day');
    }
  });

  test('the same day gives the same puzzle; days differ', () {
    final a = UnknownPuzzle.forDay(c, DateTime(2027, 3, 1), shelf)!;
    final b = UnknownPuzzle.forDay(c, DateTime(2027, 3, 1), shelf)!;
    expect(b.answer, a.answer);
    expect(b.options, a.options);
    final answers = {
      for (var d = 0; d < 30; d++)
        UnknownPuzzle.forDay(c, DateTime(2027, 3, 1).add(Duration(days: d)), shelf)!.answer,
    };
    expect(answers.length, greaterThan(4));
  });

  test('tests read real chemistry: salt with silver nitrate, starch with iodine', () {
    final agno3 = c.unknowns.tests.firstWhere((t) => t.id == 'test.agno3');
    expect(UnknownPuzzle.observe(c, 'bottle.sul', agno3), contains('solid'));
    expect(UnknownPuzzle.observe(c, 'bottle.cukr', agno3), isEmpty);
    final flame = c.unknowns.tests.firstWhere((t) => t.id == 'test.flame');
    expect(UnknownPuzzle.observe(c, 'bottle.sul', flame), isNot('flame none'));
  });
}
