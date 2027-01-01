import 'dart:convert';
import 'dart:math' as math;

import 'package:chem_content/chem_content.dart';

import 'catalog.dart';
import 'endless.dart';
import 'entities.dart';
import 'geometry.dart';

/// Why something cannot be built here.
enum BuildCheck {
  ok,
  locked,
  noCoins,
  outOfPlot,
  blocked,
  needsWater,
  needsDeposit,
  needsSoil,
  unique,
}

/// Ticks per second of the simulation (§5.1).
const ticksPerSecond = 10;

/// Belts move one slot every this many ticks (2 packets per second).
const beltEvery = 5;

/// Pipes move at most this much per tick (2 packets per second).
const pipeFlow = 0.2;
const pipeCapacity = 8.0;
const tankCapacity = 200.0;

/// A warehouse sample of this many packets puts a bottle on the LAB shelf (§5.8).
const sampleSize = 10.0;

/// Portfolio medals: bronze, silver, gold at these totals (§5.8).
const medalSteps = {'bronze': 10.0, 'silver': 100.0, 'gold': 1000.0};

/// A machine red this long counts as waste (one minute).
const wasteTicks = 600;

/// Eco score from which a contract pays a clean-production bonus (§5.7).
const ecoBonusFrom = 90;
const ecoBonusShare = 0.2;

/// Offline production is capped at two hours (§5.11).
const maxOfflineSeconds = 2 * 60 * 60;

/// Flows count as steady after this many full buckets (30 s) without a
/// change that could stop them.
const steadyBuckets = 5;

/// Each New factory adds this share to the coins of every contract (§5.10).
const restartBonus = 0.25;

/// The whole Factory of one map. Deterministic: no clock, no randomness;
/// the same state and inputs always give the same result (§5.1).
class FactoryState {
  FactoryState(this.catalog, this.mapId, {this.generation = 0}) : map = catalog.data.maps[mapId]! {
    coins = catalog.data.startCoinsOf(mapId);
    unlocks.addAll(catalog.data.startUnlocksOf(mapId));
    final (sx, sy) = map.storageAt;
    _add(Storage(_nextId++, 'p.storage', sx, sy));
  }

  final FactoryCatalog catalog;
  final String mapId;

  /// The last chapter the player may play (§13: K1–K3 are free); null when
  /// the whole game is bought. Not saved: it follows the purchase.
  int? chapterLimit;
  final FactoryMap map;

  /// How many times this map was started again as a New factory (§5.10).
  /// Every one adds [restartBonus] to the coins of each contract, for good.
  final int generation;

  /// Endless contracts after the story (§5.10), see `endless.dart`.
  Contract? endless;
  int endlessIndex = 0;
  int endlessStart = 0;
  double endlessVentAt = 0;

  /// Endless contracts that ran out (time or vent limit) and were replaced.
  int endlessMissed = 0;

  int tick = 0;
  int coins = 0;

  /// The biggest plot whose unlock the player has (§5.9 "větší pozemek").
  Plot get plot {
    var best = map.plots.first;
    for (final p in map.plots) {
      if (p.unlock == null || unlocks.contains(p.unlock)) {
        if (p.width * p.height >= best.width * best.height) best = p;
      }
    }
    return best;
  }

  int get buildWidth => plot.width;
  int get buildHeight => plot.height;

  bool inPlot(Cell c) => inMap(c) && c.$1 < buildWidth && c.$2 < buildHeight;
  int _nextId = 1;
  final Set<String> unlocks = {};
  final List<String> contractsDone = [];

  /// Packets in the warehouse.
  final Map<String, double> storage = {};

  /// Packets that ever reached the warehouse (Portfolio, §5.8).
  final Map<String, double> delivered = {};

  /// Packets let out through chimneys.
  final Map<String, double> vented = {};

  /// Substances the warehouse has held at least [sampleSize] of (LAB shelf).
  final Set<String> samples = {};

  /// Machine types ever built (Lexikon machine cards, §7.1).
  final Set<String> built = {};

  /// Recipe keys that finished at least one cycle (Lexikon spells).
  final Set<String> recipesRun = {};

  /// Portfolio: product → medals (`bronze`, `silver`, `gold`, `clean`, `nowaste`).
  final Map<String, Set<String>> medals = {};

  /// Harmful packets vented when a product first arrived ("clean line").
  final Map<String, double> _harmAtFirst = {};

  /// Coins of the clean-production bonus paid with the last contract.
  int lastBonus = 0;

  /// Energy this tick: produced and wanted (§5.6).
  double energyMade = 0;
  double energyWanted = 0;

