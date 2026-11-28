import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_audio/flame_audio.dart';

import '../lab_controller.dart';
import 'particles.dart';
import 'vessel_component.dart';

/// The LAB table as a Flame scene. Shelf, drawer and texts are Flutter
/// widgets around it; this draws the table, glass and effects.
class LabGame extends FlameGame {
  LabGame(this.controller, {this.audio = true});

  final LabController controller;
  final bool audio;
  final ParticleLayer particles = ParticleLayer()..priority = 40;
  final Map<int, VesselComponent> _vessels = {};
  final Map<String, double> _lastSound = {};
  double _clock = 0;
  double _shake = 0;
  double _flash = 0;
  double _alarm = 0;
  double _zoom = 1;
  Vector2 _base = Vector2.zero();

  static const sounds = [
    'fizz',
    'bubble',
    'bang',
    'hiss',
    'clink',
    'pour',
    'ding',
    'whoosh',
    'alarm',
  ];

  @override
  Color backgroundColor() => const Color(0xFF2E3B55);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    world.add(_TableBackground());
    world.add(BurnerComponent());
    world.add(particles);
    world.add(_Overlay(this));
    if (audio) {
      FlameAudio.updatePrefix('assets/audio/');
      await FlameAudio.audioCache.loadAll([for (final s in sounds) '$s.wav']);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _zoom = math.min(size.x / LabLayout.width, size.y / LabLayout.height);
    camera.viewfinder.zoom = _zoom;
    _base = Vector2(
      -(size.x / _zoom - LabLayout.width) / 2,
      -(size.y / _zoom - LabLayout.height) / 2,
    );
    camera.viewfinder.position = _base.clone();
  }

  /// Widget-local position → table coordinates (for drops from the drawer).
  Vector2 toTable(Offset local) => Vector2(local.dx, local.dy) / _zoom + _base;

  @override
  void update(double dt) {
    final step = math.min(dt, 1 / 20);
    _clock += dt;
    controller.tick(step);
    // Keep components in sync with the table.
    final ids = {for (final v in controller.vessels) v.id};
    for (final id in _vessels.keys.toList()) {
      if (!ids.contains(id)) _vessels.remove(id)!.removeFromParent();
    }
    for (final v in controller.vessels) {
      if (!_vessels.containsKey(v.id)) {
        final comp = VesselComponent(v);
        _vessels[v.id] = comp;
        world.add(comp);
      }
    }
    for (final f in controller.drainFx()) {
      _vessels[f.vesselId]?.onFx(f);
    }
    _shake = math.max(0, _shake - dt);
    final s = _shake * 30;
    camera.viewfinder.position = _base + Vector2(particles.r(-s, s), particles.r(-s, s));
    _flash = math.max(0, _flash - dt * 2.5);
    _alarm = math.max(0, _alarm - dt);
    super.update(dt);
  }

  void bang() {
    _shake = 0.35;
    _flash = 1;
    sound('bang');
  }

  void alarm() {
    _alarm = 3;
    sound('alarm');
  }

  /// Plays a sound at most once per [throttle] seconds.
  void sound(String name, {double throttle = 0.08}) {
    if (!audio) return;
    final last = _lastSound[name] ?? -99;
    if (_clock - last < throttle) return;
    _lastSound[name] = _clock;
    FlameAudio.play('$name.wav', volume: 0.7);
  }
}

class _TableBackground extends PositionComponent {
  _TableBackground() : super(priority: 0);

  @override
  void render(Canvas canvas) {
    const w = LabLayout.width, h = LabLayout.height, ty = LabLayout.tableY;
    // Wall with tiles.
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, ty), Paint()..color = const Color(0xFF3D5A80));
    final tile = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x22FFFFFF);
    for (var x = 0.0; x < w; x += 80) {
      canvas.drawLine(Offset(x, 0), Offset(x, ty), tile);
    }
    for (var y = 0.0; y < ty; y += 80) {
      canvas.drawLine(Offset(0, y), Offset(w, y), tile);
    }
    // Table top.
    canvas.drawRect(
      const Rect.fromLTWH(0, ty, w, h - ty),
      Paint()..color = const Color(0xFFB07A4F),
    );
    canvas.drawRect(const Rect.fromLTWH(0, ty, w, 10), Paint()..color = const Color(0xFFD39B6A));
    // Sink on the left.
    canvas.drawRRect(
      RRect.fromLTRBR(20, ty - 6, LabLayout.sinkRight - 20, ty + 40, const Radius.circular(14)),
      Paint()..color = const Color(0xFF9FB4C7),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(36, ty + 2, LabLayout.sinkRight - 36, ty + 30, const Radius.circular(10)),
      Paint()..color = const Color(0xFF5D7286),
    );
    final tap = Paint()
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFFC9D6E2);
    canvas.drawPath(
      Path()
        ..moveTo(60, ty - 6)
        ..lineTo(60, ty - 120)
        ..quadraticBezierTo(60, ty - 150, 100, ty - 150)
        ..lineTo(120, ty - 150)
        ..lineTo(120, ty - 120),
      tap,
    );
    // Fume hood on the right.
    const hl = LabLayout.hoodLeft;
    canvas.drawRect(
      const Rect.fromLTWH(hl, 20, w - hl - 10, ty - 20),
      Paint()..color = const Color(0x334FC3F7),
    );
    canvas.drawRect(
      const Rect.fromLTWH(hl, 20, w - hl - 10, ty - 20),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFFB0BEC5),
    );
    canvas.drawRect(
      const Rect.fromLTWH(hl, 20, w - hl - 10, 40),
      Paint()..color = const Color(0xFF90A4AE),
    );
  }
}

