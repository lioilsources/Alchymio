import 'package:chem_content/chem_content.dart';
import 'package:factory_core/factory_core.dart';
import 'package:flutter/foundation.dart';

/// What a tap on the map does.
enum FactoryTool { inspect, build, demolish }

/// One piece of the guided first salt works (§14 M3: first five minutes
/// without text; a hand points at the next piece).
class GuideStep {
  const GuideStep(this.def, this.x, this.y, [this.dir = Dir.e]);
  final String def;
  final int x;
  final int y;
  final Dir dir;
}

/// The Factory as the app sees it: the simulation plus tools, time, saving
/// and the guide. Pure logic; widgets and the Flame view only read and call.
class FactoryController extends ChangeNotifier {
  FactoryController(this.content, {FactoryState? state}) : catalog = FactoryCatalog(content) {
    this.state = state ?? FactoryState(catalog, content.factory.maps.keys.first);
  }

  final ChemContent content;
  final FactoryCatalog catalog;
  late FactoryState state;

  FactoryTool tool = FactoryTool.inspect;

  /// Machine or part chosen in the toolbar.
  String? selected;
  int rotation = 0;

  /// Entity shown in the inspector.
  int? inspected;

  /// "Co kam teče": dim the map, light up the flows (§5.12).
  bool flows = false;

  /// Seconds of simulation not yet turned into ticks.
  double _pending = 0;

  /// Fraction of the next tick, for smooth drawing.
  double get phase => _pending * ticksPerSecond;

  /// Called after every change worth saving.
  VoidCallback? onChanged;

  // ------------------------------------------------------------------ time

  /// Advances real time; runs whole ticks at 10 per second (§5.1).
  void advance(double seconds) {
    _pending += seconds.clamp(0, 0.5);
    var ran = false;
    while (_pending >= 1 / ticksPerSecond) {
      _pending -= 1 / ticksPerSecond;
      state.step();
      ran = true;
    }
    if (ran) notifyListeners();
  }

  // ------------------------------------------------------------------ toolbar

  /// Machines and parts in the toolbar, unlocked or not, in a stable order.
  List<String> get palette => [
    for (final p in content.factory.parts.values)
      if (p.kind != 'storage') p.id,
    for (final m in content.machines.values)
      if (m.chapter <= 2) m.id,
  ];

  bool unlocked(String def) => state.unlocks.contains(def);

  void pick(String def) {
    if (!unlocked(def)) return;
    if (selected == def && tool == FactoryTool.build) {
      selected = null;
      tool = FactoryTool.inspect;
    } else {
      selected = def;
      tool = FactoryTool.build;
    }
    notifyListeners();
  }

  void demolishMode() {
    tool = tool == FactoryTool.demolish ? FactoryTool.inspect : FactoryTool.demolish;
    selected = null;
    notifyListeners();
  }

  void rotateSelection() {
    rotation = (rotation + 1) % 4;
    notifyListeners();
  }

  void toggleFlows() {
    flows = !flows;
    notifyListeners();
  }

  bool isLine(String? def) {
    final k = content.factory.parts[def]?.kind;
    return k == 'belt' || k == 'pipe';
  }

  // ------------------------------------------------------------------ map input

  /// A tap on a cell: build, demolish or open the inspector.
  BuildCheck? tap(Cell c) {
    BuildCheck? result;
    switch (tool) {
      case FactoryTool.build:
        final def = selected!;
        result = state.canBuild(def, c.$1, c.$2, rot: rotation);
        if (result == BuildCheck.ok) {
          state.build(def, c.$1, c.$2, rot: rotation, dir: Dir.values[rotation].cw);
          _changed();
        }
      case FactoryTool.demolish:
        final e = state.at(c);
        if (e != null && state.demolish(e.id)) _changed();
      case FactoryTool.inspect:
        inspected = state.at(c)?.id;
    }
    notifyListeners();
    return result;
  }

  Cell? _lineLast;
  Dir? _lineDir;

