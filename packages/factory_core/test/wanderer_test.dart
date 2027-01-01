// The wanderer: a robot that builds and tears down at random, legally and
// not, saves and loads, closes the game and comes back. After every move it
// checks rules that must always hold: no goods from nothing, no negative
// stock, a refused move changes nothing, a loaded game is the saved game.
//
// Every run depends only on its mode and seed. A failure prints both, the
// moves and the command that repeats it. Long run: GAME_BOT_RUNS=200.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:factory_core/factory_core.dart';
import 'package:test/test.dart';

import 'play.dart';

enum Mode {
  /// Anything goes, half-built lines stay.
  messy,

  /// No pump, drill, collector or farm: atoms can only get fewer.
  closed,

  /// Only finished lines: closing the game may not beat playing on.
  tidy,
}

/// What the robot went through, over all its runs.
class Coverage {
  final Map<String, int> moves = {};
  final Set<String> built = {};
  final Set<String> recipes = {};
  final Set<String> caughtUp = {};

  void count(String move) => moves[move] = (moves[move] ?? 0) + 1;
  int operator [](String move) => moves[move] ?? 0;

  Map<String, Object?> toJson() => {
    'moves': {for (final k in moves.keys.toList()..sort()) k: moves[k]},
    'built': '${built.length}/${catalog.machines.length}',
    'not_built': catalog.machines.keys.where((k) => !built.contains(k)).toList(),
    'recipes_run': recipes.toList()..sort(),
    'caught_up': caughtUp.toList()..sort(),
  };
}

FactoryState reload(FactoryState f) =>
    FactoryState.fromJson(catalog, jsonDecode(jsonEncode(f.toJson())) as Map<String, Object?>);

void run(FactoryState f, int ticks) {
  for (var i = 0; i < ticks; i++) {
    f.step();
  }
}

/// The most packets of [s] one machine cycle puts out.
double lump(String s) {
  var n = 1.0;
  for (final d in catalog.machines.values) {
    for (final r in d.recipes) {
      for (final a in r.outputs) {
        if (a.id == s) n = math.max(n, a.n);
      }
    }
  }
  return n;
}

/// Atoms of each element in [goods]; materials without a formula count
/// for nothing.
Map<String, double> atoms(Map<String, double> goods) {
  final out = <String, double>{};
  goods.forEach((s, n) {
    content.substances[s]?.formula.composition.forEach((e, k) => out[e] = (out[e] ?? 0) + k * n);
  });
  return out;
}

/// Everything that lies in the warehouse, in machines and on lines, and
/// what went up the chimneys.
Map<String, double> allGoods(FactoryState f) {
  final out = <String, double>{};
  void add(String? s, double n) {
    if (s != null) out[s] = (out[s] ?? 0) + n;
  }

  f.storage.forEach(add);
  f.vented.forEach(add);
  for (final e in f.entities) {
    switch (e) {
      case Belt():
        for (final s in e.slots) {
          add(s, 1);
        }
      case Pipe():
        add(e.substance, e.amount);
      case Node():
        add(e.substance, e.amount);
      case MachineEntity():
        e.inBuf.forEach(add);
        e.outBuf.forEach(add);
      case Storage():
    }
  }
  return out;
}

class Wanderer {
  Wanderer(this.mode, this.seed, this.seen) : rng = math.Random(seed * 10 + mode.index) {
    final map = mode != Mode.closed && seed % 3 == 2 ? 'map.mars' : 'map.k1';
    p = Play(state: FactoryState(catalog, map))..rng = rng;
    final all = {
      for (final m in catalog.machines.values) ...{
        m.id,
        for (final r in m.recipes) ...[
          for (final k in r.catalysts) 'cat.$k',
          if (r.reaction?.blueprint != null) FactoryState.blueprintUnlock(r.reaction!.id),
        ],
      },
      ...catalog.data.parts.keys,
      ...f.map.depositUnlocks.values,
      for (final plot in f.map.plots) ?plot.unlock,
    };
    for (final u in all) {
      // The messy robot also meets locked things.
      if (mode != Mode.messy || rng.nextInt(8) > 0) f.unlocks.add(u);
    }
    f.coins = mode == Mode.messy ? 3000 : 20000;
    for (var x = 10; x < math.min(f.buildWidth, 42) - 1; x += 2) {
      if (mode != Mode.messy || rng.nextBool()) f.build('m.solar_panel', x, 0);
    }
    // Something in stock; only substances, so that atoms can be counted.
    final inputs = {
      for (final m in catalog.machines.values)
        for (final r in m.recipes)
          for (final a in r.inputs)
            if (content.substances.containsKey(a.id)) a.id,
    }.toList()..sort();
    for (var i = 0; i < 12; i++) {
      f.storage[inputs[rng.nextInt(inputs.length)]] = 10.0 + rng.nextInt(300);
    }
    log.add('map $map, stock ${f.storage}');
  }

