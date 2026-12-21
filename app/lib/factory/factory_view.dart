import 'dart:math' as math;
import 'dart:ui';

import 'package:factory_core/factory_core.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart'
    show BoxFit, Icons, IconData, TextPainter, TextSpan, TextStyle, paintImage;

import '../art.dart';

import '../lexikon/equation_view.dart';
import 'factory_controller.dart';

/// Pixels per cell at zoom 1.
const cellPx = 48.0;

IconData machineIcon(String def) => switch (def) {
  'm.pump' => Icons.water,
  'm.evaporator' => Icons.wb_sunny_outlined,
  'm.solar_panel' => Icons.solar_power,
  'm.air_collector' => Icons.air,
  'm.air_separator' => Icons.call_split,
  'm.electrolyzer' => Icons.bolt,
  'm.drill' => Icons.hardware,
  'm.furnace' => Icons.local_fire_department,
  'm.boiler' => Icons.factory,
  'm.stirred_reactor' => Icons.blender,
  'm.chimney' => Icons.cloud,
  'm.catalytic_reactor' => Icons.hive,
  'm.absorber' => Icons.water_drop,
  'm.crystallizer' => Icons.diamond,
  'm.scrubber' => Icons.cleaning_services,
  'm.blast_furnace' => Icons.fireplace,
  'm.glassworks' => Icons.wine_bar,
  'm.solvay_tower' => Icons.science,
  'p.belt' => Icons.double_arrow,
  'p.pipe' => Icons.horizontal_rule,
  'p.splitter' => Icons.call_split,
  'p.merger' => Icons.call_merge,
  'p.sorter' => Icons.filter_alt,
  'p.bridge' => Icons.turn_right,
  'p.tank' => Icons.propane_tank,
  'p.storage' => Icons.warehouse,
  _ => Icons.precision_manufacturing,
};

/// The Factory map as a Flame scene: one component draws the grid, the
/// buildings and the moving packets; the screen handles gestures.
class FactoryGame extends FlameGame {
  FactoryGame(this.controller, {ArtStyle Function()? style})
    : style = style ?? (() => ArtStyle.flat);
  final FactoryController controller;

  /// The picture style; sprites load on first use and the old ones stay cached.
  final ArtStyle Function() style;

  final _ready = <String, Image>{};
  final _loading = <String>{};

  /// The image at [path], or null while it loads (or when it is missing: the
  /// map then draws the plain shapes).
  Image? sprite(String path) {
    final img = _ready[path];
    if (img != null) return img;
    if (_loading.add(path)) {
      images.load(path).then((i) => _ready[path] = i).ignore();
    }
    return null;
  }

  /// Top-left of the view in map pixels, and the zoom.
  Offset pan = const Offset(-40, -20);
  double zoom = 1;

  double _time = 0;

  @override
  Color backgroundColor() => const Color(0xFF263238);

  @override
  Future<void> onLoad() async {
    images.prefix = '';
    world.add(_MapLayer(this));
    camera.viewfinder.anchor = Anchor.topLeft;
  }

  @override
  void update(double dt) {
    _time += dt;
    controller.advance(dt);
    camera.viewfinder
      ..zoom = zoom
      ..position = Vector2(pan.dx, pan.dy);
    super.update(dt);
  }

  /// Widget-local point → map cell.
  Cell cellAt(Offset local) {
    final p = local / zoom + pan;
    return ((p.dx / cellPx).floor(), (p.dy / cellPx).floor());
  }

  String? _fitted;

  /// First view of a map: zoomed so building is possible, the warehouse in
  /// the middle. Again after a switch to another map.
  void fitOnce(Size view) {
    final id = '${controller.state.mapId}/${controller.state.generation}';
    if (_fitted == id || view.isEmpty) return;
    _fitted = id;
    zoom = 0.8;
    final (sx, sy) = controller.state.map.storageAt;
    final centre = Offset((sx - 2.5) * cellPx, (sy - 2.0) * cellPx);
    pan = centre - Offset(view.width, view.height) / (2 * zoom);
    clampView(view);
  }