  final List<Entity> entities = [];
  final Map<int, int> _occupied = {};

  /// Warehouse inflow minus what it handed out, in buckets of
  /// [_bucketTicks] (steady rates, §5.11).
  static const _bucketTicks = 60;
  static const _buckets = 10;
  final List<Map<String, double>> _flow = [{}];

  /// What the warehouse handed out while [_flow] was measured.
  String? _flowDispense;
  bool get _flowValid => _flowDispense == warehouse.dispense;

  /// Starts measuring again: the old flows say nothing about a factory that
  /// lost a piece or runs something else.
  void _forgetFlow() {
    _flow
      ..clear()
      ..add({});
    _flowDispense = warehouse.dispense;
  }

  FactoryData get data => catalog.data;
  Storage get warehouse => entities.whereType<Storage>().first;

  /// Share of the energy demand that is met, 0–1.
  double get energyFactor =>
      energyWanted <= 0 ? 1 : math.min(1, energyMade / energyWanted).toDouble();

  // ------------------------------------------------------------------ grid

  int _key(Cell c) => c.$2 * map.width + c.$1;

  bool inMap(Cell c) => c.$1 >= 0 && c.$2 >= 0 && c.$1 < map.width && c.$2 < map.height;

  /// Tile letter: `.` ground, `~` water, `#` rock, or a deposit letter.
  String tile(Cell c) => map.rows[c.$2][c.$1];

  /// Crop of a field tile (farm, §5.2).
  String? soilAt(Cell c) => map.soils[tile(c)];

  /// Substance of a deposit tile, if it may be drilled now.
  String? depositAt(Cell c) {
    final t = tile(c);
    final sub = map.deposits[t];
    if (sub == null) return null;
    final need = map.depositUnlocks[t];
    return need == null || unlocks.contains(need) ? sub : null;
  }

  Entity? at(Cell c) {
    if (!inMap(c)) return null;
    final id = _occupied[_key(c)];
    return id == null ? null : byId(id);
  }

