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

/// A Lexikon card (§7). Element cards are not stored; they come from
/// `elements.json` and the substances that contain the element.
class Card {
  Card({
    required this.id,
    required this.type,
    required this.kidName,
    required this.name,
    this.rx = const [],
    this.process,
    this.subject,
    this.simplification,
    this.hint,
    this.why = const {},
    this.about,
    this.where,
    this.related = const [],
    this.labEvent,
    this.reviewed = false,
  });
  final String id;
  final String type;
  final L10n kidName;
  final L10n name;
  final List<String> rx;
  final String? process;

  /// The substance (`substance` cards) or equipment (`equipment` cards).
  final String? subject;

  /// What the game simplifies, stated openly (U1).
  final L10n? simplification;

  /// Shown on the silhouette before unlocking; nudges, never solves (§7.3).
  final L10n? hint;

  /// "Why it happens" in three depths: wizard, apprentice, master (§7.2).
  final Map<String, L10n> why;

  /// Short description for substance and equipment cards.
  final L10n? about;

  /// "Where you meet it" (§7.2).
  final L10n? where;
  final List<String> related;

  /// A LAB event that unlocks the card at the free table (`dried`).
  final String? labEvent;
  final bool reviewed;

  static const types = {'spell', 'warning', 'process', 'substance', 'equipment'};
  static const depths = ['wizard', 'apprentice', 'master'];

  factory Card.fromJson(Map<String, Object?> j) {
    L10n? opt(String k) => j[k] == null ? null : _l10n(j[k], k);
    final why = (j['why'] as Map?)?.cast<String, Object?>() ?? const {};
    return Card(
      id: _str(j, 'id'),
      type: _str(j, 'type'),
      kidName: _l10n(j['kid_name'], 'kid_name'),
      name: _l10n(j['name'], 'name'),
      rx: ((j['rx'] as List<Object?>?) ?? const []).cast<String>().toList(),
      process: j['process'] as String?,
      subject: (j['substance'] ?? j['equipment']) as String?,
      simplification: opt('simplification'),
      hint: opt('hint'),
      why: {for (final e in why.entries) e.key: _l10n(e.value, 'why.${e.key}')},
      about: opt('about'),
      where: opt('where'),
      related: ((j['related'] as List<Object?>?) ?? const []).cast<String>().toList(),
      labEvent: j['lab_event'] as String?,
      reviewed: j['reviewed'] as bool? ?? false,
    );
  }
}

/// One element of the periodic table (names only; masses live in chem_core).
class ElementInfo {
  ElementInfo(this.z, this.symbol, this.names);
  final int z;
  final String symbol;
  final L10n names;

  factory ElementInfo.fromJson(Map<String, Object?> j) =>
      ElementInfo(j['z'] as int, _str(j, 'symbol'), _l10n(j['names'], 'names'));
}

/// "Try at home with an adult": a separate text, not the game steps
/// (DECISIONS §2.3). Shown only when the experiment has `home_reviewed`.
class HomeGuide {
  HomeGuide({
    required this.id,
    required this.experiment,
    required this.items,
    required this.steps,
    required this.safety,
  });
  final String id;
  final String experiment;

  /// Language → list of lines.
  final Map<String, List<String>> items;
  final Map<String, List<String>> steps;
  final Map<String, List<String>> safety;