  /// Belts and pipes are drawn with a finger; the direction is the
  /// direction of the drag (§5.12).
  void lineStart(Cell c) {
    _lineLast = c;
    _lineDir = null;
  }

  void lineTo(Cell c) {
    var last = _lineLast;
    if (last == null || !isLine(selected)) return;
    while (last != c) {
      final dx = c.$1 - last!.$1, dy = c.$2 - last.$2;
      final d = dx.abs() >= dy.abs() ? (dx > 0 ? Dir.e : Dir.w) : (dy > 0 ? Dir.s : Dir.n);
      _layLine(last, d);
      last = stepCell(last, d);
      _lineDir = d;
    }
    _lineLast = last;
  }

  void lineEnd() {
    final last = _lineLast;
    if (last != null && _lineDir != null) _layLine(last, _lineDir!);
    _lineLast = null;
    _lineDir = null;
    _changed();
    notifyListeners();
  }

  void _layLine(Cell c, Dir d) {
    final e = state.at(c);
    if (e is Belt && e.def == selected) {
      e.dir = d;
    } else if (e is Pipe && e.def == selected) {
      e.dir = d;
    } else if (e == null) {
      state.build(selected!, c.$1, c.$2, dir: d);
    }
  }

  // ------------------------------------------------------------------ inspector

  Entity? get inspectedEntity => inspected == null ? null : state.byId(inspected!);

  void closeInspector() {
    inspected = null;
    notifyListeners();
  }

  void setRecipe(int index) {
    final id = inspected;
    if (id == null) return;
    state.setRecipe(id, index);
    _changed();
    notifyListeners();
  }

  void rotateInspected() {
    final id = inspected;
    if (id != null && state.rotate(id)) _changed();
    notifyListeners();
  }

  void demolishInspected() {
    final id = inspected;
    if (id != null && state.demolish(id)) {
      inspected = null;
      _changed();
    }
    notifyListeners();
  }

  void setDispense(String? s) {
    state.warehouse.dispense = s;
    _changed();
    notifyListeners();
  }

  void setFilter(String? s) {
    final e = inspectedEntity;
    if (e is Node) e.filter = s;
    _changed();
    notifyListeners();
  }

  void setBridgeLength(int n) {
    final e = inspectedEntity;
    if (e is Node) e.length = n.clamp(1, 3);
    _changed();
    notifyListeners();
  }

  bool deliver(String contract) {
    final ok = state.deliver(contract);
    if (ok) _changed();
    notifyListeners();
    return ok;
  }

  void _changed() => onChanged?.call();

  // ------------------------------------------------------------------ guide

  /// The first salt works, laid out next to the sea and the warehouse.
  static const guide = [
    GuideStep('m.solar_panel', 5, 1),
    GuideStep('m.pump', 4, 10),
    GuideStep('p.pipe', 5, 10),
    GuideStep('p.pipe', 6, 10),
    GuideStep('m.evaporator', 7, 10),
    GuideStep('p.belt', 9, 10),
    GuideStep('p.belt', 10, 10),
    GuideStep('p.belt', 11, 10, Dir.s),
    GuideStep('p.belt', 11, 11, Dir.s),
    GuideStep('p.belt', 11, 12, Dir.s),
    GuideStep('p.belt', 11, 13, Dir.s),
    GuideStep('p.pipe', 9, 11, Dir.s),
    GuideStep('p.pipe', 9, 12, Dir.s),
    GuideStep('p.pipe', 9, 13, Dir.s),
    GuideStep('p.pipe', 9, 14),
    GuideStep('p.pipe', 10, 14),
  ];

  /// The next guide piece not built yet, or null once the first contract
  /// is done (the guide is only for the first minutes).
  GuideStep? get nextGuide {
    if (state.contractsDone.isNotEmpty) return null;
    for (final g in guide) {
      final e = state.at((g.x, g.y));
      if (e == null || e.def != g.def) return g;
    }
    return null;
  }
}
