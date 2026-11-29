import 'equation.dart';
import 'formula.dart';

/// Localized text: {"cs": …, "en": …}.
typedef L10n = Map<String, String>;

/// Raised for a malformed record; the loader turns it into a validator issue.
class RecordException implements Exception {
  RecordException(this.message);
  final String message;
  @override
  String toString() => message;
}

T _req<T>(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v is! T) throw RecordException('field "$key" missing or not ${T.toString()}');
  return v;
}

T? _opt<T>(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v == null) return null;
  if (v is! T) throw RecordException('field "$key" is not ${T.toString()}');
  return v as T;
}

L10n _l10n(Object? v, String key) {
  if (v is! Map) throw RecordException('field "$key" must be {cs, en}');
  return v.map((k, val) => MapEntry(k as String, val as String));
}

L10n? _optL10n(Map<String, Object?> j, String key) => j[key] == null ? null : _l10n(j[key], key);

List<String> _strings(Map<String, Object?> j, String key) =>
    (_opt<List<Object?>>(j, key) ?? const []).cast<String>().toList();

Map<String, double> _amounts(Object? v, String key) {
  if (v is! Map) throw RecordException('field "$key" must be a map');
  return v.map((k, val) => MapEntry(k as String, (val as num).toDouble()));
}

T _enum<T extends Enum>(List<T> values, Object? v, String key) {
  for (final e in values) {
    if (e.name == v) return e;
  }
  throw RecordException('field "$key" = "$v" is not one of ${values.map((e) => e.name).join('/')}');
}

/// Safety labels (U4). `alarm` exists only on reactions. Names match JSON.
// ignore: constant_identifier_names
enum Safety { home_ok, school, game_only, alarm }

enum MatterState { s, l, g, aq }

enum Solubility { yes, no, reacts }

enum SubstanceClass { acid, base, salt, oxide, element, molecular }

enum Strength { strong, weak }

/// Ions a substance gives in solution, e.g. H2SO4 → 2 H+ + SO4^2-.
class IonSpec {
  IonSpec(this.cation, this.anion, this.n);
  final String cation;
  final String anion;
  final (int, int) n;

  factory IonSpec.fromJson(Map<String, Object?> j) {
    final n = _req<List<Object?>>(j, 'n');
    if (n.length != 2) throw RecordException('aq.n must have two numbers');
    return IonSpec(_req<String>(j, 'cation'), _req<String>(j, 'anion'), (n[0] as int, n[1] as int));
  }
}

/// A pure substance with a formula. Everything that appears in equations.
class Substance {
  Substance({
    required this.id,
    required this.formula,
    required this.names,
    this.kidName,
    required this.state,
    required this.color,
    this.aqColor,
    required this.soluble,
    required this.cls,
    this.aq,
    required this.acidEq,
    this.strength,
    this.phStep,
    required this.hazards,
    required this.safety,
    required this.source,
    this.hydrateOf,
    this.reviewed = false,
  });

  final String id;
  final Formula formula;

  /// For a crystal hydrate: the anhydrous substance it dissolves into.
  final String? hydrateOf;

  /// Crystal water per formula unit (from the formula, e.g. 5 in CuSO4.5H2O).
  int get hydrateWater {
    var n = 0;
    for (var i = 1; i < formula.parts.length; i++) {
      final (mult, comp) = formula.parts[i];
      if (comp.length == 2 && comp['H'] == 2 && comp['O'] == 1) n += mult;
    }
    return n;
  }

  final L10n names;
  final L10n? kidName;
  final MatterState state;

  /// Colour at 20 °C as #RRGGBB or #RRGGBBAA (AA = 00 for colourless).
  final String color;

  /// Colour of its water solution, when it differs from [color].
  final String? aqColor;
  final Solubility soluble;
  final SubstanceClass cls;
  final IonSpec? aq;

  /// H+ per part; negative means OH- (§6.4).
  final double acidEq;
  final Strength? strength;
  final int? phStep;
  final List<String> hazards;
  final Safety safety;
  final String source;
  final bool reviewed;

  bool get isGas => state == MatterState.g;
  bool get isLiquid => state == MatterState.l || state == MatterState.aq;
  bool get isSolid => state == MatterState.s;

