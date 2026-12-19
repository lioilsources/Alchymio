import 'package:chem_content/chem_content.dart';
import 'package:chem_content/io.dart';
import 'package:chem_core/chem_core.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/progress.dart';
import 'package:flutter_test/flutter_test.dart';

final content = loadContentDir('../packages/chem_content/data');

void tickFor(LabController c, double seconds) {
  for (var t = 0.0; t < seconds; t += 1 / 30) {
    c.tick(1 / 30);
  }
}

/// Progress as if the warehouse had sent every sample (§5.8).
ProgressStore withSamples() => ProgressStore()
  ..samples.addAll({
    for (final b in content.reagents.values)
      if (b.storage != null) b.storage!,
    for (final q in content.equipment.values)
      if (q.storage != null) q.storage!,
  });

/// Plays an experiment with taps only, the way a child would.
LabController play(
  String id, {
  bool predictRight = true,
  bool show = false,
  ProgressStore? progress,
  void Function()? onDone,
}) {
  final c = LabController(content, progress: progress ?? withSamples())
    ..onExperimentDone = onDone
    ..wearGoggles();
  c.startExperiment(id, show: show);
  final x = content.experiments[id]!;
  final perKind = <String, int>{};
  for (var i = 0; i < x.steps.length; i++) {
    final step = x.steps[i];
    switch (step) {
      case AddStep(:final what, :final to, :final min):
        final targets = c.vessels.where((v) => v.equipment.id == to).toList();
        final isLast = i == x.steps.length - 1;
        final list = isLast && const {'colors', 'papers'}.contains(x.success.event)
            ? targets
            : [targets[(perKind[to] = (perKind[to] ?? -1) + 1) % targets.length]];
        if (x.success.reverse && i > c.tracker!.predictIndex) {
          // Blue vitriol re-forms once the dish has cooled (the mascot says so).
          while (c.burnerLevel != 0) {
            c.tapBurner();
          }
          tickFor(c, 25);
        }
        if (min < 1 && c.tool != LabTool.dropper) c.selectTool(LabTool.dropper);
        if (min >= 1 && c.tool == LabTool.dropper) c.selectTool(LabTool.dropper);
        if (c.heldBottle != what) c.tapBottle(what);
        for (final v in list) {
          var added = 0.0;
          while (added < min - 1e-9) {
            expect(c.addBottle(v, what), isTrue, reason: '$id: add $what');
            added += c.tool == LabTool.dropper ? 0.1 : 1;
          }
        }
        tickFor(c, 1);
      case PredictStep(:final answer):
        expect(c.tracker!.wantsPrediction, isTrue, reason: '$id: prediction asked');
        c.predict(predictRight ? answer : (answer + 1) % 3);
      case StirStep(:final vessel):
        c.selectTool(LabTool.rod);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        c.selectTool(LabTool.rod);
      case IgniteStep(:final vessel):
        while (c.burnerLevel < 3) {
          c.tapBurner();
        }
        c.selectTool(LabTool.splint);
        c.tapBurner();
        expect(c.splintLit, isTrue);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        tickFor(c, 0.5);
      case PourStep(:final from, :final to):
        final a = c.vessels.firstWhere((v) => v.equipment.id == from);
        final b = c.vessels.firstWhere((v) => v.equipment.id == to);
        final home = a.x;
        c.moveVessel(a.id, b.x + 40);
        c.dropVessel(a.id);
        c.moveVessel(a.id, home);
        c.dropVessel(a.id);
        expect(b.vessel.contents, isNotEmpty, reason: '$id: poured');
      case FlameStep(:final vessel) when x.success.event == 'flames':
        // Each pair of tongs goes into the flame in turn.
        while (c.burnerLevel < 3) {
          c.tapBurner();
        }
        for (final v in c.vessels.where((v) => v.equipment.id == vessel).toList()) {
          c.moveVessel(v.id, c.burnerX!);
          c.dropVessel(v.id);
          tickFor(c, 1);
          c.moveVessel(v.id, c.burnerX! - 300);
          c.dropVessel(v.id);
        }
      case HeatStep(:final vessel) || DryStep(:final vessel) || FlameStep(:final vessel):
        final v = c.vessels.firstWhere((v) => v.equipment.id == vessel);
        c.moveVessel(v.id, c.burnerX!);
        c.dropVessel(v.id);
        while (c.burnerLevel < 3) {
          c.tapBurner();
        }
        for (var t = 0; t < 120 * 30 && !c.tracker!.isDone(i); t++) {
          c.tick(1 / 30);
        }
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: step $i');
      case BalloonStep(:final vessel):
        c.selectTool(LabTool.balloon);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        c.selectTool(LabTool.balloon);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: balloon');
      case HourglassStep():
        c.toggleHourglass();
        expect(c.fastTime, isTrue);
      case MeasureStep(:final vessel):
        c.selectTool(LabTool.thermometer);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        c.selectTool(LabTool.thermometer);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: thermometer');
      case FunnelStep(:final vessel):
        c.selectTool(LabTool.funnel);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        c.selectTool(LabTool.funnel);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: funnel');
      case DistilStep(:final vessel):
        c.selectTool(LabTool.distillation);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        c.selectTool(LabTool.distillation);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: distillation');
      case CurrentStep(:final vessel):
        if (c.heldBottle != null) c.tapBottle(c.heldBottle!);
        if (c.tool != LabTool.none) c.selectTool(c.tool);
        c.tapVessel(c.vessels.firstWhere((v) => v.equipment.id == vessel).id);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: current');
      case BuretteStep(:final what, :final to, :final min):
        c.selectTool(LabTool.burette);
        c.tapBottle(what);
        final v = c.vessels.firstWhere((v) => v.equipment.id == to);
        for (var k = 0; k < (min * 10).round(); k++) {
          c.tapVessel(v.id);
          tickFor(c, 0.2);
        }
        c.selectTool(LabTool.burette);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: burette');
      case DipStep(:final vessel):
        c.selectTool(LabTool.paper);
        for (final v in c.vessels.where((v) => v.equipment.id == vessel)) {
          c.tapVessel(v.id);
        }
        c.selectTool(LabTool.paper);
        expect(c.tracker!.isDone(i), isTrue, reason: '$id: paper');
    }
  }
  tickFor(c, 90);
  return c;
}

