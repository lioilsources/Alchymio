// The helper that plays the Factory in tests: it puts machines on the map,
// lays belts and pipes around them, runs the time and delivers contracts.
// Shared by the campaign and the wanderer.

import 'dart:math' as math;

import 'package:chem_content/io.dart';
import 'package:factory_core/factory_core.dart';
import 'package:test/test.dart';

final content = loadContentDir('../chem_content/data');
final catalog = FactoryCatalog(content);

/// A target for a line: a machine's input, the warehouse or a chimney.
sealed class Target {}

class ToMachine extends Target {
  ToMachine(this.m);
  final MachineEntity m;
}

class ToWarehouse extends Target {}

class ToChimney extends Target {}

/// The end of a line at [cell], its last piece pointing [dir] (into a pipe).
class ToCell extends Target {
  ToCell(this.cell, this.dir);
  final Cell cell;
  final Dir dir;
}

/// Builds and runs a factory the way a player would. What does not work out
/// fails as a test failure; [plan] uses that to try another layout.
class Play {
  Play({FactoryState? state}) : f = state ?? FactoryState(catalog, 'map.k1');
  final FactoryState f;

  /// Chooses places in [plan]; always seeded, so every run is the same.
  math.Random rng = math.Random(0);

  /// Entities of the current stage, demolished (full refund) when it is done.
  final List<int> stage = [];

  MachineEntity put(String def, int x, int y, {String? recipe, int rot = 0, bool keep = false}) {
    final check = f.canBuild(def, x, y, rot: rot);
    expect(check, BuildCheck.ok, reason: '$def at $x,$y (coins ${f.coins})');
    final m = f.build(def, x, y, rot: rot) as MachineEntity;
    if (!keep) stage.add(m.id);
    if (recipe != null) {
      final d = catalog.machines[def]!;
      final i = d.recipes.indexWhere((r) => r.key == recipe);
      expect(i, isNonNegative, reason: '$def has $recipe');
      f.setRecipe(m.id, i);
      expect(m.recipe, i, reason: '$recipe is not locked');
    }
    return m;
  }

  Port _out(MachineEntity m, String s) =>
      f.portsOf(m).firstWhere((p) => !p.input && f.portSubstance(m, p) == s);

  /// Lays a belt or pipe from [from]'s output of [s] (or the warehouse
  /// dispenser when [from] is null) to [to], around everything built. The
  /// dispenser is switched off again after [dose] packets, if given.
  void link(MachineEntity? from, String s, Target to, {bool Function(Cell)? avoid, double? dose}) {
    final Cell start;
    if (from == null) {
      f.warehouse.dispense = s;
      if (dose != null) {
        final have = f.storage[s] ?? 0;
        expect(have, greaterThanOrEqualTo(dose), reason: 'the warehouse has enough $s');
        _doseEnd = have - dose;
      } else {
        _doseEnd = null;
      }
      start = stepCell(f.warehouse.outPortCell, Dir.s);
    } else {
      start = _out(from, s).outside;
    }
    route(start, s, to, avoid: avoid);
  }

  /// Lays a part by hand (a splitter, a short piece of pipe).
  Entity part(String def, int x, int y, Dir dir) {
    final e = f.build(def, x, y, dir: dir);
    expect(e, isNotNull, reason: '$def at $x,$y');
    stage.add(e!.id);
    return e;
  }

