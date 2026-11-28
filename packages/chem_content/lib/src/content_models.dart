import 'package:chem_core/chem_core.dart';

Map<String, String> _l10n(Object? v, String key) {
  if (v is! Map) throw RecordException('field "$key" must be {cs, en}');
  return v.map((k, val) => MapEntry(k as String, val as String));
}

String _str(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v is! String) throw RecordException('field "$key" missing or not a String');
  return v;
}

/// A Lexikon card (§7). Texts for the "why" depths arrive in M2.
class Card {
  Card({
    required this.id,
    required this.type,
    required this.kidName,
    required this.name,
    this.rx = const [],
    this.process,
    this.simplification,
    this.reviewed = false,
  });
  final String id;
  final String type;
  final L10n kidName;
  final L10n name;
  final List<String> rx;
  final String? process;

  /// What the game simplifies, stated openly (U1).
  final L10n? simplification;
  final bool reviewed;

  static const types = {'spell', 'warning', 'process'};

  factory Card.fromJson(Map<String, Object?> j) => Card(
    id: _str(j, 'id'),
    type: _str(j, 'type'),
    kidName: _l10n(j['kid_name'], 'kid_name'),
    name: _l10n(j['name'], 'name'),
    rx: ((j['rx'] as List<Object?>?) ?? const []).cast<String>().toList(),
    process: j['process'] as String?,
    simplification: j['simplification'] == null
        ? null
        : _l10n(j['simplification'], 'simplification'),
    reviewed: j['reviewed'] as bool? ?? false,
  );
}

/// A Factory recipe: a reaction (optionally in reverse) or a process.
class Recipe {
  Recipe({this.rx, this.process, this.reverse = false, required this.cycle});
  final String? rx;
  final String? process;
  final bool reverse;
  final int cycle;

  factory Recipe.fromJson(Map<String, Object?> j) {
    final rx = j['rx'] as String?;
    final process = j['process'] as String?;
    if ((rx == null) == (process == null)) {
      throw RecordException('recipe needs exactly one of "rx" or "process"');
    }
    return Recipe(
      rx: rx,
      process: process,
      reverse: j['dir'] == 'reverse',
      cycle: j['cycle'] as int? ?? 20,
    );
  }
}

/// A Factory machine (§5.4). Ports, power and cost arrive in M3.
class Machine {
  Machine({
    required this.id,
    required this.names,
    required this.size,
    required this.caps,
    required this.chapter,
    required this.recipes,
  });
  final String id;
  final L10n names;
  final (int, int) size;
  final Set<String> caps;
  final int chapter;
  final List<Recipe> recipes;

  factory Machine.fromJson(Map<String, Object?> j) {
    final size = (j['size'] as List<Object?>).cast<int>();
    return Machine(
      id: _str(j, 'id'),
      names: _l10n(j['names'], 'names'),
      size: (size[0], size[1]),
      caps: ((j['caps'] as List<Object?>?) ?? const []).cast<String>().toSet(),
      chapter: j['chapter'] as int,
      recipes: ((j['recipes'] as List<Object?>?) ?? const [])
          .map((r) => Recipe.fromJson((r as Map).cast<String, Object?>()))
          .toList(),
    );
  }
}

/// Capabilities a machine needs to meet one set of conditions (§5.6).
/// `hood` is a LAB-only rule and maps to nothing.
Set<String> requiredCaps(Conditions c) => {
  if (c.medium == Medium.aq) 'liquid',
  if (c.temp == TempLevel.warm || c.temp == TempLevel.hot) 'heat',
  if (c.temp == TempLevel.flame) 'flame',
  if (c.temp == TempLevel.furnace) 'furnace',
  if (c.catalysts.isNotEmpty) 'catalyst_slot',
  if (c.ignite) 'ignite',
  if (c.current) 'current',
  if (c.pressure) 'pressure',
  if (c.melt) 'melt',
};

/// A piece of LAB equipment (§6.2).
class Equipment {
  Equipment({
    required this.id,
    required this.names,
    required this.kind,
    this.capacityMl,
    required this.milestone,
  });
  final String id;
  final L10n names;

  /// `vessel` or `tool`.
  final String kind;
  final double? capacityMl;
  final String milestone;

  bool get isVessel => kind == 'vessel';

