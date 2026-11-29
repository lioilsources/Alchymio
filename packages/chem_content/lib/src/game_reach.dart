import 'package:chem_core/chem_core.dart';

import 'content_models.dart';
import 'lab_reach.dart';
import 'loader.dart';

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

  factory GameReach.of(ChemContent c) {
    final g = GameReach._(c)..unlocks.addAll(c.factory.startUnlocks);
    var changed = true;
    while (changed) {
      final before = g._size;
      g._factory();
      g._contracts();
      g._lab();
      changed = g._size != before;
    }
    g._cards();
    return g;
  }

  int get _size =>
      unlocks.length +
      factoryMakes.length +
      recipes.length +
      bottles.length +
      tools.length +
      contractsDone.length;

  void _factory() {
    final f = c.factory;
    for (final m in c.machines.values) {
      if (!unlocks.contains(m.id)) continue;
      final e = m.extract;
      if (e == null) continue;
      if (e.what != 'deposit') {
        factoryMakes.add(e.what);
        continue;
      }
      for (final map in f.maps.values) {
        for (var y = 0; y < map.height; y++) {
          for (var x = 0; x < map.width; x++) {
            final t = map.rows[y][x];
            final sub = map.deposits[t];
            if (sub == null) continue;
            final need = map.depositUnlocks[t];
            if (need != null && !unlocks.contains(need)) continue;
            final inPlot = map.plots.any(
              (p) =>
                  (p.unlock == null || unlocks.contains(p.unlock)) && x < p.width && y < p.height,
            );
            if (!inPlot) continue;
            factoryMakes.add(sub);
          }
        }
      }
    }
    var more = true;
    while (more) {
      more = false;
      for (final m in c.machines.values) {
        if (!unlocks.contains(m.id)) continue;
        for (final r in m.recipes) {
          final io = _io(r);
          if (io == null) continue;
          final (key, ins, outs, cats, x) = io;
          if (recipes.contains(key)) continue;
          if (x?.blueprint == m.id && !unlocks.contains('bp.${x!.id}')) continue;
          if (!cats.every((k) => unlocks.contains('cat.$k'))) continue;
          if (!ins.every(factoryMakes.contains)) continue;
          recipes.add(key);
          factoryMakes.addAll(outs);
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

  bool _chapterOpen(int chapter) =>
      chapter <= 1 ||
      unlocks.contains('chapter.$chapter') ||
      c.factory.contracts
          .where((k) => k.chapter < chapter)
          .every((k) => contractsDone.contains(k.id));

  void _contracts() {
    for (final k in c.factory.contracts) {
      if (contractsDone.contains(k.id)) continue;
      if (!_chapterOpen(k.chapter)) break; // contracts come in order
      if (!k.wants.keys.every(factoryMakes.contains)) break;
      contractsDone.add(k.id);
      unlocks.addAll(k.unlock);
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
      if (x.blueprint != null && !id.contains(':')) unlocks.add('bp.${x.id}');
    }
  }

  void _cards() {
    for (final x in c.experiments.values) {
      if (x.bottles.every(bottles.contains) && x.equipment.every(tools.contains)) {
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