  final Mode mode;
  final int seed;
  final Coverage seen;
  final math.Random rng;
  late Play p;
  FactoryState get f => p.f;

  /// The moves so far, for the report of a failure.
  final List<String> log = [];

  /// Entity ids of the finished lines (tidy mode).
  final List<List<int>> lines = [];

  T pick<T>(List<T> from) => from[rng.nextInt(from.length)];

  void note(String kind, [String more = '']) {
    seen.count(kind);
    log.add('t${f.tick} $kind $more'.trimRight());
  }

  // -------------------------------------------------------------------- rules

  void sane() {
    void amounts(String where, Map<String, double> m) => m.forEach((s, n) {
      expect(n.isFinite && n >= -1e-6, isTrue, reason: '$where holds $n of $s');
    });
    amounts('the warehouse', f.storage);
    amounts('the chimney', f.vented);
    expect(f.coins, isNonNegative);
    var cells = 0;
    for (final e in f.entities) {
      for (final c in f.cellsOf(e)) {
        cells++;
        expect(f.at(c), same(e), reason: '${e.def} stands on $c');
      }
      switch (e) {
        case Pipe():
          expect(e.amount, inInclusiveRange(-1e-6, pipeCapacity + 1e-6), reason: 'pipe ${e.id}');
        case Node():
          expect(e.amount, inInclusiveRange(-1e-6, tankCapacity + 1e-6), reason: 'node ${e.id}');
        case MachineEntity():
          amounts('${e.def} in', e.inBuf);
          amounts('${e.def} out', e.outBuf);
        case Belt() || Storage():
      }
    }
    expect({for (final e in f.entities) ...f.cellsOf(e)}.length, cells, reason: 'no overlap');
  }

  /// A move that may be refused; then nothing at all may change.
  void attempt(String what, bool Function() move) {
    final before = f.fingerprint();
    if (move()) {
      note('done $what');
    } else {
      note('refused $what');
      expect(f.fingerprint(), before, reason: 'refused: $what');
    }
  }

  // -------------------------------------------------------------------- moves

  void buildAnything() {
    final defs = [
      ...catalog.data.parts.keys,
      for (final m in catalog.machines.values)
        if (mode != Mode.closed || m.machine.extract == null) m.id,
    ];
    final def = pick(defs);
    final x = rng.nextInt(f.map.width + 4) - 2, y = rng.nextInt(f.map.height + 4) - 2;
    final rot = rng.nextInt(4);
    final check = f.canBuild(def, x, y, rot: rot), coins = f.coins;
    log.add('  $def at $x,$y turned $rot: ${check.name}');
    attempt('build', () {
      final e = f.build(def, x, y, rot: rot, dir: Dir.values[rot]);
      expect(e != null, check == BuildCheck.ok, reason: '$def at $x,$y: ${check.name}');
      if (e != null) expect(f.coins, coins - catalog.cost(def));
      return e != null;
    });
  }

  int anyId() => rng.nextInt(6) == 0 ? 99999 : pick(f.entities).id;

  void demolish() {
    final id = anyId(), e = f.byId(id), coins = f.coins;
    log.add('  demolish $id ${e?.def}');
    attempt('demolish', () {
      final ok = f.demolish(id);
      expect(ok, e != null && e is! Storage);
      if (ok) expect(f.coins, coins + catalog.cost(e!.def));
      return ok;
    });
  }

