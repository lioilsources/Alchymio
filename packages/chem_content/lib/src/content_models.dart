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

  /// The substance, equipment or machine the card is about.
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

  static const types = {
    'spell',
    'warning',
    'process',
    'substance',
    'equipment',
    'machine',
    'concept',
  };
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
      subject: (j['substance'] ?? j['equipment'] ?? j['machine']) as String?,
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
  Recipe({this.rx, this.process, this.reverse = false, required this.cycle, this.maps});
  final String? rx;
  final String? process;
  final bool reverse;
  final int cycle;

  /// Maps (biomes) where this recipe exists; null = everywhere.
  final List<String>? maps;

  bool onMap(String map) => maps == null || maps!.contains(map);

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
      maps: (j['maps'] as List?)?.cast<String>().toList(),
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
    this.cost = 0,
    this.power = 0,
    this.powerWhenRunning = 0,
    this.extract,
  });
  final String id;
  final L10n names;
  final (int, int) size;
  final Set<String> caps;
  final int chapter;
  final List<Recipe> recipes;

  /// Coins to build; demolishing returns all of it (§5.12).
  final int cost;

  /// Energy per tick: negative draws, positive produces (solar).
  final int power;

  /// Extra energy while a recipe runs (boiler).
  final int powerWhenRunning;

  /// Raw-material extraction (pump, air collector, drill).
  final Extract? extract;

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
      cost: j['cost'] as int? ?? 0,
      power: j['power'] as int? ?? 0,
      powerWhenRunning: j['power_when_running'] as int? ?? 0,
      extract: j['extract'] == null
          ? null
          : Extract.fromJson((j['extract'] as Map).cast<String, Object?>()),
    );
  }
}

/// What an extracting machine takes from the map (§5.2).
class Extract {
  Extract({required this.what, required this.perTick, this.on});

  /// A substance/material id, `deposit` (whatever lies under the drill) or
  /// `soil` (whatever grows on the field under the farm).
  final String what;
  final double perTick;

  /// `water`, `deposit`, `soil` or null (anywhere on ground).
  final String? on;

  factory Extract.fromJson(Map<String, Object?> j) => Extract(
    what: _str(j, 'what'),
    perTick: (j['per_tick'] as num).toDouble(),
    on: j['on'] as String?,
  );
}

/// A logistics part of the Factory (§5.3): belt, pipe, splitter, …
class FactoryPart {
  FactoryPart({required this.id, required this.names, required this.kind, required this.cost});
  final String id;
  final L10n names;
  final String kind;
  final int cost;

  static const kinds = {
    'belt', 'pipe', 'splitter', 'merger', 'sorter', 'bridge', 'tank', 'storage', //
  };

  factory FactoryPart.fromJson(Map<String, Object?> j) => FactoryPart(
    id: _str(j, 'id'),
    names: _l10n(j['names'], 'names'),
    kind: _str(j, 'kind'),
    cost: j['cost'] as int? ?? 0,
  );
}

/// A Factory map (§5.1): rows of tiles, `.` ground, `~` water, `#` rock,
/// letters are deposits named in [deposits].
/// A buildable area of a map, `width × height` from the top-left corner.
class Plot {
  const Plot(this.unlock, this.width, this.height);
  final String? unlock;
  final int width;
  final int height;
}

class FactoryMap {
  FactoryMap({
    required this.id,
    required this.names,
    required this.chapter,
    required this.rows,
    required this.deposits,
    required this.depositUnlocks,
    required this.plots,
    required this.storageAt,
    this.soils = const {},
    this.extract = const {},
    this.startCoins,
    this.startUnlocks,
    this.unlock,
    this.look = 'earth',
    this.ownReactions = const [],
    this.ownCards = const [],
  });
  final String id;
  final L10n names;
  final int chapter;
  final List<String> rows;

  /// Field tile letter → crop substance a farm grows there (§5.2).
  final Map<String, String> soils;

  /// Machine id → what it takes here instead of its usual material (on Mars
  /// the pump melts ice into water, the air collector gets CO2).
  final Map<String, String> extract;

  /// A biome starts with its own coins and toolbar; null = the game's start.
  final int? startCoins;
  final Set<String>? startUnlocks;

  /// Unlock that opens this map (`map.mars`); null for the first map.
  final String? unlock;

  /// How the map is drawn: `earth` or `mars`.
  final String look;

  /// Reactions and cards that come with this biome (§14 M6 acceptance).
  final List<String> ownReactions;
  final List<String> ownCards;

  /// Tile letter → substance id.
  final Map<String, String> deposits;

  /// Tile letter → unlock id that allows drilling it.
  final Map<String, String> depositUnlocks;

  /// Buildable plots from the top-left corner, smallest first; each but the
  /// first needs its unlock (`land.…`) from a contract.
  final List<Plot> plots;
  final (int, int) storageAt;

