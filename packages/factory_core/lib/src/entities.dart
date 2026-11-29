import 'geometry.dart';

/// Machine status shown by its light (§5.4).
enum MachineStatus { running, waiting, full, noPower, idle }

/// Something built on the grid. Ids grow from 1 and order the simulation.
sealed class Entity {
  Entity(this.id, this.def, this.x, this.y);
  final int id;

  /// Machine id (`m.…`) or part id (`p.…`).
  final String def;
  int x;
  int y;

  Cell get origin => (x, y);

  Map<String, Object?> toJson();

  static Entity fromJson(Map<String, Object?> j) {
    final id = j['id'] as int, def = j['def'] as String, x = j['x'] as int, y = j['y'] as int;
    Dir dir() => Dir.values[j['dir'] as int? ?? 0];
    switch (j['t']) {
      case 'belt':
        return Belt(id, def, x, y, dir())
          ..slots.setAll(0, (j['slots'] as List).map((s) => s as String?));
      case 'pipe':
        return Pipe(id, def, x, y, dir())
          ..substance = j['s'] as String?
          ..amount = (j['n'] as num? ?? 0).toDouble();
      case 'node':
        return Node(id, def, x, y, dir(), j['kind'] as String)
          ..substance = j['s'] as String?
          ..amount = (j['n'] as num? ?? 0).toDouble()
          ..filter = j['filter'] as String?
          ..length = j['len'] as int? ?? 1
          ..turn = j['turn'] as int? ?? 0;
      case 'storage':
        return Storage(id, def, x, y)..dispense = j['dispense'] as String?;
      default:
        final m = MachineEntity(id, def, x, y, j['rot'] as int? ?? 0)
          ..recipe = j['recipe'] as int? ?? -1
          ..progress = (j['progress'] as num? ?? 0).toDouble()
          ..catalyst = j['catalyst'] as String?
          ..ranLastTick = j['ran'] as bool? ?? false
          ..status = MachineStatus.values[j['status'] as int? ?? 4]
          ..fullTicks = j['full_ticks'] as int? ?? 0;
        (j['in'] as Map? ?? const {}).forEach(
          (k, v) => m.inBuf[k as String] = (v as num).toDouble(),
        );
        (j['out'] as Map? ?? const {}).forEach(
          (k, v) => m.outBuf[k as String] = (v as num).toDouble(),
        );
        return m;
    }
  }
}

Map<String, double> _sorted(Map<String, double> m) => {
  for (final k in (m.keys.toList()..sort())) k: m[k]!,
};

/// A conveyor belt: four slots, one packet each, moving forward (§5.3).
class Belt extends Entity {
  Belt(super.id, super.def, super.x, super.y, this.dir);
  Dir dir;

  /// Slot 0 is at the back, slot 3 at the front.
  final List<String?> slots = List.filled(4, null);

  @override
  Map<String, Object?> toJson() => {
    't': 'belt',
    'id': id,
    'def': def,
    'x': x,
    'y': y,
    'dir': dir.index,
    'slots': slots,
  };
}

/// A pipe: one liquid or gas at a time, up to 8 packets.
class Pipe extends Entity {
  Pipe(super.id, super.def, super.x, super.y, this.dir);
  Dir dir;
  String? substance;
  double amount = 0;

  /// Something tried to push a different substance in (red mark).
  bool mismatch = false;

  @override
  Map<String, Object?> toJson() => {
    't': 'pipe',
    'id': id,
    'def': def,
    'x': x,
    'y': y,
    'dir': dir.index,
    's': substance,
    'n': amount,
  };
}

/// Splitter, merger, sorter, bridge or tank: a 1×1 node with a small buffer.
class Node extends Entity {
  Node(super.id, super.def, super.x, super.y, this.dir, this.kind);
  Dir dir;
  final String kind;
  String? substance;
  double amount = 0;

  /// Sorter: the only substance it lets through.
  String? filter;

  /// Bridge: cells jumped over (1–3).
  int length = 1;

  /// Splitter: which output is next.
  int turn = 0;

  @override
  Map<String, Object?> toJson() => {
    't': 'node',
    'id': id,
    'def': def,
    'x': x,
    'y': y,
    'dir': dir.index,
    'kind': kind,
    's': substance,
    'n': amount,
    'filter': filter,
    'len': length,
    'turn': turn,
  };
}

/// The warehouse (3×3, one per map): takes anything, can hand out one
/// chosen substance through its bottom port (§5.3).
class Storage extends Entity {
  Storage(super.id, super.def, super.x, super.y);
  String? dispense;

  Cell get outPortCell => (x + 1, y + 2);

  @override
  Map<String, Object?> toJson() => {
    't': 'storage',
    'id': id,
    'def': def,
    'x': x,
    'y': y,
    'dispense': dispense,
  };
}

/// A machine with ports, buffers and one chosen recipe.
class MachineEntity extends Entity {
  MachineEntity(super.id, super.def, super.x, super.y, this.rot);
  int rot;

  /// Index into the machine's recipes; -1 = none chosen.
  int recipe = -1;
  double progress = 0;
  String? catalyst;
  final Map<String, double> inBuf = {};
  final Map<String, double> outBuf = {};
  MachineStatus status = MachineStatus.idle;
  bool ranLastTick = false;

  /// Ticks in a row with a full output (red light), for "no waste" (§5.8).
  int fullTicks = 0;

  @override
  Map<String, Object?> toJson() => {
    't': 'machine',
    'id': id,
    'def': def,
    'x': x,
    'y': y,
    'rot': rot,
    'recipe': recipe,
    'progress': progress,
    'catalyst': catalyst,
    'ran': ranLastTick,
    'status': status.index,
    'full_ticks': fullTicks,
    'in': _sorted(inBuf),
    'out': _sorted(outBuf),
  };
}