  void route(Cell start, String s, Target to, {bool Function(Cell)? avoid}) {
    if (to is ToChimney) {
      final c = f.build('m.chimney', start.$1, start.$2);
      expect(c, isNotNull, reason: 'chimney at $start');
      stage.add(c!.id);
      return;
    }
    // Goals: cell → direction of the last piece.
    final goals = <Cell, Dir>{};
    final w = f.warehouse;
    if (to is ToMachine) {
      final p = f.portsOf(to.m).firstWhere((p) => p.input && f.portSubstance(to.m, p) == s);
      goals[p.outside] = p.side.opposite;
    } else if (to is ToCell) {
      goals[to.cell] = to.dir;
    } else {
      for (var i = 0; i < 3; i++) {
        goals[(w.x - 1, w.y + i)] = Dir.e;
        goals[(w.x + 3, w.y + i)] = Dir.w;
        goals[(w.x + i, w.y - 1)] = Dir.s;
        if (i != 1) goals[(w.x + i, w.y + 3)] = Dir.n;
      }
    }
    final def = catalog.isSolid(s) ? 'p.belt' : 'p.pipe';
    // Cells around the warehouse are kept for lines that end there.
    bool ring(Cell c) => c.$1 >= w.x - 1 && c.$1 <= w.x + 3 && c.$2 >= w.y - 1 && c.$2 <= w.y + 3;
    // Cells in front of machine ports are kept for their own lines.
    final ports = <Cell>{
      for (final m in f.entities.whereType<MachineEntity>())
        for (final q in f.portsOf(m))
          if (f.portSubstance(m, q) != null) q.outside,
      stepCell(w.outPortCell, Dir.s),
    };
    bool free(Cell c) =>
        f.inMap(c) &&
        (c == start || goals.containsKey(c) || !ports.contains(c)) &&
        c.$1 < f.buildWidth &&
        f.at(c) == null &&
        !'~#'.contains(f.tile(c)) &&
        (c == start || goals.containsKey(c) || !ring(c)) &&
        (c == start || avoid == null || !avoid(c));
    expect(free(start), isTrue, reason: 'line for $s starts on a free cell $start');
    // Dijkstra: straight lines, away from machine sides (ports stay open).
    bool nearMachine(Cell c) => Dir.values.any((d) {
      final e = f.at(stepCell(c, d));
      return e is MachineEntity || e is Storage;
    });
    final best = <(Cell, Dir?), int>{(start, null): 0};
    final prev = <(Cell, Dir?), (Cell, Dir?)?>{(start, null): null};
    // Bucket queue: costs are small integers.
    final buckets = <List<(Cell, Dir?)>>[
      [(start, null)],
    ];
    (Cell, Dir?)? endKey;
    for (var cost = 0; cost < buckets.length && endKey == null; cost++) {
      for (var bi = 0; bi < buckets[cost].length; bi++) {
        final (c, din) = buckets[cost][bi];
        if (cost > (best[(c, din)] ?? 1 << 30)) continue;
        if (goals.containsKey(c)) {
          endKey = (c, din);
          break;
        }
        for (final d in Dir.values) {
          final n = stepCell(c, d);
          if (!free(n)) continue;
          final k = (n, d);
          final nearPort = Dir.values.any((e) => ports.contains(stepCell(n, e)));
          final step =
              1 + (din != null && din != d ? 3 : 0) + (nearMachine(n) ? 2 : 0) + (nearPort ? 6 : 0);
          if (cost + step < (best[k] ?? 1 << 30)) {
            best[k] = cost + step;
            prev[k] = (c, din);
            while (buckets.length <= cost + step) {
              buckets.add([]);
            }
            buckets[cost + step].add(k);
          }
        }
      }
    }
    expect(endKey, isNotNull, reason: 'no route for $s from $start\n${dump()}');
    final path = <Cell>[];
    for (var k = endKey; k != null; k = prev[k]) {
      path.insert(0, k.$1);
    }
    for (var i = 0; i < path.length; i++) {
      final c = path[i];
      final dir = i + 1 < path.length ? _dir(c, path[i + 1]) : goals[c]!;
      final e = f.build(def, c.$1, c.$2, dir: dir);
      expect(e, isNotNull, reason: '$def at $c (coins ${f.coins})');
      stage.add(e!.id);
    }
  }

  String dump() => [
    for (var y = 0; y < f.map.height; y++)
      [
        for (var x = 0; x < f.map.width; x++)
          switch (f.at((x, y))) {
            null => f.tile((x, y)),
            Belt(:final dir) || Pipe(:final dir) => const ['^', '>', 'v', '<'][dir.index],
            Storage() => 'W',
            final e => e.def.substring(2, 3).toUpperCase(),
          },
      ].join(),
  ].join('\n');

  Dir _dir(Cell a, Cell b) =>
      Dir.values.firstWhere((d) => stepCell(a, d) == b, orElse: () => throw StateError('$a $b'));