  void rotate() {
    final id = anyId();
    log.add('  rotate $id ${f.byId(id)?.def}');
    attempt('rotate', () => f.rotate(id));
  }

  MachineEntity? anyMachine() {
    final ms = f.entities.whereType<MachineEntity>().toList();
    return ms.isEmpty ? null : pick(ms);
  }

  void chooseRecipe() {
    final m = anyMachine();
    if (m == null) return;
    final d = catalog.machines[m.def]!;
    final i = rng.nextInt(d.recipes.length + 4) - 2;
    final legal = i >= -1 && i < d.recipes.length && (i < 0 || !f.recipeLocked(d, d.recipes[i]));
    log.add('  recipe $i for ${m.id} ${m.def}');
    attempt('recipe', () {
      f.setRecipe(m.id, i);
      if (legal) expect(m.recipe, i);
      return legal;
    });
  }

  void chooseCatalyst() {
    final m = anyMachine();
    if (m == null) return;
    final k = pick<String?>([null, 'fe', 'ni', 'pt', 'v2o5', 'h2so4', 'mat.drozdi', 'nonsense']);
    log.add('  catalyst $k for ${m.id} ${m.def}');
    attempt('catalyst', () => f.setCatalyst(m.id, k));
  }

  void turnKnob() {
    final nodes = f.entities.whereType<Node>().toList();
    if (nodes.isEmpty) return;
    final n = pick(nodes)
      ..filter = pick(f.storage.keys.toList())
      ..length = 1 + rng.nextInt(3);
    note('knob', '${n.id} filter ${n.filter} length ${n.length}');
  }

  void dispense() {
    f.warehouse.dispense = pick<String?>([null, ...f.storage.keys]);
    note('dispense', '${f.warehouse.dispense}');
  }

  void deliver() {
    final id = pick([...f.story.map((k) => k.id), 'c.nonsense']);
    log.add('  deliver $id');
    attempt('deliver', () => f.deliver(id));
  }

  void saveAndLoad() {
    note('save and load');
    final back = reload(f);
    expect(back.fingerprint(), f.fingerprint(), reason: 'the loaded game is the saved one');
    run(f, 40);
    run(back, 40);
    expect(back.fingerprint(), f.fingerprint(), reason: 'and it runs on the same');
    _swap(back);
  }

  void _swap(FactoryState s) {
    p = Play(state: s)
      ..rng = rng
      ..stage.addAll(p.stage);
  }

  // ------------------------------------------------------------------- lines

  /// Raw substances of this map and how to get them; none in closed mode.
  Map<String, MachineEntity Function()> get raw {
    if (mode == Mode.closed) return {};
    bool open(String tile) {
      final u = f.map.depositUnlocks[tile];
      return u == null || f.unlocks.contains(u);
    }

    return {
      for (final d in f.map.deposits.entries)
        if (open(d.key)) d.value: () => p.source(d.value),
      for (final s in f.map.soils.values) s: () => p.source(s),
      f.map.extract['m.pump'] ?? 'mat.morska_voda': () => p.pump(),
      f.map.extract['m.air_collector'] ?? 'mat.vzduch': () => p.machine('m.air_collector'),
    };
  }

  bool get dispenserFree => f.at(stepCell(f.warehouse.outPortCell, Dir.s)) == null;

  List<String> get stocked => [
    for (final e in f.storage.entries)
      if (e.value >= 20) e.key,
  ]..sort();

  /// Builds a whole line, with the router the campaign uses. Kinds: 0 from
  /// the warehouse back to the warehouse, 1 a machine fed from the
  /// warehouse, 2 anything from the land.
  void buildLine(int kind) {
    final mark = p.stage.length, before = f.warehouse.dispense;
    p.rng = rng;
    try {
      final what = _line(kind);
      if (what == null) return;
      note(['loop', 'line from stock', 'line from land'][kind], what);
      if (mode == Mode.tidy) lines.add(p.stage.sublist(mark));
    } on TestFailure {
      // No room for it. A tidy robot cleans up, the others leave the rest.
      note('line given up');
      if (mode != Mode.tidy) return;
      p.demolishFrom(mark);
      f.warehouse.dispense = before;
    }
  }