  Entity? byId(int id) {
    for (final e in entities) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Size of a definition after rotation.
  (int, int) sizeOf(String def, int rot) {
    final m = catalog.machines[def];
    if (m != null) return rotatedSize(m.w, m.h, rot);
    return data.parts[def]?.kind == 'storage' ? (3, 3) : (1, 1);
  }

  List<Cell> footprint(String def, int x, int y, int rot) {
    final (w, h) = sizeOf(def, rot);
    return [
      for (var dy = 0; dy < h; dy++)
        for (var dx = 0; dx < w; dx++) (x + dx, y + dy),
    ];
  }

  List<Cell> cellsOf(Entity e) => footprint(e.def, e.x, e.y, e is MachineEntity ? e.rot : 0);

  void _add(Entity e) {
    entities.add(e);
    for (final c in cellsOf(e)) {
      _occupied[_key(c)] = e.id;
    }
  }

  List<Port> portsOf(MachineEntity m) {
    final d = catalog.machines[m.def]!;
    return layoutPorts(d.w, d.h, d.inPorts, d.outPorts, m.origin, m.rot);
  }

  RecipeDef? recipeOf(MachineEntity m) {
    final d = catalog.machines[m.def]!;
    return m.recipe >= 0 && m.recipe < d.recipes.length ? d.recipes[m.recipe] : null;
  }

  /// Substance each port carries with the chosen recipe (null = blanked).
  String? portSubstance(MachineEntity m, Port p) {
    final d = catalog.machines[m.def]!;
    if (!p.input && d.machine.extract != null) return _extracted(m);
    final r = recipeOf(m);
    if (r == null) return null;
    final list = p.input ? r.inputs : r.outputs;
    return p.index < list.length ? list[p.index].id : null;
  }

  String? _extracted(MachineEntity m) {
    final e = catalog.machines[m.def]!.machine.extract!;
    if (e.what == 'soil') {
      for (final c in cellsOf(m)) {
        final s = soilAt(c);
        if (s != null) return s;
      }
      return null;
    }
    if (e.what != 'deposit') return map.extract[m.def] ?? e.what;
    for (final c in cellsOf(m)) {
      final s = depositAt(c);
      if (s != null) return s;
    }
    return null;
  }

  // ------------------------------------------------------------------ build

  BuildCheck canBuild(String def, int x, int y, {int rot = 0}) {
    if (!unlocks.contains(def)) return BuildCheck.locked;
    if (data.parts[def]?.kind == 'storage') return BuildCheck.unique;
    if (coins < catalog.cost(def)) return BuildCheck.noCoins;
    final cells = footprint(def, x, y, rot);
    for (final c in cells) {
      if (!inPlot(c)) return BuildCheck.outOfPlot;
      if (_occupied.containsKey(_key(c))) return BuildCheck.blocked;
    }
    final m = catalog.machines[def]?.machine;
    final on = m?.extract?.on;
    final tiles = cells.map(tile).toList();
    if (on == 'water') {
      return tiles.every((t) => t == '~') ? BuildCheck.ok : BuildCheck.needsWater;
    }
    if (tiles.any((t) => t == '~' || t == '#')) return BuildCheck.blocked;
    if (on == 'deposit' && !cells.any((c) => depositAt(c) != null)) {
      return BuildCheck.needsDeposit;
    }
    if (on == 'soil' && !cells.any((c) => soilAt(c) != null)) return BuildCheck.needsSoil;
    return BuildCheck.ok;
  }

  /// Builds and pays; returns the new entity or null.
  Entity? build(String def, int x, int y, {int rot = 0, Dir dir = Dir.e}) {
    if (canBuild(def, x, y, rot: rot) != BuildCheck.ok) return null;
    coins -= catalog.cost(def);
    final id = _nextId++;
    final Entity e;
    final part = data.parts[def];
    if (part == null) {
      e = MachineEntity(id, def, x, y, rot % 4);
      final d = catalog.machines[def]!;
      final here = [
        for (var i = 0; i < d.recipes.length; i++)
          if (d.recipes[i].onMap(mapId)) i,
      ];
      if (here.length == 1 && !recipeLocked(d, d.recipes[here.single])) {
        (e as MachineEntity).recipe = here.single;
      }
      built.add(def);
    } else {
      e = switch (part.kind) {
        'belt' => Belt(id, def, x, y, dir),
        'pipe' => Pipe(id, def, x, y, dir),
        _ => Node(id, def, x, y, dir, part.kind),
      };
    }
    _add(e);
    return e;
  }

  /// Removes and refunds the full price (§5.12). The warehouse stays.
  bool demolish(int id) {
    final e = byId(id);
    if (e == null || e is Storage) return false;
    entities.remove(e);
    _occupied.removeWhere((_, v) => v == id);
    coins += catalog.cost(e.def);
    _forgetFlow();
    return true;
  }

  /// Turns a machine a quarter clockwise, if it still fits.
  bool rotate(int id) {
    final e = byId(id);
    if (e is! MachineEntity) {
      if (e is Belt) e.dir = e.dir.cw;
      if (e is Pipe) e.dir = e.dir.cw;
      if (e is Node) e.dir = e.dir.cw;
      if (e != null) _forgetFlow();
      return e != null;
    }
    final next = (e.rot + 1) % 4;
    final mine = cellsOf(e).map(_key).toSet();
    for (final c in footprint(e.def, e.x, e.y, next)) {
      if (!inPlot(c)) return false;
      final k = _key(c);
      if (_occupied.containsKey(k) && !mine.contains(k)) return false;
      if ('~#'.contains(tile(c))) return false;
    }
    _occupied.removeWhere((_, v) => v == id);
    e.rot = next;
    for (final c in cellsOf(e)) {
      _occupied[_key(c)] = id;
    }
    _forgetFlow();
    return true;
  }

  /// A recipe whose reaction must first be discovered in the LAB: the
  /// blueprint (`bp.<rx>`) comes from the discovery (§14 M4).
  bool recipeLocked(MachineDef d, RecipeDef r) {
    if (!r.onMap(mapId)) return true;
    final x = r.reaction;
    return x != null && x.blueprint == d.id && !unlocks.contains(blueprintUnlock(x.id));
  }

  static String blueprintUnlock(String rx) => 'bp.$rx';

  /// Catalysts that may go into a machine's slot (`cat.<id>` unlocks).
  List<String> catalystsFor(MachineEntity m) {
    final r = recipeOf(m);
    if (r == null) return const [];
    return [
      for (final k in r.catalysts)
        if (unlocks.contains('cat.$k')) k,
    ];
  }

  /// Puts a catalyst into the slot; it is never used up (§5.6).
  bool setCatalyst(int id, String? k) {
    final e = byId(id);
    if (e is! MachineEntity) return false;
    if (!catalog.machines[e.def]!.machine.caps.contains('catalyst_slot')) return false;
    if (k != null && !unlocks.contains('cat.$k')) return false;
    e.catalyst = k;
    _forgetFlow();
    return true;
  }

  /// Chooses a recipe; buffers that do not fit the new one are lost.
  void setRecipe(int id, int index) {
    final e = byId(id);
    if (e is! MachineEntity) return;
    final d = catalog.machines[e.def]!;
    if (index < -1 || index >= d.recipes.length) return;
    if (index >= 0 && recipeLocked(d, d.recipes[index])) return;
    _forgetFlow();
    e.recipe = index;
    e.progress = 0;
    final r = recipeOf(e);
    final keep = {...?r?.inputs.map((a) => a.id)};
    e.inBuf.removeWhere((k, _) => !keep.contains(k));
    e.outBuf.clear();
  }

  // ------------------------------------------------------------------ flow

  /// Offers [n] of [s] to the cell [c], entering through its side [from].
  /// Returns how much was taken.
  double offer(Cell c, Dir from, String s, double n) {
    final e = at(c);
    if (e == null || n <= 0) return 0;
    final solid = catalog.isSolid(s);
    switch (e) {
      case Belt():
        if (!solid || from == e.dir || e.slots[0] != null || n < 1) return 0;
        e.slots[0] = s;
        return 1;
      case Pipe():
        if (solid || from == e.dir) return 0;
        if (e.substance != null && e.substance != s && e.amount > 1e-9) {
          e.mismatch = true;
          return 0;
        }
        final take = math.min(n, pipeCapacity - e.amount);
        if (take <= 0) return 0;
        e.substance = s;
        e.amount += take;
        return take;
      case Node():
        return _offerNode(e, from, s, n, solid);
      case Storage():
        if (c == e.outPortCell && from == Dir.s) return 0;
        final take = solid ? (n >= 1 ? 1.0 : 0.0) : n;
        _store(s, take);
        return take;
      case MachineEntity():
        return _offerMachine(e, c, from, s, n, solid);
    }
  }

  double _offerNode(Node e, Dir from, String s, double n, bool solid) {
    final back = e.dir.opposite;
    final ok = switch (e.kind) {
      'splitter' || 'bridge' => from == back,
      'sorter' => from == back && s == e.filter,
      'tank' => from != e.dir && !solid,
      _ => from != e.dir,
    };
    if (!ok) return 0;
    if (e.amount > 1e-9 && e.substance != s) return 0;
    final cap = e.kind == 'tank' ? tankCapacity : (solid ? 1.0 : 2.0);
    final take = solid ? (n >= 1 && e.amount < 1 ? 1.0 : 0.0) : math.min(n, cap - e.amount);
    if (take <= 0) return 0;
    e.substance = s;
    e.amount += take;
    return take;
  }

  double _offerMachine(MachineEntity m, Cell c, Dir from, String s, double n, bool solid) {
    final d = catalog.machines[m.def]!;
    if (d.machine.caps.contains('vent')) {
      vented[s] = (vented[s] ?? 0) + n;
      return n;
    }
    for (final p in portsOf(m)) {
      if (!p.input || p.cell != c || p.side != from) continue;
      if (portSubstance(m, p) != s) return 0;
      final need = recipeOf(m)!.inputs[p.index].n;
      final room = 2 * need - (m.inBuf[s] ?? 0);
      final take = solid ? (room >= 1 && n >= 1 ? 1.0 : 0.0) : math.min(n, room);
      if (take <= 0) return 0;
      m.inBuf[s] = (m.inBuf[s] ?? 0) + take;
      return take;
    }
    return 0;
  }

  void _store(String s, double n) {
    _receive(s, n);
    final b = _flow.last;
    b[s] = (b[s] ?? 0) + n;
  }

  /// Counts packets into the warehouse: samples and medals (§5.8).
  void _receive(String s, double n) {
    final before = delivered[s] ?? 0;
    if (before == 0) _harmAtFirst[s] = harmfulVented;
    storage[s] = (storage[s] ?? 0) + n;
    final after = before + n;
    delivered[s] = after;
    if ((storage[s] ?? 0) >= sampleSize - 1e-9) samples.add(s);
    final got = medals[s] ?? <String>{};
    medalSteps.forEach((m, at) {
      if (after >= at - 1e-9) got.add(m);
    });
    if (before < medalSteps['silver']! - 1e-9 && after >= medalSteps['silver']! - 1e-9) {
      if (harmfulVented <= (_harmAtFirst[s] ?? 0) + 1e-9) got.add('clean');
      if (!entities.whereType<MachineEntity>().any((m) => m.fullTicks >= wasteTicks)) {
        got.add('nowaste');
      }
    }
    if (got.isNotEmpty) medals[s] = got;
  }

  /// Harmful packets let out so far (eco score, "clean line").
  double get harmfulVented {
    var harm = 0.0;
    // In a fixed order: a loaded game must add up to the very same number.
    for (final s in vented.keys.toList()..sort()) {
      if (!data.harmlessVent.contains(s)) harm += vented[s]!;
    }
    return harm;
  }

  /// Pushes from a buffer out through side [dir] of cell [c].
  double _push(Cell c, Dir dir, String s, double have) {
    if (have <= 1e-9) return 0;
    final solid = catalog.isSolid(s);
    if (solid) {
      if (tick % beltEvery != 0 || have < 1 - 1e-9) return 0;
      return offer(stepCell(c, dir), dir.opposite, s, 1);
    }
    return offer(stepCell(c, dir), dir.opposite, s, math.min(have, pipeFlow));
  }

  // ------------------------------------------------------------------ step

  /// One simulation tick (0.1 s).
  void step() {
    if (!_flowValid) _forgetFlow();
    tick++;
    _energy();
    final factor = energyFactor;
    for (final e in List.of(entities)) {
      switch (e) {
        case Belt():
          _stepBelt(e);
        case Pipe():
          if (e.amount > 1e-9 && e.substance != null) {
            e.amount -= _push(e.origin, e.dir, e.substance!, e.amount);
          }
          if (e.amount <= 1e-9) {
            e.amount = 0;
            e.substance = null;
          }
        case Node():
          _stepNode(e);
        case Storage():
          final s = e.dispense;
          if (s != null) {
            final n = _push(e.outPortCell, Dir.s, s, storage[s] ?? 0);
            storage[s] = (storage[s] ?? 0) - n;
            if (n > 0) _flow.last[s] = (_flow.last[s] ?? 0) - n;
          }
        case MachineEntity():
          _stepMachine(e, factor);
      }
    }
    if (tick % 10 == 0) {
      if (endless == null) {
        ensureEndless();
      } else {
        _checkEndless();
      }
    }
    if (tick % _bucketTicks == 0) {
      _flow.add({});
      if (_flow.length > _buckets + 1) _flow.removeAt(0);
    }
  }

  void _stepBelt(Belt b) {
    if (tick % beltEvery != 0) return;
    final front = b.slots[3];
    if (front != null && offer(stepCell(b.origin, b.dir), b.dir.opposite, front, 1) >= 1) {
      b.slots[3] = null;
    }
    for (var i = 2; i >= 0; i--) {
      if (b.slots[i + 1] == null && b.slots[i] != null) {
        b.slots[i + 1] = b.slots[i];
        b.slots[i] = null;
      }
    }
  }

  void _stepNode(Node e) {
    final s = e.substance;
    if (s == null || e.amount <= 1e-9) {
      e.amount = 0;
      e.substance = null;
      return;
    }
    if (e.kind == 'bridge') {
      final exit = stepCell(e.origin, e.dir, e.length);
      e.amount -= _push(exit, e.dir, s, e.amount);
    } else if (e.kind == 'splitter') {
      final outs = [e.dir.ccw, e.dir, e.dir.cw];
      for (var k = 0; k < 3; k++) {
        final d = outs[(e.turn + k) % 3];
        final moved = _push(e.origin, d, s, e.amount);
        if (moved > 0) {
          e.amount -= moved;
          e.turn = (e.turn + k + 1) % 3;
          break;
        }
      }
    } else {
      e.amount -= _push(e.origin, e.dir, s, e.amount);
    }
    if (e.amount <= 1e-9) {
      e.amount = 0;
      e.substance = null;
    }
  }

  void _stepMachine(MachineEntity m, double factor) {
    final d = catalog.machines[m.def]!;
    final mac = d.machine;
    m.ranLastTick = false;
    if (mac.caps.contains('vent') || mac.power > 0 && d.recipes.isEmpty && mac.extract == null) {
      m.status = mac.power > 0 ? MachineStatus.running : MachineStatus.idle;
      return;
    }
    final ext = mac.extract;
    _stepMachineWork(m, d, factor, ext);
    m.fullTicks = m.status == MachineStatus.full ? m.fullTicks + 1 : 0;
    for (final p in portsOf(m)) {
      if (p.input) continue;
      final s = portSubstance(m, p);
      if (s == null) continue;
      m.outBuf[s] = (m.outBuf[s] ?? 0) - _push(p.cell, p.side, s, m.outBuf[s] ?? 0);
    }
  }

  void _stepMachineWork(MachineEntity m, MachineDef d, double factor, Extract? ext) {
    if (ext != null) {
      final s = _extracted(m);
      if (s == null) {
        m.status = MachineStatus.idle;
      } else if ((m.outBuf[s] ?? 0) >= 2) {
        m.status = MachineStatus.full;
      } else if (factor <= 0) {
        m.status = MachineStatus.noPower;
      } else {
        m.outBuf[s] = math.min(2, (m.outBuf[s] ?? 0) + ext.perTick * factor);
        m.status = factor < 1 ? MachineStatus.noPower : MachineStatus.running;
        m.ranLastTick = true;
      }
    } else {
      final r = recipeOf(m);
      if (r == null) {
        m.status = MachineStatus.idle;
      } else if (r.inputs.any((a) => (m.inBuf[a.id] ?? 0) < a.n - 1e-9) ||
          r.catalysts.any((k) => m.catalyst != k)) {
        m.status = MachineStatus.waiting;
      } else if (r.outputs.any((a) => (m.outBuf[a.id] ?? 0) + a.n > 2 * a.n + 1e-9)) {
        m.status = MachineStatus.full;
      } else if (factor <= 0) {
        m.status = MachineStatus.noPower;
      } else {
        m.progress += factor;
        m.ranLastTick = true;
        m.status = factor < 1 ? MachineStatus.noPower : MachineStatus.running;
        if (m.progress >= r.cycle - 1e-9) {
          m.progress -= r.cycle;
          for (final a in r.inputs) {
            m.inBuf[a.id] = (m.inBuf[a.id] ?? 0) - a.n;
          }
          for (final a in r.outputs) {
            m.outBuf[a.id] = (m.outBuf[a.id] ?? 0) + a.n;
          }
          recipesRun.add(r.key);
        }
      }
    }
  }

  /// Energy is one balance for the whole map, no wires (§5.6). Demand comes
  /// from machines that worked or wanted to work last tick.
  void _energy() {
    var made = 0.0, wanted = 0.0;
    for (final m in entities.whereType<MachineEntity>()) {
      final mac = catalog.machines[m.def]!.machine;
      if (mac.power > 0) made += mac.power;
      final active = m.ranLastTick || m.status == MachineStatus.noPower;
      if (mac.power < 0 && active) wanted -= mac.power;
      if (m.ranLastTick) {
        made += mac.powerWhenRunning;
        final r = recipeOf(m);
        if (r != null && r.heat > 0) made += r.heat / 2;
      }
    }
    energyMade = made;
    energyWanted = wanted;
  }

  // ------------------------------------------------------------------ contracts

  /// Story contracts of this map, in order.
  List<Contract> get story => data.contractsOf(mapId);

  /// Every story contract of this map is done: endless ones follow.
  bool get storyDone => story.every((k) => contractsDone.contains(k.id));

  /// Contracts not done yet whose chapter is open, at most [count]; after
  /// the story, the current endless contract (§5.10).
  List<Contract> openContracts({int count = 2}) {
    final out = <Contract>[];
    for (final k in story) {
      if (contractsDone.contains(k.id)) continue;
      if (chapterLimit != null && k.chapter > chapterLimit!) continue;
      if (k.chapter > 1 && !unlocks.contains('chapter.${k.chapter}') && !_chapterOpen(k.chapter)) {
        continue;
      }
      out.add(k);
      if (out.length >= count) break;
    }
    if (out.isEmpty && storyDone) {
      ensureEndless();
      if (endless != null) out.add(endless!);
    }
    return out;
  }

  /// Every free contract is done and the story goes on in the full game.
  bool get waitsForFullGame {
    final limit = chapterLimit;
    if (limit == null) return false;
    var more = false;
    for (final k in story) {
      if (k.chapter <= limit && !contractsDone.contains(k.id)) return false;
      if (k.chapter > limit && !contractsDone.contains(k.id)) more = true;
    }
    return more;
  }

  /// A chapter opens once every contract of the previous one is done.
  bool _chapterOpen(int chapter) =>
      story.where((k) => k.chapter < chapter).every((k) => contractsDone.contains(k.id));

  bool canDeliver(Contract k) =>
      k.wants.entries.every((w) => (storage[w.key] ?? 0) >= w.value - 1e-9);

  /// Coins of a contract with the New factory bonus.
  int coinsFor(Contract k) => (k.coins * (1 + restartBonus * generation)).round();

  /// Hands the goods over: coins and unlocks (§5.9).
  bool deliver(String contractId) {
    final k = contractId == endless?.id
        ? endless
        : story.where((c) => c.id == contractId).firstOrNull;
    if (k == null || contractsDone.contains(k.id) || !canDeliver(k)) return false;
    if (chapterLimit != null && k.chapter > chapterLimit!) return false;
    k.wants.forEach((s, n) => storage[s] = (storage[s] ?? 0) - n);
    final coins = coinsFor(k);
    lastBonus = ecoScore >= ecoBonusFrom ? (coins * ecoBonusShare).round() : 0;
    this.coins += coins + lastBonus;
    if (k == endless) {
      endless = null;
      endlessIndex++;
      ensureEndless();
    } else {
      contractsDone.add(k.id);
      unlocks.addAll(k.unlock);
    }
    return true;
  }

  /// Makes the next endless contract once the story is done.
  void ensureEndless() {
    if (endless != null || !storyDone) return;
    final k = makeEndless(this, endlessIndex);
    if (k == null) return;
    endless = k;
    endlessStart = tick;
    endlessVentAt = harmfulVented;
  }

  /// Green and speed contracts that can no longer be met are replaced by a
  /// new one; nothing is lost but time (never a defeat, §5.7).
  void _checkEndless() {
    final k = endless;
    if (k == null) return;
    final late = k.ticks != null && tick - endlessStart > k.ticks!;
    final dirty = k.ventLimit != null && harmfulVented - endlessVentAt > k.ventLimit! + 1e-9;
    if (!late && !dirty) return;
    endless = null;
    endlessIndex++;
    endlessMissed++;
    ensureEndless();
  }

  /// Eco score 0–100: falls with every harmful packet vented (§5.7).
  int get ecoScore => (100 / (1 + harmfulVented / 50)).round();

  // ------------------------------------------------------------------ offline

  /// Steady change of the warehouse per tick, measured over the last full
  /// buckets: inflow minus what was handed out, so the substance being
  /// dispensed may fall. Empty until the flows are steady.
  Map<String, double> steadyRates() {
    final full = _flow.length - 1;
    if (!_flowValid || full < steadyBuckets) return {};
    final sum = <String, double>{};
    for (final b in _flow.take(full)) {
      b.forEach((k, v) => sum[k] = (sum[k] ?? 0) + v);
    }
    return {for (final e in sum.entries) e.key: e.value / (full * _bucketTicks)};
  }

  /// Substances the built machines can make from [from]: with [all] only
  /// when every input is at hand, otherwise as soon as one input is.
  Set<String> _madeFrom(Set<String> from, {required bool all}) {
    final out = {...from};
    var size = -1;
    while (size != out.length) {
      size = out.length;
      for (final m in entities.whereType<MachineEntity>()) {
        final r = recipeOf(m);
        if (r == null || r.catalysts.any((k) => m.catalyst != k)) continue;
        bool has(Amount a) => out.contains(a.id);
        if (all ? r.inputs.every(has) : r.inputs.any(has)) out.addAll(r.outputs.map((a) => a.id));
      }
    }
    return out;
  }

  /// Whether the other machines would lack energy without those that burn
  /// one of [fuels].
  bool _poweredBy(Set<String> fuels) {
    var lent = 0.0;
    for (final m in entities.whereType<MachineEntity>()) {
      final r = recipeOf(m);
      if (r == null || !m.ranLastTick || !r.inputs.any((a) => fuels.contains(a.id))) continue;
      lent += catalog.machines[m.def]!.machine.powerWhenRunning + math.max(0, r.heat / 2);
    }
    return lent > 0 && energyMade - lent < energyWanted;
  }

  /// Adds what the steady flows would have made while the app was closed,
  /// at most two hours (§5.11). Goods made from the warehouse stock use it
  /// up and stop when it is gone. Returns the added packets.
  Map<String, double> catchUp(int seconds) {
    final ticks = (math.min(math.max(seconds, 0), maxOfflineSeconds) * ticksPerSecond).toDouble();
    final rates = steadyRates();
    final land = _madeFrom({
      for (final m in entities.whereType<MachineEntity>())
        if (catalog.machines[m.def]!.machine.extract != null) ?_extracted(m),
    }, all: true);
    final d = warehouse.dispense;
    // Everything that needs the dispensed stock, and how long that lasts.
    final fromStock = d == null ? <String>{} : _madeFrom({d}, all: false);
    var stockTicks = ticks;
    if (d != null) {
      final net = rates[d] ?? 0;
      if (net < 0) {
        stockTicks = math.min(ticks, math.max(0, storage[d] ?? 0) / -net);
      } else if (!land.contains(d)) {
        stockTicks = 0;
      }
    }
    final supplied = d == null ? land : _madeFrom({...land, d}, all: true);
    final allStop = _poweredBy(fromStock);
    final added = <String, double>{};
    rates.forEach((s, rate) {
      if (!supplied.contains(s)) return; // the rest of a line that lost its source
      final n = rate * (allStop || fromStock.contains(s) ? stockTicks : ticks);
      if (n > 0) {
        _receive(s, n);
        added[s] = n;
      } else if (n < 0) {
        storage[s] = math.max(0, (storage[s] ?? 0) + n);
      }
    });
    return added;
  }

  // ------------------------------------------------------------------ save

  Map<String, Object?> toJson() {
    Map<String, double> sorted(Map<String, double> m) => {
      for (final k in (m.keys.toList()..sort())) k: m[k]!,
    };
    return {
      'version': 1,
      'map': mapId,
      'generation': generation,
      if (endless != null) 'endless': endless!.toJson(),
      'endless_index': endlessIndex,
      'endless_start': endlessStart,
      'endless_vent_at': endlessVentAt,
      'endless_missed': endlessMissed,
      'tick': tick,
      'coins': coins,
      'next_id': _nextId,
      'unlocks': unlocks.toList()..sort(),
      'contracts_done': contractsDone,
      'storage': sorted(storage),
      'delivered': sorted(delivered),
      'vented': sorted(vented),
      'flow': _flowValid ? [for (final b in _flow) sorted(b)] : [<String, double>{}],
      'samples': samples.toList()..sort(),
      'built': built.toList()..sort(),
      'recipes_run': recipesRun.toList()..sort(),
      'medals': {for (final k in (medals.keys.toList()..sort())) k: medals[k]!.toList()..sort()},
      'harm_at_first': sorted(_harmAtFirst),
      'entities': [for (final e in entities) e.toJson()],
    };
  }

  factory FactoryState.fromJson(FactoryCatalog catalog, Map<String, Object?> j) {
    final f = FactoryState(catalog, j['map'] as String, generation: j['generation'] as int? ?? 0);
    final e = j['endless'];
    if (e != null) f.endless = Contract.fromJson((e as Map).cast<String, Object?>());
    f.endlessIndex = j['endless_index'] as int? ?? 0;
    f.endlessStart = j['endless_start'] as int? ?? 0;
    f.endlessVentAt = (j['endless_vent_at'] as num?)?.toDouble() ?? 0;
    f.endlessMissed = j['endless_missed'] as int? ?? 0;
    f.entities.clear();
    f._occupied.clear();
    f.unlocks
      ..clear()
      ..addAll((j['unlocks'] as List).cast<String>());
    f.tick = j['tick'] as int;
    f.coins = j['coins'] as int;
    f._nextId = j['next_id'] as int;
    f.contractsDone.addAll((j['contracts_done'] as List).cast<String>());
    void load(String k, Map<String, double> into) =>
        (j[k] as Map? ?? const {}).forEach((s, v) => into[s as String] = (v as num).toDouble());
    load('storage', f.storage);
    load('delivered', f.delivered);
    load('vented', f.vented);
    load('harm_at_first', f._harmAtFirst);
    List<String> strings(String k) => ((j[k] as List?) ?? const []).cast<String>();
    f.samples.addAll(strings('samples'));
    f.built.addAll(strings('built'));
    f.recipesRun.addAll(strings('recipes_run'));
    (j['medals'] as Map? ?? const {}).forEach(
      (s, v) => f.medals[s as String] = (v as List).cast<String>().toSet(),
    );
    f._flow
      ..clear()
      ..addAll([
        for (final b in (j['flow'] as List? ?? const [{}]))
          {for (final e in (b as Map).entries) e.key as String: (e.value as num).toDouble()},
      ]);
    if (f._flow.isEmpty) f._flow.add({});
    for (final e in (j['entities'] as List)) {
      f._add(Entity.fromJson((e as Map).cast<String, Object?>()));
    }
    f._flowDispense = f.warehouse.dispense;
    for (final m in f.entities.whereType<MachineEntity>()) {
      f.built.add(m.def); // saves from before M4
    }
    f._energy();
    return f;
  }

  /// A short fingerprint of the whole state (determinism tests, §14 M3).
  String fingerprint() {
    final bytes = utf8.encode(jsonEncode(toJson()));
    var h = 0xcbf29ce484222325;
    const prime = 0x100000001b3;
    for (final b in bytes) {
      h ^= b;
      h *= prime; // wraps at 64 bits on the VM
    }
    return h.toUnsigned(64).toRadixString(16).padLeft(16, '0');
  }
}