  /// Runs until the next open contract can be delivered, then delivers it.
  int deliverNext({int maxTicks = 60000}) {
    final k = f.openContracts().first;
    var t = 0;
    while (!f.canDeliver(k) && t < maxTicks) {
      step();
      t++;
    }
    expect(f.deliver(k.id), isTrue, reason: '${k.id} after $t ticks, ${report(k.wants.keys)}');
    return t;
  }

  /// Runs until the warehouse holds at least [n] of [s].
  int stock(String s, double n, {int maxTicks = 60000}) {
    var t = 0;
    while ((f.storage[s] ?? 0) < n && t < maxTicks) {
      step();
      t++;
    }
    expect(f.storage[s] ?? 0, greaterThanOrEqualTo(n), reason: '$s after $t ticks, ${report([s])}');
    return t;
  }

  /// What the factory looks like, for a failed test.
  String report(Iterable<String> goods) {
    final have = {for (final s in goods) s: f.storage[s]?.toStringAsFixed(1)};
    final machines = [
      for (final m in f.entities.whereType<MachineEntity>())
        if (catalog.machines[m.def]!.machine.power <= 0)
          '${m.def}@${m.x},${m.y} ${m.status.name} in ${m.inBuf} out ${m.outBuf}',
    ].join('\n');
    return 'warehouse $have, energy ${f.energyFactor}\n$machines\n${dump()}';
  }

  double? _doseEnd;

  /// One tick; closes the dispenser once its dose is out.
  void step() {
    f.step();
    final d = f.warehouse.dispense, end = _doseEnd;
    if (d != null && end != null && (f.storage[d] ?? 0) <= end + 1e-9) {
      f.warehouse.dispense = null;
      _doseEnd = null;
    }
  }

  void clearStage() {
    for (final id in stage.reversed) {
      f.demolish(id);
    }
    stage.clear();
    _feed.clear();
    f.warehouse.dispense = null;
    _doseEnd = null;
  }

  // ---------------------------------------------------------------- planning

  /// Layouts tried per plan, for the coverage print.
  final Map<String, int> tries = {};

  /// Clears the stage and builds a new one with [build], which takes its
  /// places from [rng]. When a place or a line does not work out, everything
  /// comes down (full refund) and another layout is tried.
  void plan(String name, void Function() build, {int maxTries = 300}) {
    clearStage();
    final seed = tries.length * 1000;
    TestFailure? last;
    for (var i = 0; i < maxTries; i++) {
      rng = math.Random(seed + i);
      try {
        build();
        tries[name] = i + 1;
        return;
      } on TestFailure catch (e) {
        last = e;
        clearStage();
      }
    }
    fail(
      '$name: none of $maxTries layouts works (seeds from $seed); the last one: ${last?.message}',
    );
  }

  /// A free block of `w × h` ground with room for lines around it.
  Cell somewhere(int w, int h) {
    const gap = 3;
    final maxX = math.min(f.buildWidth, 42) - w - gap, maxY = math.min(f.buildHeight, 42) - h - gap;
    for (var i = 0; i < 500; i++) {
      final x = 5 + rng.nextInt(maxX - 5), y = gap + rng.nextInt(maxY - gap);
      var ok = true;
      for (var cy = y - gap; ok && cy < y + h + gap; cy++) {
        for (var cx = x - gap; ok && cx < x + w + gap; cx++) {
          final inside = cx >= x && cx < x + w && cy >= y && cy < y + h;
          ok = f.at((cx, cy)) == null && (!inside || f.tile((cx, cy)) == '.');
        }
      }
      if (ok) return (x, y);
    }
    fail('no free place for $w×$h');
  }

  /// A machine at a free place, turned at random.
  MachineEntity machine(String def, {String? recipe, String? catalyst}) {
    final d = catalog.machines[def]!;
    final rot = rng.nextInt(4);
    final (w, h) = rotatedSize(d.w, d.h, rot);
    final (x, y) = somewhere(w, h);
    final m = put(def, x, y, recipe: recipe, rot: rot);
    if (catalyst != null) expect(f.setCatalyst(m.id, catalyst), isTrue, reason: catalyst);
    return m;
  }