  factory Substance.fromJson(Map<String, Object?> j) => Substance(
    id: _req<String>(j, 'id'),
    formula: Formula.parse(_req<String>(j, 'formula')),
    names: _l10n(j['names'], 'names'),
    kidName: _optL10n(j, 'kid_name'),
    state: _enum(MatterState.values, j['state'], 'state'),
    color: _req<String>(j, 'color'),
    aqColor: _opt<String>(j, 'aq_color'),
    soluble: _enum(Solubility.values, j['soluble'], 'soluble'),
    cls: _enum(SubstanceClass.values, j['class'], 'class'),
    aq: j['aq'] == null ? null : IonSpec.fromJson((j['aq'] as Map).cast<String, Object?>()),
    acidEq: _req<num>(j, 'acid_eq').toDouble(),
    strength: j['strength'] == null ? null : _enum(Strength.values, j['strength'], 'strength'),
    phStep: _opt<int>(j, 'ph_step'),
    hazards: _strings(j, 'hazards'),
    safety: _enum(Safety.values, j['safety'], 'safety'),
    source: _req<String>(j, 'source'),
    hydrateOf: _opt<String>(j, 'hydrate_of'),
    reviewed: _opt<bool>(j, 'reviewed') ?? false,
  );
}

/// A mixture without a single formula (air, yeast, dish soap). Never in a
/// `reaction` equation; only in processes or as a catalyst (§8.2).
class Material {
  Material({
    required this.id,
    required this.names,
    required this.state,
    required this.color,
    this.aqColor,
    required this.safety,
    required this.hazards,
    this.reviewed = false,
  });
  final String id;
  final L10n names;
  final MatterState state;
  final String color;
  final String? aqColor;
  final Safety safety;
  final List<String> hazards;
  final bool reviewed;

  bool get isLiquid => state == MatterState.l || state == MatterState.aq;

  factory Material.fromJson(Map<String, Object?> j) => Material(
    id: _req<String>(j, 'id'),
    names: _l10n(j['names'], 'names'),
    state: _enum(MatterState.values, j['state'], 'state'),
    color: _req<String>(j, 'color'),
    aqColor: _opt<String>(j, 'aq_color'),
    safety: _enum(Safety.values, j['safety'], 'safety'),
    hazards: _strings(j, 'hazards'),
    reviewed: _opt<bool>(j, 'reviewed') ?? false,
  );
}

enum Shelf { kitchen, school }

/// A bottle on the shelf: a fixed mixture per dose (§8.2). One dose always
/// carries 1 part of the active substance; dilution is the water in it.
class Reagent {
  Reagent({
    required this.id,
    required this.names,
    required this.perDose,
    required this.shelf,
    required this.safety,
    this.later = false,
    this.storage,
    this.fine = false,
    this.label,
    this.reviewed = false,
  });
  final String id;
  final L10n names;
  final Map<String, double> perDose;
  final Shelf shelf;
  final Safety safety;

  /// On the school shelf only in a later milestone.
  final bool later;

  /// A later bottle that appears for good once the warehouse first holds
  /// 10 packets of this substance (§5.8).
  final String? storage;

  /// Solid in a fine form (powder, wool) — needed by e.g. burning iron.
  final bool fine;

  /// Concentration label for the bottle, e.g. {"cs": "3 %"}.
  final L10n? label;
  final bool reviewed;

  factory Reagent.fromJson(Map<String, Object?> j) => Reagent(
    id: _req<String>(j, 'id'),
    names: _l10n(j['names'], 'names'),
    perDose: _amounts(j['per_dose'], 'per_dose'),
    shelf: _enum(Shelf.values, j['shelf'], 'shelf'),
    safety: _enum(Safety.values, j['safety'], 'safety'),
    later: _opt<bool>(j, 'later') ?? false,
    storage: _opt<String>(j, 'storage'),
    fine: _opt<bool>(j, 'fine') ?? false,
    label: _optL10n(j, 'label'),
    reviewed: _opt<bool>(j, 'reviewed') ?? false,
  );
}

enum Rate { instant, fast, medium, slow }

/// Temperature requirement (§6.3). `furnace` is industrial heat that only
/// machines reach; the LAB burner never does.
enum TempLevel { room, warm, hot, flame, furnace }

enum Medium { aq, dry }

