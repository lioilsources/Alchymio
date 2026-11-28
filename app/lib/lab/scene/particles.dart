import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

enum ParticleKind { bubble, cloud, spark, fall, steam, splash }

class Particle {
  Particle(
    this.kind,
    this.x,
    this.y,
    this.vx,
    this.vy,
    this.life,
    this.radius,
    this.color, {
    this.limitY,
  });
  final ParticleKind kind;
  double x, y, vx, vy;
  double age = 0;
  final double life;
  double radius;
  final Color color;

  /// Bubbles pop at this y (liquid surface); falling grains stop here.
  final double? limitY;
}

/// One shared particle system for the table, capped at 1500 (§6.5).
class ParticleLayer extends Component {
  static const cap = 1500;
  final List<Particle> particles = [];
  final math.Random rnd = math.Random(7);

  void add_(Particle p) {
    if (particles.length >= cap) return;
    particles.add(p);
  }

  double r(double a, double b) => a + rnd.nextDouble() * (b - a);

  @override
  void update(double dt) {
    for (final p in particles) {
      p.age += dt;
      switch (p.kind) {
        case ParticleKind.bubble:
          p.x += p.vx * dt + math.sin(p.age * 14 + p.radius) * 0.4;
          p.y += p.vy * dt;
          if (p.limitY != null && p.y < p.limitY!) p.age = p.life;
        case ParticleKind.cloud || ParticleKind.steam:
          p.x += p.vx * dt;
          p.y += p.vy * dt;
          p.radius += dt * (p.kind == ParticleKind.cloud ? 22 : 12);
        case ParticleKind.spark || ParticleKind.splash:
          p.vy += 900 * dt;
          p.x += p.vx * dt;
          p.y += p.vy * dt;
        case ParticleKind.fall:
          if (p.limitY == null || p.y < p.limitY!) {
            p.y += p.vy * dt;
            p.x += math.sin(p.age * 5 + p.radius) * 0.2;
          }
      }
    }
    particles.removeWhere((p) => p.age >= p.life);
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint();
    for (final p in particles) {
      final t = p.age / p.life;
      switch (p.kind) {
        case ParticleKind.bubble:
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xCCFFFFFF);
          canvas.drawCircle(Offset(p.x, p.y), p.radius, paint);
          paint.style = PaintingStyle.fill;
        case ParticleKind.cloud || ParticleKind.steam:
          paint.color = p.color.withValues(alpha: p.color.a * (1 - t));
          canvas.drawCircle(Offset(p.x, p.y), p.radius, paint);
        case ParticleKind.spark:
          paint.color = p.color.withValues(alpha: 1 - t);
          canvas.drawCircle(Offset(p.x, p.y), p.radius * (1 - t * 0.5), paint);
        case ParticleKind.fall || ParticleKind.splash:
          paint.color = p.color.withValues(alpha: p.color.a * (t > 0.85 ? (1 - t) / 0.15 : 1));
          canvas.drawCircle(Offset(p.x, p.y), p.radius, paint);
      }
    }
  }
}