  /// A drill on a deposit of [s], or a farm on a field of it.
  MachineEntity source(String s) {
    final def = f.map.soils.containsValue(s) ? 'm.farm' : 'm.drill';
    final spots = [
      for (var y = 0; y < f.buildHeight; y++)
        for (var x = 0; x < f.buildWidth; x++)
          if (f.canBuild(def, x, y) == BuildCheck.ok &&
              f.footprint(def, x, y, 0).every((c) => (f.depositAt(c) ?? f.soilAt(c)) == s))
            (x, y),
    ];
    expect(spots, isNotEmpty, reason: '$def finds a place on $s');
    final (x, y) = spots[rng.nextInt(spots.length)];
    return put(def, x, y, rot: rng.nextInt(4));
  }

  /// A pump somewhere on the coast, facing the land.
  MachineEntity pump() {
    final y = _coastRow();
    return put('m.pump', f.map.rows[y].lastIndexOf('~'), y);
  }

  /// [saltWorks] somewhere on the coast.
  MachineEntity coastSaltWorks() => saltWorks(_coastRow());

  int _coastRow() {
    final rows = [
      for (var y = 2; y < math.min(f.buildHeight, 42) - 2; y++)
        if (f.map.rows[y].contains('~')) y,
    ];
    return rows[rng.nextInt(rows.length)];
  }

  /// [air] at a free place; its nitrogen or oxygen goes up the chimney
  /// when named in [vent].
  MachineEntity airSomewhere({String? vent}) {
    final (x, y) = somewhere(5, 3);
    final sep = air(x, y);
    if (vent != null) link(sep, vent, ToChimney());
    return sep;
  }

  final List<int> _feed = [];

  /// Two goods from the one dispenser: [first] goes through a tank. This
  /// builds the tank and its feeding line; [fillTank] then fills it and
  /// swaps the feeding line for the one of [second].
  /// Nothing may be built on the stage in between.
  void tankFor(MachineEntity to, String first, {required String second}) {
    final (x, y) = somewhere(1, 1);
    final dir = Dir.values[rng.nextInt(4)];
    part('p.tank', x, y, dir);
    route(stepCell((x, y), dir), first, ToMachine(to));
    // The second line must fit once the feeding line is gone.
    final mark = stage.length;
    link(null, second, ToMachine(to));
    demolishFrom(mark);
    link(null, first, ToCell(stepCell((x, y), dir.opposite), dir));
    _feed.addAll(stage.sublist(mark));
  }

  /// Takes away what was built since the stage had [mark] pieces.
  void demolishFrom(int mark) {
    for (final id in stage.sublist(mark).reversed) {
      f.demolish(id);
    }
    stage.removeRange(mark, stage.length);
  }

  /// Sends [n] of [first] into the tank of [tankFor], then lays the line
  /// that brings [dose] of [second] to the same machine.
  void fillTank(
    MachineEntity to,
    String first,
    double n, {
    required String second,
    required double dose,
  }) {
    final have = f.storage[first] ?? 0;
    expect(have, greaterThanOrEqualTo(n), reason: 'the warehouse has enough $first');
    _doseEnd = have - n;
    bool empty() => _feed.every((id) => (f.byId(id)! as Pipe).amount == 0);
    var t = 0;
    while ((f.warehouse.dispense != null || !empty()) && t < 20000) {
      step();
      t++;
    }
    expect(empty(), isTrue, reason: 'the line to the tank drains, ${report([first])}');
    demolishFrom(stage.length - _feed.length);
    _feed.clear();
    link(null, second, ToMachine(to), dose: dose);
  }

  /// A pump and an evaporator on the coast; returns the evaporator.
  MachineEntity saltWorks(int y) {
    final px = f.map.rows[y].lastIndexOf('~');
    final pump = put('m.pump', px, y);
    final evap = put('m.evaporator', px + 2, y);
    link(pump, 'mat.morska_voda', ToMachine(evap));
    return evap;
  }

  MachineEntity air(int x, int y) {
    final col = put('m.air_collector', x, y);
    final sep = put('m.air_separator', x + 3, y);
    link(col, 'mat.vzduch', ToMachine(sep));
    return sep;
  }
}
