import 'package:chem_content/chem_content.dart';
import 'package:factory_core/factory_core.dart';
import 'package:flutter/foundation.dart';

/// Something worth a short message on the Factory screen.
class FactoryNews {
  FactoryNews.bonus(this.coins) : kind = 'bonus', id = null;
  FactoryNews.blueprint(String rx) : kind = 'blueprint', id = rx, coins = 0;
  FactoryNews.bottle(String bottle) : kind = 'bottle', id = bottle, coins = 0;
  FactoryNews.missed() : kind = 'missed', id = null, coins = 0;
  FactoryNews.map(String map) : kind = 'map', id = map, coins = 0;
  final String kind;
  final String? id;
  final int coins;
}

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
    world = FactoryWorld(catalog);
    if (state != null) this.state = state;
  }

  final ChemContent content;
  final FactoryCatalog catalog;

  /// Every map's factory (§5.10); one of them is on screen.
  FactoryWorld get world => _world;
  set world(FactoryWorld w) {
    _world = w;
    _missed = w.state.endlessMissed;
    _maps = w.openMaps.length;
  }

  late FactoryWorld _world;
  int _missed = 0;
  int _maps = 1;

  /// The factory on screen.
  FactoryState get state => world.state;
  set state(FactoryState s) {
    world.states[s.mapId] = s;
    world.active = s.mapId;
  }

  /// Goes to another map (biome); its factory starts on the first visit.
  void enterMap(String map) {
    if (map == world.active || !world.enter(map)) return;
    _resetTools();
    _missed = state.endlessMissed;
    _changed();
    notifyListeners();
  }

  /// "Nová fabrika" (§5.10): this map starts again with a lasting bonus.
  bool newFactory() {
    final s = world.newFactory(world.active);
    if (s == null) return false;
    _resetTools();
    _missed = 0;
    _changed();
    notifyListeners();
    return true;
  }

  void _resetTools() {
    tool = FactoryTool.inspect;
    selected = null;
    inspected = null;
    flows = false;
  }

  /// Watches what the simulation did on its own: a missed endless
  /// contract, a biome that opened.
  void _watch() {
    final s = state;
    if (s.endlessMissed > _missed) news.add(FactoryNews.missed());
    _missed = s.endlessMissed;
    final open = world.openMaps;
    if (open.length > _maps) news.add(FactoryNews.map(open.last.id));
    _maps = open.length;
  }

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
    if (ran) {
      _watch();
      notifyListeners();
    }
  }

  // ------------------------------------------------------------------ toolbar

  /// Machines and parts in the toolbar, unlocked or not, in a stable order.
  List<String> get palette => [
    for (final p in content.factory.parts.values)
      if (p.kind != 'storage') p.id,
    for (final m in content.machines.values)
      if (m.chapter <= content.releasedChapters || unlocked(m.id)) m.id,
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
    if (ok) {
      if (state.lastBonus > 0) news.add(FactoryNews.bonus(state.lastBonus));
      _watch();
      _changed();
    }
    notifyListeners();
    return ok;
  }

  void setCatalyst(String? k) {
    final id = inspected;
    if (id != null && state.setCatalyst(id, k)) _changed();
    notifyListeners();
  }

  /// Recipes the released chapters can run at all (others stay hidden).
  late final Set<String> _playable = GameReach.of(content).recipes;

  bool recipeShown(MachineEntity m, int index) {
    final r = catalog.machines[m.def]!.recipes[index];
    return r.onMap(state.mapId) && _playable.contains(r.key);
  }

  /// Whether recipe [index] of the inspected machine still waits for its
  /// LAB discovery (blueprint).
  bool recipeLocked(MachineEntity m, int index) {
    final d = catalog.machines[m.def]!;
    return state.recipeLocked(d, d.recipes[index]);
  }

  /// A LAB discovery brings a blueprint (§14 M4).
  /// The last free chapter (§13); null once the full game is bought.
  set chapterLimit(int? v) {
    world.chapterLimit = v;
    notifyListeners();
  }

  void blueprint(String rx) {
    if (world.blueprint(rx)) {
      news.add(FactoryNews.blueprint(rx));
      _changed();
      notifyListeners();
    }
  }

  /// "Vyrob ve velkém" from a Lexikon card: the machine in the toolbar.
  void focusMachine(String def) {
    if (unlocked(def)) {
      selected = def;
      tool = FactoryTool.build;
    }
    notifyListeners();
  }

  /// Messages for the screen to show once (bonus, blueprint, new bottle).
  final List<FactoryNews> news = [];

  List<FactoryNews> drainNews() {
    final out = List.of(news);
    news.clear();
    return out;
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
    if (state.contractsDone.isNotEmpty || state.generation > 0) return null;
    if (state.mapId != content.factory.maps.keys.first) return null;
    for (final g in guide) {
      final e = state.at((g.x, g.y));
      if (e == null || e.def != g.def) return g;
    }
    return null;
  }
}