  factory HomeGuide.fromJson(Map<String, Object?> j) {
    Map<String, List<String>> lines(String k) {
      final v = j[k];
      if (v is! Map) throw RecordException('field "$k" must be {cs: [..], en: [..]}');
      return v.map((l, x) => MapEntry(l as String, (x as List<Object?>).cast<String>().toList()));
    }

    return HomeGuide(
      id: _str(j, 'id'),
      experiment: _str(j, 'experiment'),
      items: lines('items'),
      steps: lines('steps'),
      safety: lines('safety'),
    );
  }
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
    this.heat = 'burner',
    this.solidsOnly = false,
    required this.milestone,
  });
  final String id;
  final L10n names;

  /// `vessel` or `tool`.
  final String kind;
  final double? capacityMl;

  /// How a vessel takes heat: `burner` (stands over it), `stand` (only on
  /// the tripod), `flame` (held right in the flame: tongs, crucible).
  final String heat;

  /// Holds solids only (tongs).
  final bool solidsOnly;
  final String milestone;

  bool get isVessel => kind == 'vessel';

  factory Equipment.fromJson(Map<String, Object?> j) => Equipment(
    id: _str(j, 'id'),
    names: _l10n(j['names'], 'names'),
    kind: _str(j, 'kind'),
    capacityMl: (j['capacity_ml'] as num?)?.toDouble(),
    heat: j['heat'] as String? ?? 'burner',
    solidsOnly: j['solids_only'] as bool? ?? false,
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
      'pour' => PourStep(_str(j, 'from'), _str(j, 'to')),
      'heat' => HeatStep(_str(j, 'in')),
      'dry' => DryStep(_str(j, 'in')),
      'flame' => FlameStep(_str(j, 'in')),
      'balloon' => BalloonStep(_str(j, 'on')),
      'hourglass' => const HourglassStep(),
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

/// Pour a vessel of kind [from] into one of kind [to].
class PourStep extends ExperimentStep {
  const PourStep(this.from, this.to);
  final String from;
  final String to;
}

/// Heat a vessel of this kind until it is hot (§6.3 `hot`).
class HeatStep extends ExperimentStep {
  const HeatStep(this.vessel);
  final String vessel;
}

/// Boil a vessel of this kind dry (the last water evaporated).
class DryStep extends ExperimentStep {
  const DryStep(this.vessel);
  final String vessel;
}

/// Hold a vessel (tongs, crucible) right in the lit flame.
class FlameStep extends ExperimentStep {
  const FlameStep(this.vessel);
  final String vessel;
}

/// Put a balloon on a vessel of this kind.
class BalloonStep extends ExperimentStep {
  const BalloonStep(this.vessel);
  final String vessel;
}

/// Turn the hourglass (time ×10).
class HourglassStep extends ExperimentStep {
  const HourglassStep();
}

/// "What do you think will happen?" — three picture options (§6.7).
class PredictStep extends ExperimentStep {
  const PredictStep(this.options, this.answer);
  final List<String> options;
  final int answer;
}

/// How an experiment is won.
class Success {
  Success({
    required this.event,
    this.rx,
    this.reverse = false,
    this.detection,
    this.count,
    this.phMax,
    this.substance,
    this.vessel,
    this.min,
  });

  /// `reaction`, `detection`, `colors` (that many vessels with distinct
  /// colours), `dried` ([substance] left as crystals in [vessel]) or
  /// `balloon` (at least [min] doses of gas [substance] in a balloon).
  final String event;
  final String? rx;

  /// The reaction must run backwards (blue vitriol re-forming).
  final bool reverse;
  final String? detection;
  final int? count;
  final int? phMax;
  final String? substance;
  final String? vessel;
  final double? min;

  static const events = {'reaction', 'detection', 'colors', 'dried', 'balloon'};

  factory Success.fromJson(Map<String, Object?> j) => Success(
    event: _str(j, 'event'),
    rx: j['rx'] as String?,
    reverse: j['reverse'] as bool? ?? false,
    detection: j['id'] as String?,
    count: j['count'] as int?,
    phMax: j['ph_max'] as int?,
    substance: (j['substance'] ?? j['gas']) as String?,
    vessel: j['in'] as String?,
    min: (j['min'] as num?)?.toDouble(),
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
    this.home,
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

  /// Id of the separate home guide (`home.json`), for `home_ok` experiments.
  final String? home;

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
      home: j['home'] as String?,
    );
  }
}

/// Picture options a prediction may offer; the app draws each one.
const predictOptions = {
  'fx.nothing', 'fx.foam', 'fx.bubbles', 'fx.color', 'fx.colors', 'fx.flame', //
  'fx.blue', 'fx.red', 'fx.pink', 'fx.clear', 'fx.bang', 'fx.copper', 'fx.boil',
  'fx.balloon', 'fx.crystals', 'fx.light',
};
