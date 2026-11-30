import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart';

/// One amount in a recipe, in packets (1 packet = 1 mol, §5.1).
class Amount {
  const Amount(this.id, this.n);
  final String id;
  final double n;
}

/// A Factory recipe resolved from the data: a reaction (in either
/// direction) or a nominal process, with ordered inputs and outputs.
class RecipeDef {
  RecipeDef({
    required this.key,
    required this.inputs,
    required this.outputs,
    required this.cycle,
    this.catalysts = const [],
    this.heat = 0,
    this.reaction,
    this.reverse = false,
    this.maps,
  });

  /// Maps where the recipe exists; null = everywhere.
  final List<String>? maps;
  bool onMap(String map) => maps == null || maps!.contains(map);

  /// `rx.id`, `rx.id:reverse` or `pr.id`.
  final String key;
  final List<Amount> inputs;
  final List<Amount> outputs;
  final int cycle;
  final List<String> catalysts;

  /// Heat per cycle; exothermic recipes give energy back (§5.6).
  final double heat;
  final Reaction? reaction;
  final bool reverse;
}

/// A machine type with its ports and recipes.
class MachineDef {
  MachineDef(this.machine, this.recipes, this.inPorts, this.outPorts);
  final Machine machine;
  final List<RecipeDef> recipes;
  final int inPorts;
  final int outPorts;

  String get id => machine.id;
  int get w => machine.size.$1;
  int get h => machine.size.$2;
}

/// Everything the simulation needs from the content, resolved once.
class FactoryCatalog {
  FactoryCatalog(this.content) {
    for (final m in content.machines.values) {
      final recipes = <RecipeDef>[];
      for (final r in m.recipes) {
        final d = _recipe(r);
        if (d != null) recipes.add(d);
      }
      var ins = recipes.fold(0, (a, r) => r.inputs.length > a ? r.inputs.length : a);
      var outs = recipes.fold(0, (a, r) => r.outputs.length > a ? r.outputs.length : a);
      if (m.extract != null) outs = outs < 1 ? 1 : outs;
      if (m.caps.contains('vent')) ins = 0;
      machines[m.id] = MachineDef(m, recipes, ins, outs);
    }
  }

  final ChemContent content;
  final Map<String, MachineDef> machines = {};

  FactoryData get data => content.factory;

  RecipeDef? _recipe(Recipe r) {
    if (r.process != null) {
      final p = content.processes[r.process];
      if (p == null) return null;
      return RecipeDef(
        key: p.id,
        inputs: [for (final e in p.inputs.entries) Amount(e.key, e.value)],
        outputs: [for (final e in p.outputs.entries) Amount(e.key, e.value)],
        cycle: r.cycle,
        maps: r.maps,
      );
    }
    final x = content.reactions[r.rx];
    if (x == null) return null;
    List<Amount> side(List<Term> t) => [for (final e in t) Amount(e.id, e.coef.toDouble())];
    final left = side(x.equation.left), right = side(x.equation.right);
    final rev = r.reverse;
    return RecipeDef(
      key: rev ? '${x.id}:reverse' : x.id,
      inputs: rev ? right : left,
      outputs: rev ? left : right,
      cycle: r.cycle,
      catalysts: rev ? const [] : x.conditions.catalysts,
      heat: rev ? (x.reverse?.heat ?? -x.heat) : x.heat,
      reaction: x,
      reverse: rev,
      maps: r.maps,
    );
  }

  /// Solids ride belts; liquids and gases flow in pipes (§5.3).
  bool isSolid(String id) {
    final s = content.substances[id];
    if (s != null) return s.state == MatterState.s;
    return content.materials[id]?.state == MatterState.s;
  }

  /// Build cost of a machine or part.
  int cost(String def) => content.machines[def]?.cost ?? data.parts[def]?.cost ?? 0;
}
