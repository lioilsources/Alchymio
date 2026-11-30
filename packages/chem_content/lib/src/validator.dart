import 'package:chem_core/chem_core.dart';

import 'content_models.dart';
import 'game_reach.dart';
import 'loader.dart';

/// Result of [validate]: hard errors plus informational counts.
class ValidationReport {
  final List<Issue> errors = [];
  final List<String> notes = [];

  /// Record type → (reviewed, not reviewed). Informational only (DECISIONS §2.3).
  final Map<String, (int, int)> reviewed = {};

  /// Hand-written reactions (§8.3) and ones derived by rule families.
  int reactionCount = 0;
  int familyCount = 0;
  int reachableCards = 0;
  int processCount = 0;

  bool get ok => errors.isEmpty;
}

final _hex = RegExp(r'^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$');
final _ghs = RegExp(r'^GHS0[1-9]$');

/// Checks content against §11 points 1–5, 7, 8 (as changed by DECISIONS
/// §2.3) and 10. Points 6 and 9 arrive with their milestones (M4, M5).
ValidationReport validate(ChemContent c) {
  final r = ValidationReport()
    ..errors.addAll(c.loadIssues)
    ..errors.addAll(c.duplicates);
  void err(String id, String msg) => r.errors.add(Issue(c.fileOf[id] ?? '?', id, msg));

  bool isSubstance(String id) => c.substances.containsKey(id);
  bool isMaterial(String id) => c.materials.containsKey(id);
  bool isMatter(String id) => isSubstance(id) || isMaterial(id);

  // 1 + 4: substances.
  for (final s in c.substances.values) {
    final expectedId = Formula.idFor(s.formula.text);
    if (s.id != expectedId) err(s.id, 'id should be "$expectedId" for ${s.formula.text}');
    _names(s.id, s.names, err);
    if (!_hex.hasMatch(s.color)) err(s.id, 'color "${s.color}" is not #RRGGBB[AA]');
    if (s.aqColor != null && !_hex.hasMatch(s.aqColor!)) err(s.id, 'bad aq_color');
    for (final h in s.hazards) {
      if (!_ghs.hasMatch(h)) err(s.id, 'unknown hazard "$h"');
    }
    if (s.source.trim().isEmpty) err(s.id, 'missing source');
    if (s.acidEq != 0 && s.strength == null) err(s.id, 'acid_eq without strength');
    if (s.strength == Strength.weak && s.phStep == null) err(s.id, 'weak without ph_step');
    if (s.phStep != null && !phSteps.contains(s.phStep)) err(s.id, 'ph_step not in $phSteps');
    final ionic = {SubstanceClass.acid, SubstanceClass.base, SubstanceClass.salt}.contains(s.cls);
    if (ionic && s.soluble != Solubility.no && s.aq == null) {
      err(s.id, 'soluble ${s.cls.name} needs "aq" ions');
    }
    final aq = s.aq;
    if (aq != null) _checkIons(s, aq, err);
    final h = s.hydrateOf;
    if (h != null) {
      final base = c.substances[h];
      if (base == null) {
        err(s.id, 'hydrate_of: unknown "$h"');
      } else if (s.hydrateWater == 0 ||
          Formula.hillKey(s.formula.anhydrous) != Formula.hillKey(base.formula.composition)) {
        err(s.id, 'hydrate_of "$h" does not match the formula');
      }
    }
  }
  for (final m in c.materials.values) {
    _names(m.id, m.names, err);
    if (!m.id.startsWith('mat.')) err(m.id, 'material ids start with "mat."');
    if (!_hex.hasMatch(m.color)) err(m.id, 'bad color');
  }

  // 3: reagents.
  for (final b in c.reagents.values) {
    _names(b.id, b.names, err);
    b.perDose.forEach((id, n) {
      if (!isMatter(id)) err(b.id, 'per_dose: unknown "$id"');
    });
    final active = b.perDose.entries.where((e) => e.key != 'h2o').toList();
    if (active.length == 1 && active.single.value != 1) {
      err(b.id, 'a dose carries exactly 1 part of the active substance');
    }
  }

  // 2 + 3 + 4: reactions.
  Formula formulaOf(String id) => c.substances[id]!.formula;
  for (final x in c.reactions.values) {
    if (c.familyOf.containsKey(x.id)) {
      r.familyCount++;
    } else {
      r.reactionCount++;
    }
    var refsOk = true;
    for (final id in x.equation.ids) {
      if (isMaterial(id)) {
        err(x.id, '"$id" is a material; materials cannot be in an equation');
        refsOk = false;
      } else if (!isSubstance(id)) {
        err(x.id, 'unknown substance "$id"');
        refsOk = false;
      }
    }
    if (refsOk) {
      final diff = x.equation.imbalance(formulaOf);
      if (diff.isNotEmpty) {
        final parts = diff.entries.map((e) {
          final side = e.value > 0 ? 'right' : 'left';
          return '${e.key} ($side has ${e.value.abs()} more)';
        });
        err(x.id, 'not balanced: ${parts.join(', ')}');
      }
    }
    for (final cond in x.allConditions) {
      for (final k in cond.catalysts) {
        if (!isMatter(k)) err(x.id, 'unknown catalyst "$k"');
        if (x.equation.ids.contains(k)) err(x.id, 'catalyst "$k" is also a reactant');
      }
    }
    if (x.reverse != null && !x.reversible) err(x.id, 'reverse block without reversible');
    for (final f in x.fx) {
      if (!FxSpec.types.contains(f.type)) err(x.id, 'unknown fx "${f.type}"');
    }
    final card = c.cards[x.card];
    if (card == null) {
      err(x.id, 'card "${x.card}" missing');
    } else {
      if (!card.rx.contains(x.id)) err(x.id, 'card "${x.card}" does not list this reaction');
      if (x.simplified && card.simplification == null) {
        err(x.id, 'simplified, but card "${x.card}" does not admit it');
      }
    }
    if (x.safety == Safety.alarm && card != null && card.type != 'warning') {
      err(x.id, 'alarm reaction needs a warning card');
    }
  }

  // 2 + 3: processes.
  for (final p in c.processes.values) {
    r.processCount++;
    if (!p.nominal) err(p.id, 'process must have "nominal": true');
    for (final id in [...p.inputs.keys, ...p.outputs.keys]) {
      if (!isMatter(id) && !c.reagents.containsKey(id)) err(p.id, 'unknown "$id"');
    }
    final card = c.cards[p.card];
    if (card == null) {
      err(p.id, 'card "${p.card}" missing');
    } else if (card.simplification == null) {
      err(p.id, 'card "${p.card}" must admit the simplification');
    }
  }

  // 3: cards and the rest.
  for (final k in c.cards.values) {
    _names(k.id, k.kidName, err);
    _names(k.id, k.name, err);
    if (!Card.types.contains(k.type)) err(k.id, 'unknown card type "${k.type}"');
    for (final id in k.rx) {
      if (!c.reactions.containsKey(id)) err(k.id, 'unknown reaction "$id"');
    }
    if (k.process != null && !c.processes.containsKey(k.process)) {
      err(k.id, 'unknown process "${k.process}"');
    }
    if (k.type == 'substance' && !isMatter(k.subject ?? '')) {
      err(k.id, 'substance card needs a known "substance"');
    }
    if (k.type == 'equipment' && !c.equipment.containsKey(k.subject)) {
      err(k.id, 'equipment card needs a known "equipment"');
    }
    for (final d in k.why.keys) {
      if (!Card.depths.contains(d)) err(k.id, 'unknown why depth "$d"');
    }
    for (final id in k.related) {
      if (!c.cards.containsKey(id)) err(k.id, 'related card "$id" missing');
    }
  }

  // 6: the unlock graph, Factory and LAB together, from the start state.
  final game = GameReach.of(c);
  final released = c.releasedChapters;
  for (final k in c.factory.contracts) {
    if (k.chapter <= released && !game.contractsDone.contains(k.id)) {
      final missing = k.wants.keys.where((s) => !game.factoryMakes.contains(s));
      r.errors.add(
        Issue(
          'factory.json',
          k.id,
          'point 6: contract never opens'
              '${missing.isEmpty ? ' (an earlier one blocks it)' : ': cannot make ${missing.join(', ')}'}',
        ),
      );
    }
  }
  for (final m in c.machines.values) {
    if (m.chapter <= released && !game.unlocks.contains(m.id)) {
      err(m.id, 'point 6: machine of chapter ${m.chapter} is never unlocked');
    }
  }
  for (final x in c.experiments.values) {
    if (!game.experiments.contains(x.id)) {
      final missing = [
        ...x.bottles.where((b) => !game.bottles.contains(b)),
        ...x.equipment.where((q) => !game.tools.contains(q)),
      ];
      err(x.id, 'point 6: experiment never playable, missing ${missing.join(', ')}');
    }
  }
  for (final b in c.reagents.values) {
    if (b.storage != null && !game.bottles.contains(b.id)) {
      err(b.id, 'point 6: the Factory never makes "${b.storage}" for this bottle');
    }
  }
  for (final k in c.cards.values) {
    if (k.type == 'machine' && c.machines[k.subject] == null) {
      err(k.id, 'machine card for unknown "${k.subject}"');
    }
  }
  // Every released product has a card, an experiment and a contract (§14 M4);
  // where the plan's chemistry offers no LAB experiment it is listed only.
  final wanted = {
    for (final k in c.factory.contracts)
      if (k.chapter <= released) ...k.wants.keys,
  };
  for (final s in wanted.toList()..sort()) {
    final card = c.cards.values.any((k) => k.type == 'substance' && k.subject == s);
    if (!card) err(s, 'point 6: product without a substance card');
    final inLab = c.experiments.values.any((x) {
      final bottles = x.bottles.map((b) => c.reagents[b]!).toList();
      if (bottles.any((b) => b.perDose.containsKey(s))) return true;
      final rx = c.reactions[x.success.rx];
      return rx != null && rx.equation.ids.contains(s);
    });
    if (!inLab) r.notes.add('product $s has no LAB experiment');
  }

  // 9: rule families. Derived reactions went through points 2–4 above with
  // the hand-written ones; pairs without a product in the data are listed.
  for (final id in c.familyOf.keys) {
    for (final s in c.reactions[id]!.equation.ids) {
      if (!c.substances.containsKey(s)) err(id, 'point 9: product "$s" missing');
    }
  }
  for (final p in c.familySkipped) {
    r.notes.add('family pair left out: $p');
  }

  // Molecule drawings (§14 M6): the atoms are exactly the formula.
  c.molecules.forEach((id, m) {
    final sub = c.substances[id];
    if (sub == null) {
      r.errors.add(Issue('molecules.json', id, 'unknown substance'));
    } else if (Formula.hillKey(m.composition) != Formula.hillKey(sub.formula.composition)) {
      r.errors.add(
        Issue(
          'molecules.json',
          id,
          'atoms ${Formula.hillKey(m.composition)} differ from ${sub.formula.text}',
        ),
      );
    }
    for (final b in m.bonds) {
      if (b.a >= m.atoms.length || b.b >= m.atoms.length || b.order < 1 || b.order > 3) {
        r.errors.add(Issue('molecules.json', id, 'bad bond'));
      }
    }
  });

  // 11 (§14 M6): every biome brings at least five reactions, cards and
  // experiments of its own, all reachable in the game.
  for (final m in c.factory.maps.values) {
    if (m.unlock == null) continue;
    final mr = game.maps[m.id]!;
    if (!game.mapOpen(m)) err(m.id, 'point 11: biome never opens');
    final exps = [
      for (final x in c.experiments.values)
        if (x.unlock == m.unlock) x,
    ];
    for (final id in m.ownReactions) {
      if (!c.reactions.containsKey(id)) {
        err(m.id, 'point 11: unknown own reaction "$id"');
        continue;
      }
      final used =
          mr.recipes.contains(id) ||
          exps.any((x) => x.success.rx == id && game.experiments.contains(x.id));
      if (!used) {
        err(m.id, 'point 11: own reaction $id is neither a recipe here nor its experiment');
      }
    }
    for (final id in m.ownCards) {
      if (!c.cards.containsKey(id)) {
        err(m.id, 'point 11: unknown own card "$id"');
      } else if (!game.cards.contains(id)) {
        err(m.id, 'point 11: own card $id is never unlocked');
      }
    }
    if (m.ownReactions.length < 5) err(m.id, 'point 11: fewer than 5 own reactions');
    if (m.ownCards.length < 5) err(m.id, 'point 11: fewer than 5 own cards');
    if (exps.length < 5) err(m.id, 'point 11: fewer than 5 own experiments');
    for (final k in c.factory.contractsOf(m.id)) {
      if (!mr.done.contains(k.id)) {
        final missing = k.wants.keys.where((s) => !mr.makes.contains(s));
        err(k.id, 'point 11: biome contract never done: ${missing.join(', ')}');
      }
    }
  }

  // 7: cs and en texts for everything the released build can unlock.
  final reach = game;
  for (final id in reach.cards) {
    final k = c.cards[id];
    if (k == null) {
      err(id, 'reachable card missing');
      continue;
    }
    void need(String field, L10n? t) {
      if (t == null) {
        err(id, 'point 7: missing "$field"');
      } else {
        _names(id, t, (i, m) => err(i, 'point 7: $field: $m'));
      }
    }

    need('hint', k.hint);
    need('where', k.where);
    if (const {'substance', 'equipment', 'machine', 'concept'}.contains(k.type)) {
      need('about', k.about);
    } else {
      for (final d in Card.depths) {
        need('why.$d', k.why[d]);
      }
    }
  }
  r.reachableCards = reach.cards.length;
  for (final i in c.indicators) {
    if (!isMatter(i.carrier)) err(i.id, 'unknown carrier "${i.carrier}"');
    if (!phSteps.every(i.colors.containsKey)) err(i.id, 'needs a colour for every pH step');
  }
  for (final d in c.detections) {
    for (final id in d.needs) {
      if (!isMatter(id)) err(d.id, 'unknown "$id"');
    }
    if (!c.cards.containsKey(d.card)) err(d.id, 'card "${d.card}" missing');
  }
  for (final n in c.nonReactions) {
    for (final id in n.needs) {
      if (!isMatter(id)) err(n.id, 'unknown "$id"');
    }
    _names(n.id, n.why, err);
  }

  // 3: equipment and experiments.
  for (final q in c.equipment.values) {
    _names(q.id, q.names, err);
    if (!{'vessel', 'tool'}.contains(q.kind)) err(q.id, 'kind must be vessel or tool');
    if (q.isVessel && q.capacityMl == null) err(q.id, 'vessel needs capacity_ml');
    if (!{'burner', 'stand', 'flame'}.contains(q.heat)) {
      err(q.id, 'heat must be burner, stand or flame');
    }
  }
  for (final x in c.experiments.values) {
    _names(x.id, x.title, err);
    for (final q in x.equipment) {
      if (!c.equipment.containsKey(q)) err(x.id, 'unknown equipment "$q"');
    }
    for (final b in x.bottles) {
      if (!c.reagents.containsKey(b)) err(x.id, 'unknown bottle "$b"');
    }
    var predicts = 0;
    for (var i = 0; i < x.steps.length; i++) {
      final s = x.steps[i];
      switch (s) {
        case AddStep(:final what, :final to):
          if (!x.bottles.contains(what)) err(x.id, 'step adds "$what" not in needs.bottles');
          if (!x.equipment.contains(to)) err(x.id, 'step uses "$to" not in needs.equipment');
          if (c.equipment[to]?.isVessel == false) err(x.id, '"$to" is not a vessel');
        case StirStep(:final vessel) ||
            IgniteStep(:final vessel) ||
            HeatStep(:final vessel) ||
            DryStep(:final vessel) ||
            FlameStep(:final vessel) ||
            BalloonStep(:final vessel) ||
            MeasureStep(:final vessel) ||
            DipStep(:final vessel) ||
            FunnelStep(:final vessel) ||
            DistilStep(:final vessel) ||
            CurrentStep(:final vessel):
          if (!x.equipment.contains(vessel)) err(x.id, 'step uses "$vessel" not in needs');
          if (s is BalloonStep && !x.equipment.contains('eq.balloon')) {
            err(x.id, 'needs eq.balloon');
          }
          if (s is FlameStep && c.equipment[vessel]?.heat != 'flame') {
            err(x.id, '"$vessel" cannot be held in the flame');
          }
          if ((s is HeatStep || s is DryStep) && !x.equipment.contains('eq.burner')) {
            err(x.id, 'heating needs eq.burner');
          }
          if (s is MeasureStep && !x.equipment.contains('eq.thermometer')) {
            err(x.id, 'needs eq.thermometer');
          }
          if (s is DipStep && !x.equipment.contains('eq.ph_paper')) err(x.id, 'needs eq.ph_paper');
          for (final (kind, tool) in [
            (s is FunnelStep, 'eq.funnel'),
            (s is DistilStep, 'eq.distillation'),
          ]) {
            if (kind && !x.equipment.contains(tool)) err(x.id, 'needs $tool');
          }
          if (s is CurrentStep && vessel != 'eq.hofmann') err(x.id, 'current runs in eq.hofmann');
        case BuretteStep(:final what, :final to):
          if (!x.bottles.contains(what)) err(x.id, 'burette uses "$what" not in needs.bottles');
          if (!x.equipment.contains(to) || !x.equipment.contains('eq.burette')) {
            err(x.id, 'burette step needs eq.burette and "$to"');
          }
        case PourStep(:final from, :final to):
          for (final v in [from, to]) {
            if (!x.equipment.contains(v)) err(x.id, 'step uses "$v" not in needs');
          }
        case HourglassStep():
          if (!x.equipment.contains('eq.hourglass')) err(x.id, 'needs eq.hourglass');
        case PredictStep(:final options, :final answer):
          predicts++;
          if (i != x.steps.length - 2) err(x.id, 'prediction must come before the last step');
          if (options.length != 3) err(x.id, 'prediction needs three options');
          if (answer < 0 || answer >= options.length) err(x.id, 'answer out of range');
          for (final o in options) {
            if (!predictOptions.contains(o)) err(x.id, 'unknown prediction option "$o"');
          }
      }
    }
    if (predicts != 1) err(x.id, 'needs exactly one prediction');
    final su = x.success;
    switch (su.event) {
      case 'reaction':
        final rx = c.reactions[su.rx];
        if (rx == null) err(x.id, 'success: unknown reaction "${su.rx}"');
        if (su.reverse && rx?.reverse == null) err(x.id, 'success: ${su.rx} has no reverse');
      case 'detection':
        if (!c.detections.any((d) => d.id == su.detection)) {
          err(x.id, 'success: unknown detection "${su.detection}"');
        }
      case 'colors':
        if ((su.count ?? 0) < 2) err(x.id, 'success: colors needs count >= 2');
      case 'dried':
        if (!isMatter(su.substance ?? '')) err(x.id, 'success: unknown "${su.substance}"');
        if (!x.equipment.contains(su.vessel)) err(x.id, 'success: "${su.vessel}" not in needs');
      case 'filtered':
        if (!isMatter(su.substance ?? '')) err(x.id, 'success: unknown "${su.substance}"');
        if (!x.equipment.contains('eq.funnel')) err(x.id, 'success: filtered needs eq.funnel');
      case 'distilled':
        if (!isMatter(su.substance ?? '')) err(x.id, 'success: unknown "${su.substance}"');
        if (!x.equipment.contains('eq.distillation')) {
          err(x.id, 'success: distilled needs eq.distillation');
        }
      case 'flames':
        if ((su.count ?? 0) < 2) err(x.id, 'success: flames needs count >= 2');
      case 'papers':
        if ((su.count ?? 0) < 2) err(x.id, 'success: papers needs count >= 2');
        if (!x.equipment.contains('eq.ph_paper')) err(x.id, 'success: papers needs eq.ph_paper');
      case 'balloon':
        if (!isMatter(su.substance ?? '')) err(x.id, 'success: unknown gas "${su.substance}"');
        if ((su.min ?? 0) <= 0) err(x.id, 'success: balloon needs min > 0');
      default:
        err(x.id, 'success: unknown event "${su.event}"');
    }
    for (final k in x.rewardCards) {
      if (!c.cards.containsKey(k)) err(x.id, 'reward card "$k" missing');
    }
    if (x.safety == Safety.alarm) err(x.id, 'an experiment cannot be an alarm');

    // 8 (DECISIONS §2.3): home_ok needs a separate home guide in cs and en;
    // `home_reviewed` only decides whether the app shows it.
    final home = x.home;
    if (x.safety == Safety.home_ok) {
      final g = home == null ? null : c.homeGuides[home];
      if (g == null) {
        err(x.id, 'point 8: home_ok needs a home guide (home.json)');
      } else {
        if (g.experiment != x.id) err(g.id, 'home guide points to "${g.experiment}"');
        for (final part in [g.items, g.steps, g.safety]) {
          for (final lang in const ['cs', 'en']) {
            if ((part[lang] ?? const []).isEmpty) err(g.id, 'point 8: missing $lang lines');
          }
        }
      }
    } else if (home != null || x.homeReviewed) {
      err(x.id, 'point 8: only home_ok experiments may have a home guide');
    }
  }
  for (final g in c.homeGuides.values) {
    if (!c.experiments.containsKey(g.experiment)) err(g.id, 'unknown experiment "${g.experiment}"');
  }
  if (c.elements.length != 118) {
    r.errors.add(Issue('elements.json', '-', 'expected 118 elements, got ${c.elements.length}'));
  }
  for (final e in c.elements.values) {
    _names(e.symbol, e.names, (i, m) => r.errors.add(Issue('elements.json', i, m)));
  }

  // 5: every Factory recipe runs in a machine that can meet its conditions.
  for (final m in c.machines.values) {
    _names(m.id, m.names, err);
    for (final rec in m.recipes) {
      if (rec.process != null) {
        if (!c.processes.containsKey(rec.process)) err(m.id, 'unknown process "${rec.process}"');
        continue;
      }
      final x = c.reactions[rec.rx];
      if (x == null) {
        err(m.id, 'unknown reaction "${rec.rx}"');
        continue;
      }
      final sets = rec.reverse ? [if (x.reverse != null) x.reverse!.conditions] : x.allConditions;
      if (rec.reverse && x.reverse == null) {
        err(m.id, '${x.id} has no reverse direction');
        continue;
      }
      final fits = sets.any((s) => m.caps.containsAll(requiredCaps(s)));
      if (!fits) {
        final need = sets.map((s) => requiredCaps(s).difference(m.caps).join('+')).join(' or ');
        err(m.id, '${x.id} needs caps it lacks: $need');
      }
    }
  }

  // 3 for the Factory: parts, maps, givers, contracts and what they unlock.
  final f = c.factory;
  void ferr(String id, String msg) => r.errors.add(Issue('factory.json', id, msg));
  final unlockable = <String>{
    ...c.machines.keys,
    ...f.parts.keys,
    for (final m in f.maps.values) ...m.depositUnlocks.values,
    for (final m in f.maps.values)
      for (final p in m.plots)
        if (p.unlock != null) p.unlock!,
    for (var k = 1; k <= 10; k++) 'chapter.$k',
    for (final x in c.reactions.values) ...x.conditions.catalysts.map((k) => 'cat.$k'),
    for (final m in f.maps.values)
      if (m.unlock != null) m.unlock!,
  };
  for (final u in f.startUnlocks) {
    if (!unlockable.contains(u)) ferr('start_unlocks', 'unknown "$u"');
  }
  for (final m in f.maps.values) {
    for (final u in m.startUnlocks ?? const <String>{}) {
      if (!unlockable.contains(u)) ferr(m.id, 'start_unlocks: unknown "$u"');
    }
    m.extract.forEach((mach, what) {
      if (!c.machines.containsKey(mach)) ferr(m.id, 'extract: unknown machine "$mach"');
      if (!isMatter(what)) ferr(m.id, 'extract: unknown "$what"');
    });
    m.soils.forEach((k, sub) {
      if (!isMatter(sub)) ferr(m.id, 'soil "$k" is unknown "$sub"');
      if (m.deposits.containsKey(k)) ferr(m.id, 'tile "$k" is both soil and deposit');
    });
    if (!const {'earth', 'mars'}.contains(m.look)) ferr(m.id, 'unknown look "${m.look}"');
  }
  for (final x in c.experiments.values) {
    if (x.unlock != null && !unlockable.contains(x.unlock)) {
      err(x.id, 'needs unknown unlock "${x.unlock}"');
    }
  }
  for (final mach in c.machines.values) {
    for (final rec in mach.recipes) {
      for (final mp in rec.maps ?? const <String>[]) {
        if (!f.maps.containsKey(mp)) err(mach.id, 'recipe on unknown map "$mp"');
      }
    }
  }
  for (final p in f.parts.values) {
    _names(p.id, p.names, ferr);
    if (!FactoryPart.kinds.contains(p.kind)) ferr(p.id, 'unknown kind "${p.kind}"');
  }
  for (final m in f.maps.values) {
    _names(m.id, m.names, ferr);
    if (m.rows.any((row) => row.length != m.width)) ferr(m.id, 'rows differ in length');
    for (final row in m.rows) {
      for (final ch in row.split('')) {
        if (!'.~#'.contains(ch) && !m.deposits.containsKey(ch) && !m.soils.containsKey(ch)) {
          ferr(m.id, 'unknown tile "$ch"');
        }
      }
    }
    m.deposits.forEach((k, sub) {
      if (!isMatter(sub)) ferr(m.id, 'deposit "$k" is unknown "$sub"');
    });
    final (sx, sy) = m.storageAt;
    for (var y = sy; y < sy + 3; y++) {
      for (var x = sx; x < sx + 3; x++) {
        if (y >= m.plots.first.height || x >= m.buildWidth || m.rows[y][x] != '.') {
          ferr(m.id, 'warehouse must stand on ground inside the plot');
        }
      }
    }
  }
  for (final g in f.givers.values) {
    _names(g.id, g.names, ferr);
    if (!_hex.hasMatch(g.color)) ferr(g.id, 'bad color');
  }
  final contractIds = <String>{};
  for (final k in f.contracts) {
    if (!contractIds.add(k.id)) ferr(k.id, 'duplicate contract');
    if (!f.givers.containsKey(k.giver)) ferr(k.id, 'unknown giver "${k.giver}"');
    if (k.map != null && !f.maps.containsKey(k.map)) ferr(k.id, 'unknown map "${k.map}"');
    k.wants.forEach((sub, n) {
      if (!isMatter(sub)) ferr(k.id, 'wants unknown "$sub"');
      if (n <= 0) ferr(k.id, 'wants a positive amount');
    });
    for (final u in k.unlock) {
      if (!unlockable.contains(u)) ferr(k.id, 'unlocks unknown "$u"');
    }
  }
  for (final m in c.machines.values) {
    final e = m.extract;
    if (e != null && e.what != 'deposit' && e.what != 'soil' && !isMatter(e.what)) {
      err(m.id, 'extracts unknown "${e.what}"');
    }
  }

  // 10: nothing from forbidden.json.
  final banned = {for (final f in c.forbiddenFormulas) _hillOrNull(f): f}..remove(null);
  for (final s in c.substances.values) {
    final key = Formula.hillKey(s.formula.composition);
    if (banned.containsKey(key)) err(s.id, 'forbidden formula ${banned[key]}');
  }
  final words = [
    for (final n in c.forbiddenNames)
      (
        n,
        RegExp(
          '(?<![\\p{L}\\p{N}])${RegExp.escape(n)}(?![\\p{L}\\p{N}])',
          caseSensitive: false,
          unicode: true,
        ),
      ),
  ];
  c.raw.forEach((file, json) {
    if (file == 'forbidden.json') return;
    _strings(json, '', (path, text) {
      for (final (n, re) in words) {
        if (re.hasMatch(text)) r.errors.add(Issue(file, path, 'forbidden term "$n"'));
      }
    });
  });

  // Informational: review state per type (does not fail the build).
  void count(String type, Iterable<bool> flags) {
    final list = flags.toList();
    final yes = list.where((f) => f).length;
    r.reviewed[type] = (yes, list.length - yes);
  }

  count('substances', c.substances.values.map((s) => s.reviewed));
  count('materials', c.materials.values.map((s) => s.reviewed));
  count('reagents', c.reagents.values.map((s) => s.reviewed));
  count('reactions', c.reactions.values.map((s) => s.reviewed));
  count('cards', c.cards.values.map((s) => s.reviewed));
  count(
    'home guides',
    c.experiments.values.where((x) => x.home != null).map((x) => x.homeReviewed),
  );
  return r;
}