  factory Equipment.fromJson(Map<String, Object?> j) => Equipment(
    id: _str(j, 'id'),
    names: _l10n(j['names'], 'names'),
    kind: _str(j, 'kind'),
    capacityMl: (j['capacity_ml'] as num?)?.toDouble(),
    milestone: _str(j, 'milestone'),
  );
}

/// One step of a catalogue experiment; it ticks itself from engine events.
sealed class ExperimentStep {
  const ExperimentStep();

  factory ExperimentStep.fromJson(Map<String, Object?> j) {
    final p = j['predict'];
    if (p is Map) {
      return PredictStep(
        (p['options'] as List<Object?>).cast<String>().toList(),
        p['answer'] as int,
      );
    }
    return switch (j['do']) {
      'add' => AddStep(_str(j, 'what'), _str(j, 'to'), (j['min'] as num).toDouble()),
      'stir' => StirStep(_str(j, 'in')),
      'ignite' => IgniteStep(_str(j, 'at')),
      _ => throw RecordException('unknown step ${j['do']}'),
    };
  }
}

/// Add at least [min] doses of bottle [what] into a vessel of kind [to].
class AddStep extends ExperimentStep {
  const AddStep(this.what, this.to, this.min);
  final String what;
  final String to;
  final double min;
}

class StirStep extends ExperimentStep {
  const StirStep(this.vessel);
  final String vessel;
}

class IgniteStep extends ExperimentStep {
  const IgniteStep(this.vessel);
  final String vessel;
}

/// "What do you think will happen?" — three picture options (§6.7).
class PredictStep extends ExperimentStep {
  const PredictStep(this.options, this.answer);
  final List<String> options;
  final int answer;
}

/// How an experiment is won.
class Success {
  Success({required this.event, this.rx, this.detection, this.count, this.phMax});

  /// `reaction`, `detection` or `colors` (that many vessels with distinct colours).
  final String event;
  final String? rx;
  final String? detection;
  final int? count;
  final int? phMax;

  factory Success.fromJson(Map<String, Object?> j) => Success(
    event: _str(j, 'event'),
    rx: j['rx'] as String?,
    detection: j['id'] as String?,
    count: j['count'] as int?,
    phMax: j['ph_max'] as int?,
  );
}

/// A catalogue experiment (§6.6, §8.4).
class Experiment {
  Experiment({
    required this.id,
    required this.stars,
    required this.title,
    required this.equipment,
    required this.bottles,
    required this.steps,
    required this.success,
    required this.rewardCards,
    required this.rewardStars,
    required this.safety,
    required this.homeReviewed,
  });
  final String id;
  final int stars;
  final L10n title;
  final List<String> equipment;
  final List<String> bottles;
  final List<ExperimentStep> steps;
  final Success success;
  final List<String> rewardCards;
  final int rewardStars;
  final Safety safety;

  /// "Try at home" is offered only when an adult checked the home guide
  /// (DECISIONS §2.3).
  final bool homeReviewed;

  factory Experiment.fromJson(Map<String, Object?> j) {
    final needs = (j['needs'] as Map).cast<String, Object?>();
    final rewards = (j['rewards'] as Map).cast<String, Object?>();
    return Experiment(
      id: _str(j, 'id'),
      stars: j['stars'] as int,
      title: _l10n(j['title'], 'title'),
      equipment: (needs['equipment'] as List<Object?>).cast<String>().toList(),
      bottles: (needs['bottles'] as List<Object?>).cast<String>().toList(),
      steps: (j['steps'] as List<Object?>)
          .map((s) => ExperimentStep.fromJson((s as Map).cast<String, Object?>()))
          .toList(),
      success: Success.fromJson((j['success'] as Map).cast<String, Object?>()),
      rewardCards: ((rewards['cards'] as List<Object?>?) ?? const []).cast<String>().toList(),
      rewardStars: rewards['stars'] as int? ?? 0,
      safety: Safety.values.firstWhere(
        (s) => s.name == j['safety'],
        orElse: () => throw RecordException('bad safety ${j['safety']}'),
      ),
      homeReviewed: j['home_reviewed'] as bool? ?? false,
    );
  }
}

/// Picture options a prediction may offer; the app draws each one.
const predictOptions = {
  'fx.nothing', 'fx.foam', 'fx.bubbles', 'fx.color', 'fx.colors', 'fx.flame', //
  'fx.blue', 'fx.red', 'fx.pink', 'fx.clear', 'fx.bang', 'fx.copper', 'fx.boil',
};