/// The burner: tap to cycle the flame 0–3, or to light the splint.
class BurnerComponent extends PositionComponent with TapCallbacks, HasGameReference<LabGame> {
  BurnerComponent() : super(size: Vector2(90, 120), priority: 5);
  double _t = 0;

  @override
  void update(double dt) {
    _t += dt;
    final x = game.controller.burnerX;
    position = x == null ? Vector2(-500, -500) : Vector2(x - 45, LabLayout.tableY + 2);
  }

  @override
  bool containsLocalPoint(Vector2 point) =>
      game.controller.burnerX != null && super.containsLocalPoint(point);

  @override
  void onTapUp(TapUpEvent event) => game.controller.tapBurner();

  @override
  void render(Canvas canvas) {
    if (game.controller.burnerX == null) return;
    if (game.controller.tripod) {
      // Tripod with gauze: vessels on it stand [LabLayout.tripodLift] higher.
      final leg = Paint()
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF37474F);
      const top = -LabLayout.tripodLift;
      canvas.drawLine(const Offset(-10, 88), const Offset(0, top), leg);
      canvas.drawLine(const Offset(100, 88), const Offset(90, top), leg);
      canvas.drawLine(const Offset(45, 92), const Offset(45, top + 6), leg..strokeWidth = 4);
      canvas.drawRect(
        const Rect.fromLTRB(-14, top - 4, 104, top + 2),
        Paint()..color = const Color(0xFF90A4AE),
      );
    }
    final base = Paint()..color = const Color(0xFF546E7A);
    canvas.drawRRect(RRect.fromLTRBR(10, 70, 80, 90, const Radius.circular(6)), base);
    canvas.drawRect(const Rect.fromLTWH(36, 20, 18, 52), Paint()..color = const Color(0xFF78909C));
    final level = game.controller.burnerLevel;
    if (level == 0) return;
    final h = 18.0 + level * 14;
    final flick = 1 + math.sin(_t * 25) * 0.07;
    final outer = Path()
      ..moveTo(32, 20)
      ..quadraticBezierTo(30, 20 - h * 0.6, 45, 20 - h * flick)
      ..quadraticBezierTo(60, 20 - h * 0.6, 58, 20)
      ..close();
    canvas.drawPath(outer, Paint()..color = const Color(0xCC4A7BFF));
    final inner = Path()
      ..moveTo(38, 20)
      ..quadraticBezierTo(38, 20 - h * 0.35, 45, 20 - h * 0.55)
      ..quadraticBezierTo(52, 20 - h * 0.35, 52, 20)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFF9FC4FF));
  }
}

/// Flash after a bang, red pulse during an alarm.
class _Overlay extends Component {
  _Overlay(this.game) : super(priority: 100);
  final LabGame game;

  @override
  void render(Canvas canvas) {
    if (game.controller.fastTime) {
      // Hourglass on: a small turning glass in the corner of the table.
      final a = game._clock * 2;
      canvas.save();
      canvas.translate(LabLayout.width - 300, 110);
      canvas.rotate(math.sin(a) * 0.2);
      final glass = Paint()..color = const Color(0xCCFFE066);
      canvas.drawPath(
        Path()
          ..moveTo(-24, -34)
          ..lineTo(24, -34)
          ..lineTo(0, 0)
          ..lineTo(24, 34)
          ..lineTo(-24, 34)
          ..lineTo(0, 0)
          ..close(),
        glass,
      );
      canvas.restore();
    }
    if (game._flash > 0) {
      canvas.drawRect(
        const Rect.fromLTWH(-200, -200, LabLayout.width + 400, LabLayout.height + 400),
        Paint()..color = Color.fromARGB((game._flash * 160).round(), 255, 250, 220),
      );
    }
    if (game._alarm > 0) {
      final a = (math.sin(game._clock * 10) * 0.5 + 0.5) * 90 * math.min(1, game._alarm);
      canvas.drawRect(
        const Rect.fromLTWH(-200, -200, LabLayout.width + 400, LabLayout.height + 400),
        Paint()..color = Color.fromARGB(a.round(), 255, 40, 40),
      );
    }
  }
}
