import 'package:chem_content/chem_content.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/store/free_tier.dart';
import 'package:chemomat/lab/progress.dart';
import 'package:chemomat/lexikon/notation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content, play, tickFor;

void main() {
  group('notation levels (§3)', () {
    final rx = content.reactions['rx.h2_o2']!;

    test('1 words, 2 formulas, 3 balanced with molar masses', () {
      expect(equationText(content, rx, 1, 'cs'), 'vodík + kyslík → voda');
      expect(equationText(content, rx, 2, 'cs'), 'H₂ + O₂ → H₂O');
      expect(equationText(content, rx, 3, 'cs'), '2 H₂ + O₂ → 2 H₂O');
      expect(equationText(content, rx, 3, 'en'), '2 H₂ + O₂ → 2 H₂O');
      expect(molarMassLine(content, rx, 'cs'), 'H₂ 2,02 · O₂ 32,00 · H₂O 18,02 g/mol');
      expect(molarMassLine(content, rx, 'en'), contains('32.00'));
    });

    test('reverse swaps the sides', () {
      final r = content.reactions['rx.skalice_dehydratace']!;
      expect(equationText(content, r, 3, 'cs', reverse: true), 'CuSO₄ + 5 H₂O → CuSO₄·5H₂O');
    });

    test('switching the level changes the equations everywhere', () {
      final c = LabController(content);
      expect(c.progress.notation, 1);
      var notified = 0;
      c.addListener(() => notified++);
      c.setNotation(3);
      expect(c.progress.notation, 3);
      expect(notified, 1);
      c.setNotation(9);
      expect(c.progress.notation, 3);
    });
  });

  group('Vyzkoušej on every spell card prepares the right table', () {
    final reach = LabReach.of(content);
    for (final k in content.cards.values.where((k) => k.type == 'spell')) {
      if (!reach.cards.contains(k.id)) continue;
      test(k.id, () {
        // The whole game: a card of a locked pack has nothing to prepare.
        final c = LabController(content)
          ..own(FreeTier.full)
          ..wearGoggles();
        c.tryCard(k.id);
        final x = c.experimentFor(k.id);
        if (x != null) {
          expect(c.tracker!.experiment.id, x.id);
          return;
        }
        expect(c.vessels, isNotEmpty);
        expect(c.suggested, isNotEmpty, reason: 'no bottle for ${k.id}');
        // Every reactant is in a suggested bottle or made from them.
        final inSuggested = {for (final b in c.suggested) ...content.reagents[b]!.perDose.keys};
        for (final id in k.rx) {
          final r = content.reactions[id]!;
          final forward = reach.reactions.contains(id);
          if (!forward && !reach.reactions.contains('$id:reverse')) continue;
          final needs = forward ? r.equation.left : r.equation.right;
          // Two rounds: copper hydroxide is made, then it decomposes.
          final have = {...inSuggested, 'o2'};
          for (var round = 0; round < 2; round++) {
            for (final o in content.reactions.values) {
              if (o.equation.left.every((t) => have.contains(t.id))) {
                have.addAll(o.equation.right.map((t) => t.id));
              }
            }
          }
          final made = content.reactions.values
              .where((o) => o.equation.left.every((t) => have.contains(t.id)))
              .expand((o) => o.equation.right.map((t) => t.id))
              .toSet();
          for (final t in needs) {
            if (t.id == 'o2') continue;
            expect(
              inSuggested.contains(t.id) || made.contains(t.id),
              isTrue,
              reason: '${k.id}: ${t.id}',
            );
          }
        }
      });
    }
  });

  test('a finished experiment unlocks its card and writes a journal page', () {
    final c = play('exp.oslnivy_horcik');
    expect(c.progress.cards, contains('spell.oslnivy_horcik'));
    final page = c.progress.journal.last;
    expect(page.experiment, 'exp.oslnivy_horcik');
    expect(page.reactions, contains('rx.mg_horeni'));
    expect(page.bottles, ['bottle.mg']);
    expect(page.seen, contains('fx.light'));
    expect(page.predicted, 'fx.light');
    expect(page.predictedRight, isTrue);
    // Magnesium was held pure; oxygen (from the air) is met in the oxide.
    expect(elementState(content, c.progress.seen, 'Mg'), ElementState.pure);
    expect(elementState(content, c.progress.seen, 'O'), ElementState.compound);
    expect(elementState(content, c.progress.seen, 'Na'), ElementState.none);
  });

  test('blue, white, blue is won by the backward reaction', () {
    final c = play('exp.modra_bila_modra');
    expect(c.result, isNotNull);
    expect(c.progress.journal.last.reactions, contains('rx.skalice_dehydratace:reverse'));
  });

  test('a discovery at the free table unlocks the card and a journal page', () {
    final c = LabController(content)..wearGoggles();
    final v = c.placeVessel('eq.test_tube', 600)!;
    c.addBottle(v, 'bottle.zn');
    c.addBottle(v, 'bottle.hcl');
    tickFor(c, 3);
    expect(c.progress.cards, contains('spell.stekajici_vodik'));
    final page = c.progress.journal.single;
    expect(page.experiment, isNull);
    expect(page.reactions, ['rx.zn_hcl']);
    expect(page.bottles, ['bottle.zn', 'bottle.hcl']);
    expect(page.seen, contains('fx.bubbles'));
    // Substance cards open once the substance was in a vessel.
    final zincCard = content.cards['sub.zn']!;
    expect(cardUnlocked(content, c.progress.cards, c.progress.seen, zincCard), isTrue);
    expect(elementState(content, c.progress.seen, 'Zn'), ElementState.pure);
    expect(elementState(content, c.progress.seen, 'Cl'), ElementState.compound);
  });

  test('salt crystals: drying the dish unlocks the method card', () {
    final c = play('exp.krystaly_soli');
    expect(c.result, isNotNull);
    expect(c.progress.cards, contains('proc.krystalizace'));
  });

  test('a balloon only fits a narrow neck and inflates with gas', () {
    final c = LabController(content)..wearGoggles();
    final b = c.placeVessel('eq.beaker', 500)!;
    c.selectTool(LabTool.balloon);
    c.tapVessel(b.id);
    expect((c.line as SimpleLine).key, 'balloonNo');
    final f = c.placeVessel('eq.flask', 800)!;
    c.tapVessel(f.id);
    c.selectTool(LabTool.balloon);
    c.tapBottle('bottle.zn');
    c.addBottle(f, 'bottle.zn');
    c.tapBottle('bottle.hcl');
    c.addBottle(f, 'bottle.hcl');
    c.addBottle(f, 'bottle.hcl');
    tickFor(c, 10);
    expect(c.gasIn(f), greaterThan(0.5));
  });

  test('tongs hold one piece of a solid, never a liquid', () {
    final c = LabController(content)..wearGoggles();
    final t = c.placeVessel('eq.tongs', 500)!;
    expect(c.addBottle(t, 'bottle.hcl'), isFalse);
    expect((c.line as SimpleLine).key, 'solidsOnly');
    expect(c.addBottle(t, 'bottle.mg'), isTrue);
    expect(c.addBottle(t, 'bottle.mg'), isFalse);
  });

  test('the hourglass makes slow reactions finish ten times sooner', () {
    double left(bool fast) {
      final c = LabController(content)..wearGoggles();
      final f = c.placeVessel('eq.flask', 600)!;
      for (final b in ['bottle.hroznovy_cukr', 'bottle.voda', 'bottle.drozdi']) {
        c.addBottle(f, b);
      }
      if (fast) c.toggleHourglass();
      tickFor(c, 2);
      return f.vessel.amount('c6h12o6');
    }

    expect(left(true), lessThan(left(false)));
    expect(left(true), lessThan(0.15));
  });

  test('progress with journal and drawing survives a save', () {
    final p = ProgressStore()
      ..notation = 2
      ..seen.addAll(['zn', 'h2'])
      ..journal.add(
        JournalEntry(
          date: DateTime(2026, 11, 28, 10),
          experiment: 'exp.sopka',
          reactions: ['rx.soda_ocet'],
          bottles: ['bottle.soda'],
          seen: ['fx.foam'],
          predicted: 'fx.foam',
          predictedRight: true,
          stars: 2,
          drawing: [
            [0.1, 0.2, 0.3, 0.4],
          ],
        ),
      );
    final q = ProgressStore.fromJson(p.toJson());
    expect(q.notation, 2);
    expect(q.seen, {'zn', 'h2'});
    final e = q.journal.single;
    expect(e.experiment, 'exp.sopka');
    expect(e.predictedRight, isTrue);
    expect(e.drawing.single, [0.1, 0.2, 0.3, 0.4]);
  });

  test('element positions fill the 18-column table without overlaps', () {
    final cells = <(int, int)>{};
    for (var z = 1; z <= 118; z++) {
      expect(cells.add(tablePosition(z)), isTrue, reason: 'Z=$z');
    }
  });
}