  /// Columns buildable at the start.
  int get buildWidth => plots.first.width;

  int get width => rows.first.length;
  int get height => rows.length;

  factory FactoryMap.fromJson(Map<String, Object?> j) {
    Map<String, String> m(String k) => ((j[k] as Map?) ?? const {}).cast<String, String>();
    final at = (j['storage_at'] as List<Object?>).cast<int>();
    return FactoryMap(
      id: _str(j, 'id'),
      names: _l10n(j['names'], 'names'),
      chapter: j['chapter'] as int,
      rows: (j['rows'] as List<Object?>).cast<String>().toList(),
      deposits: m('deposits'),
      depositUnlocks: m('deposit_unlocks'),
      plots: j['plots'] == null
          ? [
              Plot(null, j['build_width'] as int, (j['rows'] as List).length),
              Plot(
                'land.${_str(j, 'id').split('.').last}',
                (j['rows'] as List).first.length as int,
                (j['rows'] as List).length,
              ),
            ]
          : [
              for (final p in (j['plots'] as List<Object?>).cast<Map<String, Object?>>())
                Plot(
                  p['unlock'] as String?,
                  (p['size'] as List)[0] as int,
                  (p['size'] as List)[1] as int,
                ),
            ],
      storageAt: (at[0], at[1]),
      soils: m('soils'),
      extract: m('extract'),
      startCoins: j['start_coins'] as int?,
      startUnlocks: (j['start_unlocks'] as List?)?.cast<String>().toSet(),
      unlock: j['unlock'] as String?,
      look: j['look'] as String? ?? 'earth',
      ownReactions: ((j['own_reactions'] as List?) ?? const []).cast<String>().toList(),
      ownCards: ((j['own_cards'] as List?) ?? const []).cast<String>().toList(),
    );
  }
}

/// Who wants something from the Factory (§5.9).
class Giver {
  Giver({required this.id, required this.names, required this.color});
  final String id;
  final L10n names;
  final String color;

  factory Giver.fromJson(Map<String, Object?> j) =>
      Giver(id: _str(j, 'id'), names: _l10n(j['names'], 'names'), color: _str(j, 'color'));
}

/// A contract: deliver [wants] to the warehouse, get coins and unlocks.
class Contract {
  Contract({
    required this.id,
    required this.giver,
    required this.chapter,
    required this.wants,
    required this.coins,
    required this.unlock,
    this.map,
    this.kind = 'story',
    this.ventLimit,
    this.ticks,
  });
  final String id;
  final String giver;
  final int chapter;

  /// Map whose factory takes the contract; null = the first map.
  final String? map;

  /// `story`, or for generated contracts (§5.10) `amount`, `combo`,
  /// `green` (at most [ventLimit] harmful packets vented meanwhile) and
  /// `speed` (done within [ticks]).
  final String kind;
  final double? ventLimit;
  final int? ticks;

  /// Substance id → packets.
  final Map<String, int> wants;
  final int coins;
  final List<String> unlock;

  Map<String, Object?> toJson() => {
    'id': id,
    'giver': giver,
    'chapter': chapter,
    if (map != null) 'map': map,
    if (kind != 'story') 'kind': kind,
    if (ventLimit != null) 'vent_limit': ventLimit,
    if (ticks != null) 'ticks': ticks,
    'wants': [
      for (final w in wants.entries) {'s': w.key, 'n': w.value},
    ],
    'reward': {'coins': coins, 'unlock': unlock},
  };

  factory Contract.fromJson(Map<String, Object?> j) {
    final reward = (j['reward'] as Map).cast<String, Object?>();
    return Contract(
      id: _str(j, 'id'),
      giver: _str(j, 'giver'),
      chapter: j['chapter'] as int,
      wants: {
        for (final w in (j['wants'] as List<Object?>)) ((w as Map)['s'] as String): (w['n'] as int),
      },
      coins: reward['coins'] as int? ?? 0,
      unlock: ((reward['unlock'] as List<Object?>?) ?? const []).cast<String>().toList(),
      map: j['map'] as String?,
      kind: j['kind'] as String? ?? 'story',
      ventLimit: (j['vent_limit'] as num?)?.toDouble(),
      ticks: j['ticks'] as int?,
    );
  }
}

/// Everything the Factory reads from `factory.json`.
class FactoryData {
  FactoryData({
    required this.startCoins,
    required this.startUnlocks,
    required this.harmlessVent,
    required this.parts,
    required this.maps,
    required this.givers,
    required this.contracts,
  });
  final int startCoins;
  final Set<String> startUnlocks;

  /// Vented without hurting the eco score (air and water).
  final Set<String> harmlessVent;
  final Map<String, FactoryPart> parts;
  final Map<String, FactoryMap> maps;
  final Map<String, Giver> givers;

  /// In story order.
  final List<Contract> contracts;