  String? _line(int kind) {
    final stock = dispenserFree ? stocked : const <String>[], land = raw;
    if (kind == 0) {
      if (stock.isEmpty) return null;
      final s = pick(stock);
      p.link(null, s, ToWarehouse());
      return s;
    }
    if (kind == 2 && land.isNotEmpty && rng.nextInt(3) == 0) {
      final s = pick(land.keys.toList());
      p.link(land[s]!(), s, ToWarehouse());
      return s;
    }
    final choices = <(MachineDef, RecipeDef, String?)>[];
    for (final d in catalog.machines.values) {
      for (final r in d.recipes) {
        if (f.recipeLocked(d, r)) continue;
        final rest = [
          for (final a in r.inputs)
            if (!land.containsKey(a.id)) a.id,
        ];
        final fed = rest.where(stock.contains).toList();
        if (kind == 2 ? rest.isEmpty : fed.isNotEmpty && (mode != Mode.tidy || rest.length == 1)) {
          choices.add((d, r, kind == 2 ? null : pick(fed)));
        }
      }
    }
    if (choices.isEmpty) return null;
    final (d, r, fromStock) = pick(choices);
    final sources = {
      for (final a in r.inputs)
        if (land.containsKey(a.id) && a.id != fromStock) a.id: land[a.id]!(),
    };
    final m = p.machine(d.id, recipe: r.key, catalyst: r.catalysts.firstOrNull);
    for (final a in r.outputs) {
      final roll = rng.nextInt(8);
      if (roll == 0 && mode != Mode.tidy) continue; // left open
      p.link(m, a.id, roll < 2 ? ToChimney() : ToWarehouse());
    }
    sources.forEach((s, from) => p.link(from, s, ToMachine(m)));
    if (fromStock != null) p.link(null, fromStock, ToMachine(m));
    return '${r.key} in ${d.id}${fromStock == null ? '' : ' with $fromStock'}';
  }

  void removeLine() {
    if (lines.isEmpty) return;
    final line = lines.removeAt(rng.nextInt(lines.length));
    note('line removed');
    for (final id in line.reversed) {
      expect(f.demolish(id), isTrue);
    }
    p.stage.removeWhere(line.contains);
    if (dispenserFree) f.warehouse.dispense = null;
  }

  // ----------------------------------------------------------------- closing

  /// Closes the game for a while and opens it again.
  void close() {
    final seconds = mode == Mode.tidy ? 60 + rng.nextInt(240) : rng.nextInt(3 * 60 * 60);
    note('close', '$seconds s');
    final before = {...f.storage};
    final back = reload(f);
    final added = back.catchUp(seconds);
    final gain = {
      for (final s in {...before.keys, ...back.storage.keys})
        s: (back.storage[s] ?? 0) - (before[s] ?? 0),
    };
    for (final e in added.entries) {
      expect(e.value, closeTo(gain[e.key]!, 1e-6), reason: 'the message about ${e.key} is true');
    }
    if (added.values.any((n) => n >= 1)) seen.count('close with goods');
    seen.caughtUp.addAll(added.keys);

    final machines = f.entities.whereType<MachineEntity>();
    if (f.warehouse.dispense == null &&
        !machines.any((m) => catalog.machines[m.def]!.machine.extract != null)) {
      expect(added, isEmpty, reason: 'no source, no goods');
    }
    switch (mode) {
      case Mode.messy:
        final long = reload(f)..catchUp(10 * 3600), two = reload(f)..catchUp(2 * 3600);
        expect(long.fingerprint(), two.fingerprint(), reason: 'two hours at most');
      case Mode.closed:
        // Rates are measured over whole machine cycles, so they are only
        // about right; but atoms in the new goods come from used ones.
        final made = atoms({for (final s in gain.keys) s: math.max(0, gain[s]!)});
        final used = atoms({for (final s in gain.keys) s: math.max(0, -gain[s]!)});
        made.forEach((e, n) {
          expect(
            n,
            lessThanOrEqualTo(1.5 * (used[e] ?? 0) + 1e-6),
            reason: '$e from nothing: $gain',
          );
        });
      case Mode.tidy:
        final played = reload(f);
        run(played, seconds * ticksPerSecond);
        gain.forEach((s, n) {
          final real = (played.storage[s] ?? 0) - (before[s] ?? 0);
          // A tenth, and a machine cycle per measured minute.
          final slack = 0.1 * math.max(0, real) + lump(s) * (seconds / 60 + 2) + 1;
          expect(
            n,
            lessThanOrEqualTo(real + slack),
            reason: '$s: closing the game for $seconds s gives $n, playing gives $real',
          );
        });
    }
    _swap(back);
  }