void _names(String id, L10n names, void Function(String, String) err) {
  for (final lang in const ['cs', 'en']) {
    if ((names[lang] ?? '').trim().isEmpty) err(id, 'missing $lang text');
  }
}

void _checkIons(Substance s, IonSpec aq, void Function(String, String) err) {
  try {
    final cat = Ion.parse(aq.cation);
    final an = Ion.parse(aq.anion);
    final (nc, na) = aq.n;
    if (cat.charge <= 0 || an.charge >= 0) err(s.id, 'aq: cation must be +, anion -');
    if (cat.charge * nc + an.charge * na != 0) err(s.id, 'aq: charges do not cancel');
    final sum = <String, int>{};
    void add(Composition comp, int k) => comp.forEach((el, n) => sum[el] = (sum[el] ?? 0) + n * k);
    add(cat.formula.composition, nc);
    add(an.formula.composition, na);
    if (Formula.hillKey(sum) != Formula.hillKey(s.formula.anhydrous)) {
      err(
        s.id,
        'aq: ions give ${Formula.hillKey(sum)}, formula is ${Formula.hillKey(s.formula.anhydrous)}',
      );
    }
  } on ChemParseException catch (e) {
    err(s.id, 'aq: ${e.message}');
  }
}

String? _hillOrNull(String f) {
  try {
    return Formula.hillKey(Formula.parse(f).composition);
  } on ChemParseException {
    return null;
  }
}

void _strings(Object? node, String path, void Function(String, String) visit) {
  if (node is String) {
    visit(path, node);
  } else if (node is Map) {
    final id = node['id'];
    final base = id is String ? id : path;
    node.forEach((k, v) => _strings(v, id is String ? '$base.$k' : '$path.$k', visit));
  } else if (node is List) {
    for (var i = 0; i < node.length; i++) {
      _strings(node[i], '$path[$i]', visit);
    }
  }
}