  /// The map a contract belongs to.
  String mapOf(Contract k) => k.map ?? maps.keys.first;

  /// Story contracts of one map, in order.
  List<Contract> contractsOf(String map) => [
    for (final k in contracts)
      if (mapOf(k) == map) k,
  ];

  /// What a map starts with: its own coins and toolbar, or the game's.
  int startCoinsOf(String map) => maps[map]?.startCoins ?? startCoins;
  Set<String> startUnlocksOf(String map) => maps[map]?.startUnlocks ?? startUnlocks;

  static FactoryData empty() => FactoryData(
    startCoins: 0,
    startUnlocks: {},
    harmlessVent: {},
    parts: {},
    maps: {},
    givers: {},
    contracts: [],
  );

  factory FactoryData.fromJson(Map<String, Object?> j) {
    List<Map<String, Object?>> list(String k) => [
      for (final x in (j[k] as List<Object?>? ?? const [])) (x as Map).cast<String, Object?>(),
    ];
    return FactoryData(
      startCoins: j['start_coins'] as int? ?? 0,
      startUnlocks: ((j['start_unlocks'] as List?) ?? const []).cast<String>().toSet(),
      harmlessVent: ((j['harmless_vent'] as List?) ?? const []).cast<String>().toSet(),
      parts: {for (final p in list('parts').map(FactoryPart.fromJson)) p.id: p},
      maps: {for (final m in list('maps').map(FactoryMap.fromJson)) m.id: m},
      givers: {for (final g in list('givers').map(Giver.fromJson)) g.id: g},
      contracts: list('contracts').map(Contract.fromJson).toList(),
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
    this.storage,
  });
  final String id;
  final L10n names;

  /// Comes into the drawer once the warehouse holds a sample of this
  /// (lab glass from the Glassworks, plan §6.2 "po Sklárně").
  final String? storage;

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
    storage: j['storage'] as String?,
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
      'measure' => MeasureStep(_str(j, 'in')),
      'funnel' => FunnelStep(_str(j, 'on')),
      'burette' => BuretteStep(_str(j, 'what'), _str(j, 'to'), (j['min'] as num? ?? 1).toDouble()),
      'distil' => DistilStep(_str(j, 'in')),
      'current' => CurrentStep(_str(j, 'in')),
      'dip' => DipStep(_str(j, 'in')),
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

/// Put the thermometer into a vessel of this kind.
class MeasureStep extends ExperimentStep {
  const MeasureStep(this.vessel);
  final String vessel;
}

/// Put the funnel with filter paper on a vessel of this kind.
class FunnelStep extends ExperimentStep {
  const FunnelStep(this.vessel);
  final String vessel;
}

/// Let at least [min] doses of bottle [what] drip from the burette into [to].
class BuretteStep extends ExperimentStep {
  const BuretteStep(this.what, this.to, this.min);
  final String what;
  final String to;
  final double min;
}

/// Put the distillation apparatus on a vessel of this kind.
class DistilStep extends ExperimentStep {
  const DistilStep(this.vessel);
  final String vessel;
}

/// Switch the current on (Hofmann voltameter).
class CurrentStep extends ExperimentStep {
  const CurrentStep(this.vessel);
  final String vessel;
}

/// Dip an indicator paper into a vessel of this kind.
class DipStep extends ExperimentStep {
  const DipStep(this.vessel);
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
  /// `balloon` (at least [min] doses of gas [substance] in a balloon) or
  /// `papers` (indicator paper showed [count] different pH steps),
  /// `filtered` ([substance] caught on the filter over [vessel]),
  /// `distilled` (at least [min] of [substance] in the receiver, nothing
  /// dissolved in it) or `flames` ([count] different flame colours).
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

  static const events = {
    'reaction',
    'detection',
    'colors',
    'dried',
    'balloon',
    'papers',
    'filtered',
    'distilled',
    'flames',
  };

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
    this.show = false,
    this.unlock,
  });
  final String id;
  final int stars;

  /// A Factory unlock the experiment waits for (a biome: `map.mars`).
  final String? unlock;

  /// Has a Big Show (XXL) version, unlocked by the prediction star
  /// (DECISIONS §2.1). It never takes anything from the warehouse.
  final bool show;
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
      show: j['show'] as bool? ?? false,
      unlock: needs['unlock'] as String?,
    );
  }
}

/// Picture options a prediction may offer; the app draws each one.
const predictOptions = {
  'fx.nothing', 'fx.foam', 'fx.bubbles', 'fx.color', 'fx.colors', 'fx.flame', //
  'fx.blue', 'fx.red', 'fx.pink', 'fx.clear', 'fx.bang', 'fx.copper', 'fx.boil',
  'fx.balloon', 'fx.crystals', 'fx.light', 'fx.warm', 'fx.smoke', 'fx.precipitate',
};
