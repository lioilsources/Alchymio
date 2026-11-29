import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import 'package:chem_core/chem_core.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../lab_controller.dart';
import 'glass.dart';
import 'lab_game.dart';
import 'particles.dart';

/// A hand-authored effect running on a vessel for a while.
class _Timed {
  _Timed(this.fx, this.left);
  final FxSpec fx;
  double left;
}

/// Draws one vessel: glass, liquid, solids, foam and temperature cues, and
/// turns engine events into particles (§6.5).
class VesselComponent extends PositionComponent
    with TapCallbacks, DragCallbacks, HasGameReference<LabGame> {
  VesselComponent(this.tv) : shape = GlassShape.forEquipment(tv.equipment.id), super(priority: 10) {
    size = Vector2(shape.size.width, shape.size.height);
  }

  final TableVessel tv;
  final GlassShape shape;
  Color _liquid = const Color(0x66CFE8FF);
  double _colorTimer = 0;
  Color _target = const Color(0x66CFE8FF);
  double _time = 0;
  double _stir = 0;
  double _splint = 0;
  double _flare = 0;
  double _grow = 0;
  double _skitter = 0;
  double _steamTimer = 0;
  final List<_Timed> _manual = [];
  bool _dragging = false;

  LabController get c => game.controller;
  ChemData get data => c.content.chemData;
  ParticleLayer get particles => game.particles;

  double get surfaceY {
    final vol = tv.vessel.volumeMl(data);
    final f = (vol / tv.vessel.capacityMl).clamp(0.0, 1.0);
    return shape.innerBottom - f * shape.innerHeight;
  }

  @override
  void update(double dt) {
    _time += dt;
    if (!_dragging) {
      scale = Vector2.all(tv.scale);
      position = Vector2(
        tv.x - size.x * tv.scale / 2,
        LabLayout.tableY - size.y * tv.scale - tv.lift,
      );
    }
    _colorTimer -= dt;
    if (_colorTimer <= 0) {
      _colorTimer = 0.2;
      final hex = liquidColor(tv.vessel, data);
      _target = hex == null || hexColor(hex).a < 0.05
          ? const Color(0x66CFE8FF)
          : hexColor(hex).withValues(alpha: 0.85);
    }
    _liquid = Color.lerp(_liquid, _target, math.min(1, dt * 2.5))!;
    for (final m in _manual) {
      m.left -= dt;
    }
    _manual.removeWhere((m) => m.left <= 0);
    _stir = math.max(0, _stir - dt);
    _splint = math.max(0, _splint - dt);
    _flare = math.max(0, _flare - dt);
    _skitter = math.max(0, _skitter - dt);
    final t = tv.vessel.temperature;
    _steamTimer -= dt;
    if (t >= 60 && tv.vessel.hasWater() && _steamTimer <= 0) {
      _steamTimer = t >= 99 ? 0.08 : 0.35;
      particles.add_(
        Particle(
          ParticleKind.steam,
          _mouth.dx + particles.r(-12, 12),
          _mouth.dy,
          particles.r(-8, 8),
          -40,
          1.6,
          6,
          const Color(0x55FFFFFF),
        ),
      );
    }
  }

  Offset get _mouth => Offset(position.x + shape.mouthX, position.y + shape.mouthY);
  Offset _inLiquid() => Offset(
    position.x + shape.mouthX + particles.r(-shape.mouthWidth / 2.6, shape.mouthWidth / 2.6),
    position.y + particles.r(math.max(surfaceY + 6, shape.innerBottom - 30), shape.innerBottom - 4),
  );

  /// Turns one effect from the controller into visuals and sounds.
  void onFx(LabFx f) {
    final e = f.event;
    if (e == null) {
      switch (f.kind) {
        case 'add':
          game.sound('clink');
          for (var i = 0; i < 6; i++) {
            particles.add_(
              Particle(
                ParticleKind.splash,
                _mouth.dx + particles.r(-8, 8),
                position.y + surfaceY,
                particles.r(-60, 60),
                particles.r(-160, -60),
                0.5,
                2.5,
                const Color(0xAADDEEFF),
              ),
            );
          }
        case 'pour':
          game.sound('pour');
        case 'stir':
          _stir = 1.2;
        case 'ignite':
          _splint = 1.0;
          game.sound('whoosh');
        case 'splintRelight':
          _flare = 1.0;
        case 'splintOut':
          _splint = 0;
          _puff(const Color(0x88777777), 4);
        case 'balloon':
          game.sound('clink');
        case 'crystals':
          game.sound('ding');
          for (var i = 0; i < 14; i++) {
            particles.add_(
              Particle(
                ParticleKind.splash,
                _mouth.dx + particles.r(-shape.mouthWidth / 2, shape.mouthWidth / 2),
                position.y + shape.innerBottom - 6,
                particles.r(-30, 30),
                particles.r(-120, -40),
                0.7,
                2,
                const Color(0xFFFFFFFF),
              ),
            );
          }
      }
      return;
    }
    switch (e) {
      case GasEvolved(:final amount, :final inLiquid) when inLiquid:
        final n = (amount * 80).clamp(1, 10).round();
        for (var i = 0; i < n; i++) {
          final p = _inLiquid();
          particles.add_(
            Particle(
              ParticleKind.bubble,
              p.dx,
              p.dy,
              0,
              particles.r(-140, -70),
              3,
              particles.r(1.5, 4),
              const Color(0xFFFFFFFF),
              limitY: position.y + surfaceY - tv.foamMl / tv.vessel.capacityMl * shape.innerHeight,
            ),
          );
        }
        game.sound('fizz', throttle: 1.2);
      case GasEscaped(:final substance):
        final s = data.substances[substance];
        final col = s == null ? const Color(0x44FFFFFF) : hexColor(s.color);
        _puff(col.a < 0.05 ? const Color(0x33FFFFFF) : col.withValues(alpha: 0.5), 2);
      case PrecipitateFormed(:final substance, :final amount):
        final col = hexColor(data.substances[substance]!.color);
        final n = (amount * 60).clamp(2, 14).round();
        for (var i = 0; i < n; i++) {
          final p = _inLiquid();
          particles.add_(
            Particle(
              ParticleKind.fall,
              p.dx,
              position.y + surfaceY + 8,
              0,
              particles.r(20, 45),
              6,
              particles.r(1.5, 3),
              col,
              limitY: position.y + shape.innerBottom - 4,
            ),
          );
        }
      case Boiling():
        if (particles.rnd.nextDouble() < 0.5) {
          final p = _inLiquid();
          particles.add_(
            Particle(
              ParticleKind.bubble,
              p.dx,
              position.y + shape.innerBottom - 4,
              0,
              -120,
              2,
              particles.r(3, 6),
              const Color(0xFFFFFFFF),
              limitY: position.y + surfaceY,
            ),
          );
        }
        game.sound('bubble', throttle: 0.4);
      case ManualFx(:final fx):
        _manual.removeWhere((m) => m.fx.type == fx.type);
        _manual.add(_Timed(fx, 1.4));
        switch (fx.type) {
          case 'bang':
            game.bang();
          case 'sparks':
            for (var i = 0; i < 20; i++) {
              particles.add_(
                Particle(
                  ParticleKind.spark,
                  _mouth.dx,
                  _mouth.dy - 10,
                  particles.r(-220, 220),
                  particles.r(-420, -120),
                  0.7,
                  2.5,
                  hexColor(fx.params['color'] as String? ?? '#FFB000'),
                ),
              );
            }
          case 'smoke':
            _puff(const Color(0xCCFFFFFF), 5);
          case 'grow':
            _grow = math.min(1, _grow + 0.02);
          case 'skitter':
            _skitter = 1.5;
        }
      case Alarm():
        game.alarm();
      default:
    }
  }

  void _puff(Color color, int n) {
    for (var i = 0; i < n; i++) {
      particles.add_(
        Particle(
          ParticleKind.cloud,
          _mouth.dx + particles.r(-10, 10),
          _mouth.dy - 4,
          particles.r(-20, 20),
          particles.r(-60, -30),
          1.8,
          8,
          color,
        ),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    final v = tv.vessel;
    final w = size.x, h = size.y;
    final t = v.temperature;
    // Heat shimmer above the mouth.
    if (t > 45) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x33FFFFFF);
      for (var k = 0; k < 3; k++) {
        final path = Path()..moveTo(shape.mouthX - 20 + k * 20, -6);
        for (var y = 0.0; y < 40; y += 4) {
          path.lineTo(shape.mouthX - 20 + k * 20 + math.sin(_time * 8 + y / 5 + k) * 3, -6 - y);
        }
        canvas.drawPath(path, p);
      }
    }
    canvas.save();
    canvas.clipPath(shape.interior);
    // Solids at the bottom: undissolved or insoluble.
    var pile = 0.0;
    final water = v.hasWater();
    v.contents.forEach((id, n) {
      final s = data.substances[id];
      final m = data.materials[id];
      final solid = s?.isSolid ?? (m?.state == MatterState.s);
      if (!solid) return;
      final dissolved = water && s != null && s.soluble != Solubility.no;
      if (dissolved) return;
      final col = hexColor(s?.color ?? m!.color);
      final hh = math.min(26.0, n * 10 + 4);
      final rect = Rect.fromLTRB(0, shape.innerBottom - pile - hh, w, shape.innerBottom - pile);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = col.a < 0.1 ? const Color(0xFFEEEEEE) : col,
      );
      if (_manual.any((x) => x.fx.type == 'glow')) {
        canvas.drawRect(rect, Paint()..color = const Color(0x88FF6A00));
      }
      pile += hh;
    });
    // Liquid with a moving surface.
    final sy = surfaceY;
    if (v.volumeMl(data) > 0.5) {
      final path = Path()..moveTo(0, sy);
      final amp = _stir > 0 ? 4.0 : (t >= 99 ? 2.5 : 1.2);
      for (var x = 0.0; x <= w; x += 6) {
        path.lineTo(x, sy + math.sin(_time * 3 + x / 14) * amp);
      }
      path
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, Paint()..color = _liquid);
    }
    // Foam: rises from the surface and can spill over the rim.
    final foamH = tv.foamMl / v.capacityMl * shape.innerHeight;
    if (foamH > 1) {
      final top = sy - foamH;
      canvas.drawRect(Rect.fromLTRB(0, top, w, sy), Paint()..color = const Color(0xF2FFFFFF));
    }
    canvas.restore();
    if (foamH > 1 && sy - foamH < 0) {
      final over = -(sy - foamH);
      final foam = Paint()..color = const Color(0xF2FFFFFF);
      for (var k = -2; k <= 2; k++) {
        canvas.drawCircle(
          Offset(shape.mouthX + k * 14, -over * 0.4 + (k.abs() * 6)),
          14 + over * 0.15,
          foam,
        );
      }
      canvas.drawRRect(
        RRect.fromLTRBR(
          shape.mouthX - shape.mouthWidth / 2 - 6,
          0,
          shape.mouthX - shape.mouthWidth / 2 + 8,
          math.min(h, over * 1.5),
          const Radius.circular(7),
        ),
        foam,
      );
    }
    // Black snake grows out of the mouth.
    if (_grow > 0) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          shape.mouthX - 16,
          -_grow * 160,
          shape.mouthX + 16,
          sy,
          const Radius.circular(14),
        ),
        Paint()..color = const Color(0xFF151515),
      );
    }
    // Glass.
    final glass = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round
      ..color = t > 300 ? const Color(0xFFFF5A3C) : const Color(0xCCE8F4FF);
    if (shape.porcelain) {
      glass
        ..strokeWidth = 6
        ..color = t > 300 ? const Color(0xFFFFB199) : const Color(0xFFF5F5F0);
    }
    if (tv.equipment.id == 'eq.tongs') {
      glass
        ..strokeWidth = 5
        ..color = const Color(0xFF9EA7AD);
    }
    canvas.drawPath(shape.outline, glass);
    canvas.drawPath(
      shape.outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x66FFFFFF),
    );
    // Frost when cold.
    if (t < 12) {
      canvas.save();
      canvas.clipPath(shape.interior);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = Color.fromARGB(((12 - t).clamp(0, 10) * 10).round(), 255, 255, 255),
      );
      canvas.restore();
    }
    // Stirring rod.
    if (_stir > 0) {
      final x = shape.mouthX + math.sin(_time * 10) * shape.mouthWidth / 4;
      canvas.drawLine(
        Offset(x, -50),
        Offset(x - 6, h - 16),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xCCDDEEFF),
      );
    }
    // Skittering sodium.
    if (_skitter > 0) {
      final x = shape.mouthX + math.sin(_time * 9) * shape.mouthWidth / 3;
      canvas.drawCircle(Offset(x, sy - 3), 6, Paint()..color = const Color(0xFFD9DADB));
    }
    // Hand-authored flames at the mouth.
    for (final m in _manual.where((m) => m.fx.type == 'flame')) {
      final col = hexColor(m.fx.params['color'] as String? ?? '#FF9A00');
      final big = switch (m.fx.params['size']) {
        'large' => 1.8,
        'medium' => 1.2,
        _ => 0.8,
      };
      _flame(canvas, Offset(shape.mouthX, shape.mouthY - 4), 26 * big, 60 * big, col, m.left);
      if (col.computeLuminance() > 0.9) {
        // Burning magnesium: a dazzling glow around the flame.
        canvas.drawCircle(
          Offset(shape.mouthX, shape.mouthY - 20),
          70 * big,
          Paint()
            ..color = const Color(0x88FFFFFF)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
        );
      }
    }
    for (final m in _manual.where((m) => m.fx.type == 'scent')) {
      final y = -30 - (1.4 - m.left) * 40;
      canvas.drawCircle(Offset(shape.mouthX + 18, y), 7, Paint()..color = const Color(0xFFFF6F91));
      canvas.drawCircle(
        Offset(shape.mouthX + 26, y - 10),
        5,
        Paint()..color = const Color(0xFFFFC75F),
      );
    }
    // Balloon over the neck, inflating with the gas inside.
    if (v.closure == Closure.balloon) {
      final gas = c.gasIn(tv);
      final r = 12 + 34 * math.sqrt(gas.clamp(0, 4));
      final paint = Paint()..color = const Color(0xE6FF6F91);
      canvas.drawRRect(
        RRect.fromLTRBR(shape.mouthX - 14, -18, shape.mouthX + 14, 6, const Radius.circular(6)),
        paint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(shape.mouthX, -14 - r), width: r * 1.8, height: r * 2.1),
        paint,
      );
      canvas.drawCircle(
        Offset(shape.mouthX - r * 0.35, -14 - r * 1.35),
        r * 0.18,
        Paint()..color = const Color(0x66FFFFFF),
      );
    }
    // Splint at the mouth.
    if (_splint > 0) {
      final tip = Offset(shape.mouthX + 30, -24);
      canvas.drawLine(
        tip,
        tip + const Offset(90, -50),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFC79A5B),
      );
      _flame(
        canvas,
        tip,
        _flare > 0 ? 22 : 10,
        _flare > 0 ? 50 : 20,
        _flare > 0 ? const Color(0xFFFFF2B0) : const Color(0xFFFFA126),
        1,
      );
    }
    if (tv.thermometer) _thermometer(canvas);
    if (tv.paperFor > 0) _paper(canvas);
    if (tv.funnel) _funnel(canvas);
    if (tv.receiver != null) _condenser(canvas);
    if (tv.equipment.id == 'eq.hofmann') _hofmann(canvas);
    final fc = tv.flameColor;
    if (fc != null) {
      _flame(
        canvas,
        Offset(shape.mouthX, shape.mouthY - 6),
        26,
        64,
        hexColor(fc),
        0.8 + 0.2 * math.sin(_time * 12),
      );
    }
  }

  /// A funnel with filter paper on the mouth; caught solids lie in it.
  void _funnel(Canvas canvas) {
    final x = shape.mouthX, top = -70.0;
    final cone = Path()
      ..moveTo(x - 46, top)
      ..lineTo(x + 46, top)
      ..lineTo(x + 6, top + 50)
      ..lineTo(x + 6, top + 74)
      ..lineTo(x - 6, top + 74)
      ..lineTo(x - 6, top + 50)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0x55FFFFFF));
    canvas.drawPath(
      cone,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xCCFFFFFF),
    );
    final paper = Path()
      ..moveTo(x - 38, top + 4)
      ..lineTo(x + 38, top + 4)
      ..lineTo(x, top + 46)
      ..close();
    canvas.drawPath(paper, Paint()..color = const Color(0xFFF5F0E1));
    var y = top + 40.0;
    tv.filterCake.forEach((id, n) {
      final col = hexColor(data.substances[id]?.color ?? data.materials[id]?.color ?? '#FFFFFF');
      final h = math.min(14.0, 4 + n * 6);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 30, height: h),
        Paint()..color = col,
      );
      y -= h * 0.7;
    });
  }

  /// The condenser: a tube from the mouth down to the receiver.
  void _condenser(Canvas canvas) {
    final r = c.vesselById(tv.receiver!);
    if (r == null) return;
    final dx = (r.x - tv.x) / tv.scale;
    final tube = Path()
      ..moveTo(shape.mouthX, -10)
      ..lineTo(shape.mouthX + 30, -40)
      ..lineTo(size.x / 2 + dx - 20, 20)
      ..lineTo(size.x / 2 + dx, 40);
    canvas.drawPath(
      tube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = const Color(0x5590CAF9),
    );
    canvas.drawPath(
      tube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xCCFFFFFF),
    );
  }

  /// Two arms above the Hofmann voltameter: hydrogen left, oxygen right;
  /// the gas pushes the water down, twice as far on the hydrogen side.
  void _hofmann(Canvas canvas) {
    const armH = 150.0, armW = 22.0;
    final arms = [(size.x * 0.25, 'h2'), (size.x * 0.75, 'o2')];
    for (final (x, gas) in arms) {
      final rect = Rect.fromLTWH(x - armW / 2, -armH, armW, armH);
      canvas.drawRect(rect, Paint()..color = const Color(0x66CFE8FF));
      final n = tv.vessel.amount(gas);
      final h = math.min(armH - 10, n * 70);
      canvas.drawRect(
        Rect.fromLTWH(x - armW / 2, -armH, armW, h),
        Paint()..color = const Color(0xCCFFFFFF),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xCCFFFFFF),
      );
    }
    // The switch: yellow when the current is on.
    canvas.drawCircle(
      Offset(size.x / 2, size.y + 4),
      10,
      Paint()..color = tv.current ? const Color(0xFFFFE066) : const Color(0xFF607D8B),
    );
  }

  /// A thermometer standing in the vessel; the column and the number show
  /// the temperature (§6.2).
  void _thermometer(Canvas canvas) {
    final t = tv.vessel.temperature;
    final x = shape.mouthX + shape.mouthWidth * 0.25;
    final top = -50.0, bottom = shape.innerBottom - 10;
    final glass = RRect.fromRectAndRadius(
      Rect.fromLTRB(x - 5, top, x + 5, bottom),
      const Radius.circular(5),
    );
    canvas.drawRRect(glass, Paint()..color = const Color(0xDDFFFFFF));
    final f = ((t - 0) / 120).clamp(0.0, 1.0);
    final colTop = bottom - 8 - f * (bottom - top - 16);
    canvas.drawRect(
      Rect.fromLTRB(x - 2, colTop, x + 2, bottom - 4),
      Paint()..color = const Color(0xFFD7263D),
    );
    canvas.drawCircle(Offset(x, bottom - 4), 7, Paint()..color = const Color(0xFFD7263D));
    final label = TextPainter(
      text: TextSpan(
        text: '${t.round()}°',
        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 20, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = Rect.fromLTWH(x + 8, top - 4, label.width + 12, label.height + 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(8)),
      Paint()..color = const Color(0xCC263238),
    );
    label.paint(canvas, Offset(box.left + 6, box.top + 2));
  }

  /// A dipped indicator paper next to the vessel and the colour scale
  /// 1–13 under it; the matching step is framed.
  void _paper(Canvas canvas) {
    final ph = tv.paperPh;
    final x = size.x + 10;
    final strip = Rect.fromLTWH(x, 10, 16, 70);
    canvas.drawRect(strip, Paint()..color = const Color(0xFFF5F0E1));
    final col = ph == null ? null : c.paperColor(ph);
    if (col != null) {
      canvas.drawRect(Rect.fromLTWH(x, 50, 16, 30), Paint()..color = hexColor(col));
    }
    const steps = [1, 3, 5, 7, 9, 11, 13];
    for (var i = 0; i < steps.length; i++) {
      final sc = c.paperColor(steps[i]);
      if (sc == null) continue;
      final r = Rect.fromLTWH(x - 40 + i * 14, 90, 13, 13);
      canvas.drawRect(r, Paint()..color = hexColor(sc));
      if (steps[i] == ph) {
        canvas.drawRect(
          r.inflate(2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFFFFFFFF),
        );
      }
    }
    if (ph != null) {
      final label = TextPainter(
        text: TextSpan(
          text: '$ph',
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(x + 22, 52));
    }
  }

  void _flame(Canvas canvas, Offset base, double w, double h, Color color, double life) {
    final flick = 1 + math.sin(_time * 22) * 0.08;
    final path = Path()
      ..moveTo(base.dx - w / 2, base.dy)
      ..quadraticBezierTo(base.dx - w / 2, base.dy - h * 0.5, base.dx, base.dy - h * flick)
      ..quadraticBezierTo(base.dx + w / 2, base.dy - h * 0.5, base.dx + w / 2, base.dy)
      ..close();
    final a = math.min(1.0, life * 2);
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.85 * a));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.35 * a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  // ------------------------------------------------------------- input

  @override
  void onTapUp(TapUpEvent event) => c.tapVessel(tv.id);

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragging = true;
    priority = 50;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    position += event.localDelta;
    c.moveVessel(tv.id, position.x + size.x * tv.scale / 2);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragging = false;
    priority = 10;
    c.dropVessel(tv.id);
  }
}
