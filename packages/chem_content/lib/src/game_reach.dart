import 'package:chem_core/chem_core.dart';

import 'content_models.dart';
import 'lab_reach.dart';
import 'loader.dart';

/// What one map's factory reaches on its own (§5.10: biomes are separate
/// factories; LAB, Lexikon and blueprints are shared).
class MapReach {
  MapReach(this.map);
  final FactoryMap map;
  final Set<String> unlocks = {};
  final List<String> done = [];
  final Set<String> makes = {};
  final Set<String> recipes = {};
}

/// The unlock graph of the whole game (validator §11.6): plays Factory and
/// LAB together from the start state until nothing new opens.
///
/// - The Factory makes what its unlocked extractors and recipes can make.
/// - A contract is done when its chapter is open and the Factory can make
///   everything it wants; its rewards unlock more.
/// - The LAB has its fixed bottles plus every later bottle whose substance
///   the Factory can deliver to the warehouse (§5.8).
/// - A reaction discovered in the LAB gives its blueprint (`bp.<rx>`) to
///   the Factory.
///
/// A cycle ("A needs B, B needs A") never opens, so it shows up as
/// something unreachable.
class GameReach {
  GameReach._(this.c);

  final ChemContent c;

  /// Factory unlocks at the end (machines, parts, deposits, catalysts,
  /// blueprints, land, chapters).
  final Set<String> unlocks = {};
  final List<String> contractsDone = [];

  /// Substances and materials the Factory can make.
  final Set<String> factoryMakes = {};

  /// Recipe keys the Factory can run.
  final Set<String> recipes = {};

  /// Bottles on the LAB shelf at the end.
  final Set<String> bottles = {};

  /// Equipment in the LAB drawer (some needs lab glass from the warehouse).
  final Set<String> tools = {};
  late LabReach lab;

  /// Every card a player can unlock.
  final Set<String> cards = {};

  /// Experiments whose bottles are all on the shelf.
  final Set<String> experiments = {};

  /// Per map (biome): what its own factory unlocked and makes.
  final Map<String, MapReach> maps = {};

  factory GameReach.of(ChemContent c) {
    final g = GameReach._(c);
    for (final m in c.factory.maps.values) {
      g.maps[m.id] = MapReach(m)..unlocks.addAll(c.factory.startUnlocksOf(m.id));
    }
    var changed = true;
    while (changed) {
      final before = g._size;
      for (final r in g.maps.values) {
        if (!g.mapOpen(r.map)) continue;
        g._factory(r);
        g._contracts(r);
      }
      g._merge();
      g._lab();
      changed = g._size != before;
    }
    g._cards();
    return g;
  }

  /// A biome opens with its unlock from any factory (`map.mars`).
  bool mapOpen(FactoryMap m) =>
      m.unlock == null || maps.values.any((r) => r.unlocks.contains(m.unlock));

  int get _size =>
      unlocks.length +
      factoryMakes.length +
      recipes.length +
      bottles.length +
      tools.length +
      contractsDone.length;

  void _merge() {
    for (final r in maps.values) {
      unlocks.addAll(r.unlocks);
      factoryMakes.addAll(r.makes);
      recipes.addAll(r.recipes);
      for (final k in r.done) {
        if (!contractsDone.contains(k)) contractsDone.add(k);
      }
    }
  }