void main() {
  test('flame colours: the tongs stand side by side, not on one spot', () {
    final c = LabController(content, progress: withSamples())..wearGoggles();
    c.startExperiment('exp.plamenove_zkousky');
    final xs = [
      for (final v in c.vessels)
        if (v.equipment.id == 'eq.tongs') v.x,
    ];
    expect(xs, hasLength(3));
    expect(xs.toSet(), hasLength(3));
  });

  group('all catalogue experiments can be finished by tapping', () {
    for (final id in content.experiments.keys) {
      test(id, () {
        final c = play(id);
        expect(c.result, isNotNull, reason: '$id not won');
        expect(c.result!.alarm, isFalse);
        expect(c.result!.stars, content.experiments[id]!.rewardStars + 1);
        expect(c.progress.cards, containsAll(content.experiments[id]!.rewardCards));
      });
    }
  });

  test('a wrong prediction still wins, without the extra star', () {
    final c = play('exp.sopka', predictRight: false);
    expect(c.result!.stars, 1);
  });

  test('bottles do not open without goggles', () {
    final c = LabController(content);
    final v = c.placeVessel('eq.beaker', 600)!;
    c.tapBottle('bottle.ocet');
    expect(c.heldBottle, isNull);
    expect(c.addBottle(v, 'bottle.ocet'), isFalse);
    expect((c.line as SimpleLine).key, 'goggles');
  });

  test('the step after the prediction waits for the answer', () {
    final c = LabController(content)..wearGoggles();
    c.startExperiment('exp.sopka');
    final v = c.vessels.single;
    expect(c.addBottle(v, 'bottle.ocet'), isFalse);
    expect((c.line as SimpleLine).key, 'locked');
  });

  test('copper + acid: the mascot explains why nothing happens', () {
    final c = LabController(content)..wearGoggles();
    final v = c.placeVessel('eq.test_tube', 600)!;
    c.addBottle(v, 'bottle.cu');
    c.addBottle(v, 'bottle.hcl');
    tickFor(c, 3);
    expect(c.line, isA<WhyLine>());
  });

  test('bleach + acid ends with an alarm and a warning card', () {
    final c = LabController(content)..wearGoggles();
    final v = c.placeVessel('eq.beaker', 600)!;
    // Bleach is a later school bottle; add it straight to the vessel.
    v.vessel.addReagent(content.reagents['bottle.chlornan']!, 1);
    c.addBottle(v, 'bottle.hcl');
    c.addBottle(v, 'bottle.hcl');
    tickFor(c, 1);
    expect(c.result?.alarm, isTrue);
    expect(c.progress.cards, contains('warn.necisti_cistice'));
  });

  test('sink empties, dropping onto another vessel pours', () {
    final c = LabController(content)..wearGoggles();
    final a = c.placeVessel('eq.test_tube', 600)!;
    final b = c.placeVessel('eq.beaker', 900)!;
    c.addBottle(a, 'bottle.voda');
    c.moveVessel(a.id, 880);
    c.dropVessel(a.id);
    expect(b.vessel.amount('h2o'), 2);
    expect(a.vessel.contents, isEmpty);
    c.addBottle(b, 'bottle.voda');
    c.moveVessel(b.id, 100);
    c.dropVessel(b.id);
    expect(b.vessel.contents, isEmpty);
  });

  test('a full vessel refuses more', () {
    final c = LabController(content)..wearGoggles();
    final t = c.placeVessel('eq.test_tube', 600)!;
    var n = 0;
    while (c.addBottle(t, 'bottle.voda')) {
      n++;
    }
    expect(n, 3); // 30 ml tube, 10 ml per dose
    expect((c.line as SimpleLine).key, 'full');
  });

  test('every pair of shelf bottles gives a reaction or a line, never a crash', () {
    final bottles = [...content.reagents.values.where((r) => !r.later || r.storage != null)];
    for (final a in bottles) {
      for (final b in bottles) {
        final c = LabController(content, progress: withSamples())..wearGoggles();
        final v = c.placeVessel('eq.beaker', 600)!;
        c.addBottle(v, a.id);
        c.line = null;
        c.addBottle(v, b.id);
        tickFor(c, 3);
        final reacted = c.progress.discovered.isNotEmpty;
        final colored = c.vessels.any((t) => t.vessel.contents.isNotEmpty);
        expect(reacted || c.line != null || colored, isTrue, reason: '${a.id} + ${b.id}');
      }
    }
  });

  test('a warehouse sample puts a later bottle on the school shelf for good', () {
    final c = LabController(content);
    bool has(String id) => c.shelf(Shelf.school).any((b) => b.id == id);
    expect(has('bottle.h2so4_zr'), isFalse);
    c.progress.samples.add('h2so4');
    c.refreshShelf();
    expect(has('bottle.h2so4_zr'), isTrue);
    expect(c.supply.canTake(content.reagents['bottle.h2so4_zr']!, 1), isTrue);
    expect(has('bottle.olej'), isFalse); // not made by the Factory yet
  });

  test('burning sulphur in the hood sends a blueprint to the Factory', () {
    final c = LabController(content)..wearGoggles();
    final sent = <String>[];
    c.onBlueprint = sent.add;
    c.placeVessel('eq.burner', 1460);
    final v = c.placeVessel('eq.crucible', 1460)!;
    c.tapBottle('bottle.s');
    c.addBottle(v, 'bottle.s');
    while (c.burnerLevel < 3) {
      c.tapBurner();
    }
    tickFor(c, 20);
    expect(sent, ['rx.s_horeni']);
    expect(c.blueprintShown, 'rx.s_horeni');
  });

  test('the indicator paper shows the pH step; dry paper says so', () {
    final c = LabController(content)..wearGoggles();
    final v = c.placeVessel('eq.test_tube', 600)!;
    c.selectTool(LabTool.paper);
    c.tapVessel(v.id);
    expect(v.paperPh, isNull);
    expect((c.line as SimpleLine).key, 'paperDry');
    c.selectTool(LabTool.paper);
    c.tapBottle('bottle.ocet');
    c.addBottle(v, 'bottle.ocet');
    c.selectTool(LabTool.paper);
    c.tapVessel(v.id);
    expect(v.paperPh, 3);
    expect(c.paperColor(3), isNotNull);
  });

  test('the thermometer shows the lime getting hot', () {
    final c = LabController(content, progress: withSamples())..wearGoggles();
    final v = c.placeVessel('eq.beaker', 600)!;
    c.selectTool(LabTool.thermometer);
    c.tapVessel(v.id);
    expect(v.thermometer, isTrue);
    c.selectTool(LabTool.thermometer);
    c.tapBottle('bottle.cao');
    c.addBottle(v, 'bottle.cao');
    c.tapBottle('bottle.voda');
    c.addBottle(v, 'bottle.voda');
    tickFor(c, 5);
    expect(v.vessel.temperature, greaterThan(35));
  });

  test('the big show opens with the prediction star and takes nothing', () {
    final p = withSamples();
    final x = content.experiments['exp.sopka']!;
    expect(p.showUnlocked(x), isFalse);
    play('exp.sopka', progress: p, predictRight: false);
    expect(p.showUnlocked(x), isFalse);
    play('exp.sopka', progress: p);
    expect(p.showUnlocked(x), isTrue);
    final c = play('exp.sopka', progress: p, show: true);
    expect(c.result, isNotNull);
    expect(c.vessels.first.scale, greaterThan(2));
    expect(c.vessels.first.vessel.capacityMl, greaterThan(1000));
  });

  test('the unknown sample: tests on the table, one right answer', () {
    final c = LabController(content)..wearGoggles();
    c.startUnknown(DateTime(2027, 5, 4));
    final u = c.unknown!;
    for (final t in u.tests) {
      c.runUnknownTest(t);
    }
    tickFor(c, 5);
    expect(c.vessels.length, greaterThanOrEqualTo(u.tests.length - 1));
    final wrong = u.options.firstWhere((o) => o != u.answer);
    c.answerUnknown(wrong);
    expect(c.unknownRight, isFalse);
    expect(c.unknownSolvedToday, isFalse);
    c.answerUnknown(u.answer);
    expect(c.unknownRight, isTrue);
    expect(c.unknownSolvedToday, isTrue);
  });
}