  /// Keeps the map in view: centred when it fits, edges never far inside.
  void clampView(Size view) {
    final s = controller.state;
    final w = s.map.width * cellPx, h = s.map.height * cellPx;
    final vw = view.width / zoom, vh = view.height / zoom;
    double axis(double p, double size, double v) =>
        size <= v ? -(v - size) / 2 : p.clamp(0, size - v).toDouble();
    pan = Offset(axis(pan.dx, w, vw), axis(pan.dy, h, vh));
  }
}

class _MapLayer extends Component {
  _MapLayer(this.game);
  final FactoryGame game;

  FactoryController get c => game.controller;
  FactoryState get s => c.state;

  final Map<String, Color> _colors = {};
  Color color(String id) => _colors[id] ??= matterColor(c.content, id);

  static final _icons = <(IconData, Color), TextPainter>{};
  void icon(Canvas canvas, IconData data, Offset center, double size, Color col) {
    final tp = _icons[(data, col)] ??= TextPainter(
      text: TextSpan(
        text: String.fromCharCode(data.codePoint),
        style: TextStyle(fontFamily: data.fontFamily, fontSize: 64, color: col),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(size / 64);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  Rect cellRect(Cell c, [int w = 1, int h = 1]) =>
      Rect.fromLTWH(c.$1 * cellPx, c.$2 * cellPx, w * cellPx, h * cellPx);

  Offset center(Cell c) => Offset((c.$1 + 0.5) * cellPx, (c.$2 + 0.5) * cellPx);

  @override
  void render(Canvas canvas) {
    _tiles(canvas);
    _pollution(canvas);
    final dim = c.flows;
    if (dim) {
      // "Co kam teče": the map goes dark so the flows stand out.
      canvas.drawRect(
        Rect.fromLTWH(0, 0, s.map.width * cellPx, s.map.height * cellPx),
        Paint()..color = const Color(0xAA000000),
      );
    }
    for (final e in s.entities) {
      switch (e) {
        case Belt():
          _belt(canvas, e, dim);
        case Pipe():
          _pipe(canvas, e, dim);
        case Node():
          _node(canvas, e, dim);
        case Storage():
          _storage(canvas, e);
        case MachineEntity():
          _machine(canvas, e, dim);
      }
    }
    _guide(canvas);
  }

  /// What went up the chimneys shows (§5.7): sulphur dioxide yellows the
  /// land (acid rain), carbon dioxide hangs as haze. Never a defeat.
  void _pollution(Canvas canvas) {
    final m = s.map;
    final all = cellRect((0, 0), m.width, m.height);
    final so2 = s.vented['so2'] ?? 0;
    final co2 = s.vented['co2'] ?? 0;
    if (so2 > 0) {
      final a = (so2 / 400).clamp(0.0, 0.35);
      canvas.drawRect(all, Paint()..color = const Color(0xFFD4C21A).withValues(alpha: a));
    }
    if (co2 > 0) {
      final a = (co2 / 800).clamp(0.0, 0.3);
      canvas.drawRect(all, Paint()..color = const Color(0xFFB0BEC5).withValues(alpha: a));
    }
  }

  void _tiles(Canvas canvas) {
    final m = s.map;
    final mars = m.look == 'mars';
    // Mars: rusty dust, white polar ice instead of sea, dark rocks.
    final ground = Paint()..color = mars ? const Color(0xFFC1663A) : const Color(0xFF8BAF6A);
    final water = Paint()..color = mars ? const Color(0xFFE8F1F8) : const Color(0xFF4F9FD8);
    final rock = Paint()..color = mars ? const Color(0xFF6D3B26) : const Color(0xFF7D7D7D);
    final soil = Paint()..color = const Color(0xFF7A5A3A);
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x22000000);
    for (var y = 0; y < m.height; y++) {
      for (var x = 0; x < m.width; x++) {
        final t = m.rows[y][x];
        final r = cellRect((x, y));
        final crop = m.soils[t];
        canvas.drawRect(r, switch (t) {
          '~' => water,
          '#' => rock,
          _ when crop != null => soil,
          _ => ground,
        });
        if (crop != null) {
          // Rows of plants: green beet leaves, yellow-flowering oilseed.
          final leaf = Paint()
            ..color = crop == 'c12h22o11' ? const Color(0xFF66BB6A) : const Color(0xFFFDD835);
          for (var k = 0; k < 3; k++) {
            canvas.drawCircle(r.topLeft + Offset(12.0 + k * 16, 16), 5, leaf);
            canvas.drawCircle(r.topLeft + Offset(20.0 + k * 12, 40), 5, leaf);
          }
        }
        final dep = m.deposits[t];
        if (dep != null) {
          final col = color(dep);
          for (var k = 0; k < 4; k++) {
            canvas.drawCircle(
              r.topLeft + Offset(10.0 + (k % 2) * 24 + (y % 2) * 4, 12.0 + (k ~/ 2) * 22),
              6,
              Paint()..color = col,
            );
          }
          if (s.depositAt((x, y)) == null) {
            canvas.drawRect(r, Paint()..color = const Color(0x66000000));
          }
        }
        if (t == '~' && !mars) {
          final wave = math.sin(game._time * 2 + x + y) * 3;
          canvas.drawLine(
            r.centerLeft + Offset(8, wave),
            r.centerRight + Offset(-8, wave),
            Paint()
              ..strokeWidth = 2
              ..color = const Color(0x55FFFFFF),
          );
        }
        canvas.drawRect(r, grid);
      }
    }
    // Land not yet bought is shaded (§5.9 "větší pozemek").
    // Land not bought yet is shaded: right of the plot and below it.
    final shade = Paint()..color = const Color(0x88000000);
    if (s.buildWidth < m.width) {
      canvas.drawRect(
        Rect.fromLTWH(
          s.buildWidth * cellPx,
          0,
          (m.width - s.buildWidth) * cellPx,
          m.height * cellPx,
        ),
        shade,
      );
    }
    if (s.buildHeight < m.height) {
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          s.buildHeight * cellPx,
          s.buildWidth * cellPx,
          (m.height - s.buildHeight) * cellPx,
        ),
        shade,
      );
    }
  }