/// What a reaction needs to run.
class Conditions {
  const Conditions({
    this.medium,
    this.temp = TempLevel.room,
    this.catalysts = const [],
    this.ignite = false,
    this.current = false,
    this.pressure = false,
    this.hood = false,
    this.melt = false,
    this.fine = false,
    this.scarceWater = false,
  });

  /// Only when there is too little water to dissolve the product — e.g. a
  /// few drops turn white CuSO4 blue, a lot of water just dissolves it.
  final bool scarceWater;

  /// `aq`: water must be present; `dry`: no water when the reaction starts.
  final Medium? medium;
  final TempLevel temp;

  /// Any one of these must be present; none is consumed.
  final List<String> catalysts;
  final bool ignite;
  final bool current;
  final bool pressure;

  /// LAB only: must run in the fume hood.
  final bool hood;
  final bool melt;

  /// Solid reactants must be in fine form (steel wool, powder).
  final bool fine;

  factory Conditions.fromJson(Map<String, Object?> j) {
    final cat = j['catalyst'];
    return Conditions(
      medium: j['medium'] == null ? null : _enum(Medium.values, j['medium'], 'medium'),
      temp: j['temp'] == null ? TempLevel.room : _enum(TempLevel.values, j['temp'], 'temp'),
      catalysts: cat == null
          ? const []
          : cat is String
          ? [cat]
          : (cat as List<Object?>).cast<String>().toList(),
      ignite: _opt<bool>(j, 'ignite') ?? false,
      current: _opt<bool>(j, 'current') ?? false,
      pressure: _opt<bool>(j, 'pressure') ?? false,
      hood: _opt<bool>(j, 'hood') ?? false,
      melt: _opt<bool>(j, 'melt') ?? false,
      fine: _opt<bool>(j, 'fine') ?? false,
      scarceWater: _opt<bool>(j, 'scarce_water') ?? false,
    );
  }
}

/// A hand-authored visual effect that chemistry cannot derive (§6.5).
class FxSpec {
  FxSpec(this.type, this.params);
  final String type;
  final Map<String, Object?> params;

  static const types = {
    'flame', 'sparks', 'bang', 'glow', 'smoke', 'scent', 'sound', //
    'skitter', 'grow', 'thicken',
  };

  factory FxSpec.fromJson(Map<String, Object?> j) {
    final type = _req<String>(j, 'type');
    return FxSpec(type, Map.of(j)..remove('type'));
  }
}

/// The backward direction of a reversible reaction.
class ReverseSpec {
  ReverseSpec(this.conditions, this.rate, this.heat);
  final Conditions conditions;
  final Rate rate;
  final double heat;

  factory ReverseSpec.fromJson(Map<String, Object?> j) => ReverseSpec(
    Conditions.fromJson((j['conditions'] as Map? ?? const {}).cast<String, Object?>()),
    _enum(Rate.values, j['rate'], 'rate'),
    _req<num>(j, 'heat').toDouble(),
  );
}

/// A balanced reaction — the single source of truth for LAB, Factory and
/// Lexikon (U2).
class Reaction {
  Reaction({
    required this.id,
    required this.equation,
    required this.conditions,
    this.altConditions = const [],
    required this.rate,
    required this.heat,
    this.reversible = false,
    this.reverse,
    this.fx = const [],
    required this.safety,
    required this.card,
    this.blueprint,
    this.priority = 0,
    this.simplified = false,
    this.reviewed = false,
  });

  final String id;
  final Equation equation;
  final Conditions conditions;

  /// Other ways the same reaction can run (e.g. H2 + O2 on platinum).
  final List<Conditions> altConditions;
  final Rate rate;

  /// °C per unit of reaction extent in a LAB vessel; negative = endothermic.
  final double heat;
  final bool reversible;
  final ReverseSpec? reverse;
  final List<FxSpec> fx;
  final Safety safety;
  final String card;
  final String? blueprint;
  final int priority;

  /// The equation is a summary or simplification; the card must say so (U1).
  final bool simplified;
  final bool reviewed;

  List<Conditions> get allConditions => [conditions, ...altConditions];

