import 'package:chem_core/chem_core.dart';

import 'content_models.dart';
import 'loader.dart';

/// Result of [validate]: hard errors plus informational counts.
class ValidationReport {
  final List<Issue> errors = [];
  final List<String> notes = [];

  /// Record type → (reviewed, not reviewed). Informational only (DECISIONS §2.3).
  final Map<String, (int, int)> reviewed = {};
  int reactionCount = 0;
  int processCount = 0;

  bool get ok => errors.isEmpty;
}

final _hex = RegExp(r'^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$');
final _ghs = RegExp(r'^GHS0[1-9]$');

/// Checks content against §11 points 1–5 and 10. Points 6–9 arrive with
/// their milestones (M4, M2, M5).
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
    r.reactionCount++;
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
  }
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
        case StirStep(:final vessel) || IgniteStep(:final vessel):
          if (!x.equipment.contains(vessel)) err(x.id, 'step uses "$vessel" not in needs');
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
        if (!c.reactions.containsKey(su.rx)) err(x.id, 'success: unknown reaction "${su.rx}"');
      case 'detection':
        if (!c.detections.any((d) => d.id == su.detection)) {
          err(x.id, 'success: unknown detection "${su.detection}"');
        }
      case 'colors':
        if ((su.count ?? 0) < 2) err(x.id, 'success: colors needs count >= 2');
      default:
        err(x.id, 'success: unknown event "${su.event}"');
    }
    for (final k in x.rewardCards) {
      if (!c.cards.containsKey(k)) err(x.id, 'reward card "$k" missing');
    }
    if (x.safety == Safety.alarm) err(x.id, 'an experiment cannot be an alarm');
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
