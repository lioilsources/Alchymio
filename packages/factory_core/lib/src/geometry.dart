/// Directions on the Factory grid; `n` is up (smaller y).
enum Dir {
  n,
  e,
  s,
  w;

  Dir get opposite => Dir.values[(index + 2) % 4];
  Dir get cw => Dir.values[(index + 1) % 4];
  Dir get ccw => Dir.values[(index + 3) % 4];

  int get dx => switch (this) {
    Dir.e => 1,
    Dir.w => -1,
    _ => 0,
  };

  int get dy => switch (this) {
    Dir.s => 1,
    Dir.n => -1,
    _ => 0,
  };

  /// Rotated [r] quarter turns clockwise.
  Dir rotated(int r) => Dir.values[(index + r) % 4];
}

/// A grid cell (x, y).
typedef Cell = (int, int);

Cell stepCell(Cell c, Dir d, [int n = 1]) => (c.$1 + d.dx * n, c.$2 + d.dy * n);

/// A port of a machine: the footprint cell it sits on and the side it faces.
/// Items leave (or enter) through that side into the neighbouring cell.
class Port {
  const Port(this.index, this.input, this.cell, this.side);
  final int index;
  final bool input;
  final Cell cell;
  final Dir side;

  /// The cell outside the machine the port connects to.
  Cell get outside => stepCell(cell, side);
}

/// Footprint size after rotating a `w × h` shape by [rot] quarter turns.
(int, int) rotatedSize(int w, int h, int rot) => rot.isOdd ? (h, w) : (w, h);

/// Rotates a local cell of an unrotated `w × h` shape [rot] times clockwise.
Cell rotateLocal(Cell c, int w, int h, int rot) {
  var (x, y) = c;
  var (cw, ch) = (w, h);
  for (var i = 0; i < rot % 4; i++) {
    (x, y) = (ch - 1 - y, x);
    (cw, ch) = (ch, cw);
  }
  return (x, y);
}

/// Ports of a machine with [inputs] and [outputs], placed at [origin] with
/// rotation [rot]. Unrotated: inputs on the west side (then north), outputs
/// on the east side (then south), top to bottom.
List<Port> layoutPorts(int w, int h, int inputs, int outputs, Cell origin, int rot) {
  final out = <Port>[];
  Port make(int i, bool input, Cell local, Dir side) {
    final r = rotateLocal(local, w, h, rot);
    return Port(i, input, (origin.$1 + r.$1, origin.$2 + r.$2), side.rotated(rot));
  }

  for (var i = 0; i < inputs; i++) {
    out.add(i < h ? make(i, true, (0, i), Dir.w) : make(i, true, ((i - h) % w, 0), Dir.n));
  }
  for (var i = 0; i < outputs; i++) {
    out.add(
      i < h ? make(i, false, (w - 1, i), Dir.e) : make(i, false, ((i - h) % w, h - 1), Dir.s),
    );
  }
  return out;
}