  void _belt(Canvas canvas, Belt b, bool dim) {
    final r = cellRect(b.origin).deflate(4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = dim ? const Color(0xFF37474F) : const Color(0xFF455A64),
    );
    // Chevrons move with the belt.
    final o = center(b.origin);
    final dir = Offset(b.dir.dx.toDouble(), b.dir.dy.toDouble());
    final side = Offset(-dir.dy, dir.dx);
    final shift = ((s.tick % beltEvery) + c.phase) / beltEvery;
    final chevron = Paint()
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..color = const Color(0x55FFFFFF);
    for (var k = -1; k <= 0; k++) {
      final p = o + dir * ((k + shift) * cellPx / 2);
      canvas.drawPath(
        Path()
          ..moveTo((p - dir * 6 + side * 10).dx, (p - dir * 6 + side * 10).dy)
          ..lineTo((p + dir * 4).dx, (p + dir * 4).dy)
          ..lineTo((p - dir * 6 - side * 10).dx, (p - dir * 6 - side * 10).dy),
        chevron,
      );
    }
    for (var i = 0; i < 4; i++) {
      final id = b.slots[i];
      if (id == null) continue;
      final moving = i < 3 && b.slots[i + 1] == null ? shift : 0.0;
      final t = (i + 0.5 + moving) / 4 - 0.5;
      final p = o + dir * (t * cellPx);
      canvas.drawCircle(p, 8, Paint()..color = color(id));
      canvas.drawCircle(
        p,
        8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x88000000),
      );
    }
  }

  void _pipe(Canvas canvas, Pipe p, bool dim) {
    final o = center(p.origin);
    final dir = Offset(p.dir.dx.toDouble(), p.dir.dy.toDouble());
    final a = o - dir * (cellPx / 2), b = o + dir * (cellPx / 2);
    canvas.drawLine(
      a,
      b,
      Paint()
        ..strokeWidth = 18
        ..color = const Color(0xFF90A4AE),
    );
    final sub = p.substance;
    if (sub != null) {
      final fill = (p.amount / pipeCapacity).clamp(0.2, 1.0);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = 12 * fill * (dim ? 1.4 : 1)
          ..color = color(sub),
      );
    }
    final tip = Paint()..color = const Color(0xFF607D8B);
    canvas.drawCircle(b - dir * 6, 5, tip);
    if (p.mismatch) icon(canvas, Icons.priority_high, o, 26, const Color(0xFFE53935));
  }

  void _node(Canvas canvas, Node n, bool dim) {
    final r = cellRect(n.origin).deflate(5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(10)),
      Paint()..color = const Color(0xFF546E7A),
    );
    final sub = n.substance;
    if (sub != null) canvas.drawCircle(r.center, 9, Paint()..color = color(sub));
    icon(canvas, machineIcon(n.def), r.center, 26, const Color(0xEEFFFFFF));
    final dir = Offset(n.dir.dx.toDouble(), n.dir.dy.toDouble());
    canvas.drawCircle(r.center + dir * 17, 4, Paint()..color = const Color(0xFFFFE066));
  }

  void _storage(Canvas canvas, Storage w) {
    final r = cellRect(w.origin, 3, 3).deflate(4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(12)),
      Paint()..color = const Color(0xFF8D6E63),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.deflate(10), const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF5D4037),
    );
    icon(canvas, Icons.warehouse, r.center, 64, const Color(0xFFFFF3E0));
    final out = cellRect(w.outPortCell);
    canvas.drawRect(
      Rect.fromLTWH(out.left + 14, out.bottom - 10, cellPx - 28, 10),
      Paint()..color = w.dispense == null ? const Color(0xFF5D4037) : color(w.dispense!),
    );
  }

  void _machine(Canvas canvas, MachineEntity m, bool dim) {
    final cells = s.cellsOf(m);
    final (w, h) = s.sizeOf(m.def, m.rot);
    final r = cellRect(cells.first, w, h).deflate(4);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
    canvas.drawRRect(rr, Paint()..color = dim ? const Color(0xFF455A64) : const Color(0xFFCFD8DC));
    final img = game.sprite(Art.machine(game.style(), m.def));
    if (img != null) {
      canvas.save();
      canvas.clipRRect(rr);
      paintImage(
        canvas: canvas,
        rect: r,
        image: img,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
      if (dim) canvas.drawRRect(rr, Paint()..color = const Color(0x99000000));
      canvas.restore();
    } else {
      icon(
        canvas,
        machineIcon(m.def),
        r.center,
        math.min(r.width, r.height) * 0.55,
        const Color(0xFF37474F),
      );
    }
    // Ports: the substance each one carries, blanked when unused (§5.4).
    for (final p in s.portsOf(m)) {
      final sub = s.portSubstance(m, p);
      final o = center(p.cell) + Offset(p.side.dx * cellPx * 0.42, p.side.dy * cellPx * 0.42);
      canvas.drawCircle(o, 9, Paint()..color = sub == null ? const Color(0xFF78909C) : color(sub));
      canvas.drawCircle(
        o,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = p.input ? const Color(0xFF1E88E5) : const Color(0xFFFB8C00),
      );
    }
    // Status light (§5.4).
    canvas.drawCircle(
      r.topRight + const Offset(-12, 12),
      7,
      Paint()
        ..color = switch (m.status) {
          MachineStatus.running => const Color(0xFF66BB6A),
          MachineStatus.waiting => const Color(0xFFFFEE58),
          MachineStatus.full => const Color(0xFFEF5350),
          MachineStatus.noPower => const Color(0xFF9E9E9E),
          MachineStatus.idle => const Color(0xFF607D8B),
        },
    );
    if (m.id == c.inspected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(14)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFE066),
      );
    }
  }

  /// A see-through outline of the next guide piece (no text needed).
  void _guide(Canvas canvas) {
    final g = c.nextGuide;
    if (g == null) return;
    final (w, h) = s.sizeOf(g.def, 0);
    final r = cellRect((g.x, g.y), w, h).deflate(3);
    final pulse = 0.5 + 0.5 * math.sin(game._time * 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(10)),
      Paint()..color = Color.fromARGB((60 + pulse * 60).round(), 255, 230, 102),
    );
    icon(canvas, machineIcon(g.def), r.center, 30, const Color(0xCCFFFFFF));
    icon(
      canvas,
      Icons.touch_app,
      r.center + Offset(18, 26 + pulse * 10),
      44,
      const Color(0xFFFFFFFF),
    );
  }
}