  factory Reaction.fromJson(Map<String, Object?> j) {
    if (j['type'] != 'reaction') throw RecordException('type must be "reaction"');
    return Reaction(
      id: _req<String>(j, 'id'),
      equation: Equation.parse(_req<String>(j, 'eq')),
      conditions: Conditions.fromJson(
        (j['conditions'] as Map? ?? const {}).cast<String, Object?>(),
      ),
      altConditions: (_opt<List<Object?>>(j, 'alt_conditions') ?? const [])
          .map((c) => Conditions.fromJson((c as Map).cast<String, Object?>()))
          .toList(),
      rate: _enum(Rate.values, j['rate'], 'rate'),
      heat: _req<num>(j, 'heat').toDouble(),
      reversible: _opt<bool>(j, 'reversible') ?? false,
      reverse: j['reverse'] == null
          ? null
          : ReverseSpec.fromJson((j['reverse'] as Map).cast<String, Object?>()),
      fx: (_opt<List<Object?>>(j, 'fx') ?? const [])
          .map((f) => FxSpec.fromJson((f as Map).cast<String, Object?>()))
          .toList(),
      safety: _enum(Safety.values, j['safety'], 'safety'),
      card: _req<String>(j, 'card'),
      blueprint: _opt<String>(j, 'blueprint'),
      priority: _opt<int>(j, 'priority') ?? 0,
      simplified: _opt<bool>(j, 'simplified') ?? false,
      reviewed: _opt<bool>(j, 'reviewed') ?? false,
    );
  }
}

/// A process without atom balance (separation, dissolving, shaping).
class Process {
  Process({
    required this.id,
    required this.inputs,
    required this.outputs,
    required this.nominal,
    required this.card,
    required this.safety,
  });
  final String id;
  final Map<String, double> inputs;
  final Map<String, double> outputs;
  final bool nominal;
  final String card;
  final Safety safety;

  factory Process.fromJson(Map<String, Object?> j) {
    if (j['type'] != 'process') throw RecordException('type must be "process"');
    return Process(
      id: _req<String>(j, 'id'),
      inputs: _amounts(j['in'], 'in'),
      outputs: _amounts(j['out'], 'out'),
      nominal: _opt<bool>(j, 'nominal') ?? false,
      card: _req<String>(j, 'card'),
      safety: _enum(Safety.values, j['safety'], 'safety'),
    );
  }
}

/// pH indicator: colour for each of the seven pH steps (§6.4).
class Indicator {
  Indicator(this.id, this.carrier, this.colors);
  final String id;

  /// Substance or material that carries the indicator into a vessel.
  final String carrier;
  final Map<int, String> colors;

  factory Indicator.fromJson(Map<String, Object?> j) => Indicator(
    _req<String>(j, 'id'),
    _req<String>(j, 'carrier'),
    (_req<Map<String, Object?>>(j, 'colors')).map((k, v) => MapEntry(int.parse(k), v as String)),
  );
}

/// A detection rule without an equation (starch + iodine → blue-black).
class Detection {
  Detection(this.id, this.needs, this.color, this.card);
  final String id;
  final List<String> needs;
  final String color;
  final String card;

  factory Detection.fromJson(Map<String, Object?> j) => Detection(
    _req<String>(j, 'id'),
    _strings(j, 'needs'),
    _req<String>(j, 'color'),
    _req<String>(j, 'card'),
  );
}

/// A known "nothing happens" with an explanation (U3).
class NonReaction {
  NonReaction(this.id, this.needs, this.why);
  final String id;
  final List<String> needs;
  final L10n why;

  factory NonReaction.fromJson(Map<String, Object?> j) =>
      NonReaction(_req<String>(j, 'id'), _strings(j, 'needs'), _l10n(j['why'], 'why'));
}

/// Everything the engine needs to know about chemistry.
class ChemData {
  ChemData({
    required this.substances,
    required this.materials,
    required this.reactions,
    this.indicators = const [],
    this.detections = const [],
    this.nonReactions = const [],
  });
  final Map<String, Substance> substances;
  final Map<String, Material> materials;

  /// In data order; the engine sorts by priority.
  final List<Reaction> reactions;
  final List<Indicator> indicators;
  final List<Detection> detections;
  final List<NonReaction> nonReactions;

  bool isLiquid(String id) => substances[id]?.isLiquid ?? materials[id]?.isLiquid ?? false;
}
