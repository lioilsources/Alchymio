import 'package:chem_content/chem_content.dart';

import 'catalog.dart';
import 'state.dart';

/// Every factory of the player (§5.10): one per map (biome), one of them
/// on screen. LAB, Lexikon and Portfolio are shared; coins and buildings
/// belong to each map.
class FactoryWorld {
  FactoryWorld(this.catalog) {
    final first = catalog.data.maps.keys.first;
    states[first] = FactoryState(catalog, first);
    active = first;
  }

  final FactoryCatalog catalog;
  final Map<String, FactoryState> states = {};
  late String active;

  int? _chapterLimit;

  /// The last free chapter for every factory; null once the game is bought.
  int? get chapterLimit => _chapterLimit;
  set chapterLimit(int? v) {
    _chapterLimit = v;
    for (final s in states.values) {
      s.chapterLimit = v;
    }
  }

  FactoryData get data => catalog.data;
  FactoryState get state => states[active]!;

  /// Maps open to the player: the first one and every biome whose unlock
  /// (`map.mars`) some factory has got.
  List<FactoryMap> get openMaps => [
    for (final m in data.maps.values)
      if (m.unlock == null || states.values.any((s) => s.unlocks.contains(m.unlock))) m,
  ];

  bool isOpen(String map) => openMaps.any((m) => m.id == map);

  /// Switches to [map], starting its factory on the first visit.
  /// Blueprints from the LAB come along: they belong to the player.
  bool enter(String map) {
    if (!isOpen(map)) return false;
    final s = states.putIfAbsent(map, () => FactoryState(catalog, map));
    s.chapterLimit = _chapterLimit;
    s.unlocks.addAll(blueprints);
    active = map;
    return true;
  }

  /// LAB blueprints (`bp.<rx>`) any factory has.
  Set<String> get blueprints => {
    for (final s in states.values) ...s.unlocks.where((u) => u.startsWith('bp.')),
  };

  /// A LAB discovery brings its blueprint to every factory.
  bool blueprint(String rx) {
    var added = false;
    for (final s in states.values) {
      added |= s.unlocks.add(FactoryState.blueprintUnlock(rx));
    }
    return added;
  }

  /// A New factory is offered once the story of the map is done.
  bool canRestart(String map) => states[map]?.storyDone ?? false;

  /// Starts [map] again from its first contract (§5.10). The Portfolio,
  /// warehouse samples (LAB shelf), Lexikon progress and blueprints stay;
  /// every New factory adds [restartBonus] to the coins of each contract.
  FactoryState? newFactory(String map) {
    final old = states[map];
    if (old == null || !old.storyDone) return null;
    final s = FactoryState(catalog, map, generation: old.generation + 1)
      ..chapterLimit = _chapterLimit;
    s.delivered.addAll(old.delivered);
    old.medals.forEach((k, v) => s.medals[k] = {...v});
    s.samples.addAll(old.samples);
    s.built.addAll(old.built);
    s.recipesRun.addAll(old.recipesRun);
    s.unlocks.addAll(blueprints);
    // A biome opened from this map stays open.
    for (final m in data.maps.values) {
      if (m.unlock != null && old.unlocks.contains(m.unlock)) s.unlocks.add(m.unlock!);
    }
    states[map] = s;
    return s;
  }

  /// Samples, machines built and recipes run in any factory (LAB shelf,
  /// Lexikon cards).
  Set<String> get samples => {for (final s in states.values) ...s.samples};
  Set<String> get built => {for (final s in states.values) ...s.built};
  Set<String> get recipesRun => {for (final s in states.values) ...s.recipesRun};

  /// Portfolio over all maps: packets ever delivered and medals won.
  Map<String, double> get delivered {
    final out = <String, double>{};
    for (final s in states.values) {
      s.delivered.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    }
    return out;
  }

  Map<String, Set<String>> get medals {
    final out = <String, Set<String>>{};
    for (final s in states.values) {
      s.medals.forEach((k, v) => (out[k] ??= {}).addAll(v));
    }
    return out;
  }

  /// Offline production for every factory (§5.11).
  Map<String, double> catchUp(int seconds) {
    final added = <String, double>{};
    for (final s in states.values) {
      s.catchUp(seconds).forEach((k, v) => added[k] = (added[k] ?? 0) + v);
    }
    return added;
  }

  Map<String, Object?> toJson() => {
    'version': 2,
    'active': active,
    'maps': {for (final e in states.entries) e.key: e.value.toJson()},
  };

  /// Reads a saved world; a save from before M6 holds one map.
  factory FactoryWorld.fromJson(FactoryCatalog catalog, Map<String, Object?> j) {
    final w = FactoryWorld(catalog);
    if (j['maps'] == null) {
      final s = FactoryState.fromJson(catalog, j);
      w.states
        ..clear()
        ..[s.mapId] = s;
      w.active = s.mapId;
      return w;
    }
    w.states.clear();
    (j['maps'] as Map).forEach((k, v) {
      if (!catalog.data.maps.containsKey(k)) return; // a map that left the data
      w.states[k as String] = FactoryState.fromJson(catalog, (v as Map).cast<String, Object?>());
    });
    final first = catalog.data.maps.keys.first;
    w.states.putIfAbsent(first, () => FactoryState(catalog, first));
    final a = j['active'] as String?;
    w.active = a != null && w.states.containsKey(a) ? a : first;
    return w;
  }
}