  // --------------------------------------------------------------------- run

  void wander() {
    if (mode == Mode.tidy) {
      for (var round = 0; round < 4; round++) {
        buildLine((seed + round) % 3);
        buildLine(rng.nextInt(3));
        if (round > 1 && rng.nextBool()) removeLine();
        if (rng.nextBool()) saveAndLoad();
        run(f, 3000); // long enough for every line to fill
        sane();
        close();
        sane();
      }
    } else {
      for (var i = 0; i < 200; i++) {
        final before = mode == Mode.closed ? atoms(allGoods(f)) : null;
        final roll = rng.nextInt(100);
        switch (roll) {
          case < 25:
            buildAnything();
          case < 40:
            buildLine(rng.nextInt(3));
          case < 48:
            demolish();
          case < 54:
            rotate();
          case < 60:
            chooseRecipe();
          case < 64:
            chooseCatalyst();
          case < 67:
            turnKnob();
          case < 71:
            dispense();
          case < 75:
            deliver();
          case < 90:
            final n = 1 + rng.nextInt(600);
            note('run', '$n');
            run(f, n);
          case < 95:
            saveAndLoad();
          default:
            close();
        }
        sane();
        if (before != null && roll < 95) {
          atoms(allGoods(f)).forEach((e, n) {
            final had = before[e] ?? 0;
            expect(n, lessThanOrEqualTo(had + 1e-6 * (1 + had)), reason: '$e from nothing');
          });
        }
      }
    }
    seen.built.addAll(f.built);
    seen.recipes.addAll(f.recipesRun);
  }
}

void main() {
  final env = Platform.environment;
  final runs = int.tryParse(env['GAME_BOT_RUNS'] ?? '') ?? 9;
  final only = int.tryParse(env['GAME_BOT_SEED'] ?? '');
  final version = [
    for (final l in File('../../app/pubspec.yaml').readAsLinesSync())
      if (l.startsWith('version:')) l.substring(8).trim(),
  ].firstOrNull;

  for (final mode in Mode.values) {
    test('the ${mode.name} wanderer breaks no rule', () {
      final seen = Coverage();
      for (final seed in only != null ? [only] : List.generate(runs, (i) => i)) {
        Wanderer? w;
        try {
          w = Wanderer(mode, seed, seen)..wander();
        } catch (_) {
          // ignore: avoid_print
          print(
            'version $version, mode ${mode.name}, seed $seed, moves:\n${w?.log.join('\n')}\n'
            'repeat: GAME_BOT_SEED=$seed dart test test/wanderer_test.dart -N ${mode.name}',
          );
          rethrow;
        }
      }
      // ignore: avoid_print
      print(
        jsonEncode({
          'game': 'Alchymio',
          'version': version,
          'bot': 'wanderer.${mode.name}',
          'seeds': only ?? '0-${runs - 1}',
          'coverage': seen.toJson(),
        }),
      );
      // The rules mean nothing if the robot never got anywhere.
      if (only == null && runs >= 9) {
        for (final move in [
          'close',
          'save and load',
          'line from stock',
          if (mode != Mode.messy) 'loop',
          if (mode != Mode.tidy) ...['refused build', 'refused deliver', 'refused recipe'],
          if (mode != Mode.closed) ...['line from land', 'close with goods'],
        ]) {
          expect(seen[move], isPositive, reason: 'the robot got to: $move');
        }
      }
    }, timeout: const Timeout(Duration(hours: 2)));
  }
}