  void _factory(MapReach r) {
    final map = r.map;
    bool inPlot(int x, int y) => map.plots.any(
      (p) => (p.unlock == null || r.unlocks.contains(p.unlock)) && x < p.width && y < p.height,
    );
    for (final m in c.machines.values) {
      if (!r.unlocks.contains(m.id)) continue;
      final e = m.extract;
      if (e == null) continue;
      if (e.what != 'deposit' && e.what != 'soil') {
        r.makes.add(map.extract[m.id] ?? e.what);
        continue;
      }
      for (var y = 0; y < map.height; y++) {
        for (var x = 0; x < map.width; x++) {
          final t = map.rows[y][x];
          final String? sub;
          if (e.what == 'soil') {
            sub = map.soils[t];
          } else {
            final need = map.depositUnlocks[t];
            sub = need != null && !r.unlocks.contains(need) ? null : map.deposits[t];
          }
          if (sub == null || !inPlot(x, y)) continue;
          r.makes.add(sub);
        }
      }
    }
    var more = true;
    while (more) {
      more = false;
      for (final m in c.machines.values) {
        if (!r.unlocks.contains(m.id)) continue;
        for (final rec in m.recipes) {
          if (!rec.onMap(map.id)) continue;
          final io = _io(rec);
          if (io == null) continue;
          final (key, ins, outs, cats, x) = io;
          if (r.recipes.contains(key)) continue;
          if (x?.blueprint == m.id && !r.unlocks.contains('bp.${x!.id}')) continue;
          if (!cats.every((k) => r.unlocks.contains('cat.$k'))) continue;
          if (!ins.every(r.makes.contains)) continue;
          r.recipes.add(key);
          r.makes.addAll(outs);
          more = true;
        }
      }
    }
  }

  (String, List<String>, List<String>, List<String>, Reaction?)? _io(Recipe r) {
    if (r.process != null) {
      final p = c.processes[r.process];
      if (p == null) return null;
      return (p.id, p.inputs.keys.toList(), p.outputs.keys.toList(), const [], null);
    }
    final x = c.reactions[r.rx];
    if (x == null) return null;
    final left = [for (final t in x.equation.left) t.id];
    final right = [for (final t in x.equation.right) t.id];
    return r.reverse
        ? ('${x.id}:reverse', right, left, const [], x)
        : (x.id, left, right, x.conditions.catalysts, x);
  }

  void _contracts(MapReach r) {
    final list = c.factory.contractsOf(r.map.id);
    bool chapterOpen(int chapter) =>
        chapter <= 1 ||
        r.unlocks.contains('chapter.$chapter') ||
        list.where((k) => k.chapter < chapter).every((k) => r.done.contains(k.id));
    for (final k in list) {
      if (r.done.contains(k.id)) continue;
      if (!chapterOpen(k.chapter)) break; // contracts come in order
      if (!k.wants.keys.every(r.makes.contains)) break;
      r.done.add(k.id);
      r.unlocks.addAll(k.unlock);
    }
  }

  void _lab() {
    for (final b in c.reagents.values) {
      if (!b.later || (b.storage != null && factoryMakes.contains(b.storage))) bottles.add(b.id);
    }
    for (final q in c.equipment.values) {
      if (q.storage == null || factoryMakes.contains(q.storage)) tools.add(q.id);
    }
    lab = LabReach.of(c, bottles: bottles, tools: tools);
    for (final id in lab.reactions) {
      final x = c.reactions[id.split(':').first]!;
      if (x.blueprint != null && !id.contains(':')) {
        for (final r in maps.values) {
          r.unlocks.add('bp.${x.id}');
        }
        unlocks.add('bp.${x.id}');
      }
    }
  }

  void _cards() {
    for (final x in c.experiments.values) {
      if (x.bottles.every(bottles.contains) &&
          x.equipment.every(tools.contains) &&
          (x.unlock == null || unlocks.contains(x.unlock))) {
        experiments.add(x.id);
      }
    }
    cards.addAll(lab.cards);
    for (final k in c.cards.values) {
      switch (k.type) {
        case 'spell':
          if (k.rx.any((r) => recipes.contains(r) || recipes.contains('$r:reverse'))) {
            cards.add(k.id);
          }
        case 'process':
          if (k.process != null && recipes.contains(k.process)) cards.add(k.id);
        case 'substance':
          if (factoryMakes.contains(k.subject)) cards.add(k.id);
        case 'machine':
          if (unlocks.contains(k.subject)) cards.add(k.id);
      }
    }
  }
}
