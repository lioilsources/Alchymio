import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One bottle template + content colour + label (§12: no per-substance art).
class BottlePainter extends CustomPainter {
  BottlePainter(this.content, {this.selected = false, this.solid = false});
  final Color content;
  final bool selected;
  final bool solid;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = RRect.fromLTRBR(w * 0.12, h * 0.3, w * 0.88, h * 0.98, Radius.circular(w * 0.18));
    final neck = Rect.fromLTRB(w * 0.36, h * 0.12, w * 0.64, h * 0.32);
    if (selected) {
      canvas.drawRRect(body.inflate(6), Paint()..color = const Color(0xFFFFE066));
    }
    final glass = Paint()..color = const Color(0x55DDEEFF);
    canvas.drawRRect(body, glass);
    canvas.drawRect(neck, glass);
    canvas.save();
    canvas.clipRRect(body);
    final top = solid ? h * 0.62 : h * 0.45;
    canvas.drawRect(Rect.fromLTRB(0, top, w, h), Paint()..color = content);
    if (solid) {
      final grain = Paint()..color = Colors.black.withValues(alpha: 0.12);
      final r = math.Random(content.toARGB32());
      for (var i = 0; i < 14; i++) {
        canvas.drawCircle(
          Offset(w * (0.2 + r.nextDouble() * 0.6), top + r.nextDouble() * (h - top)),
          1.6,
          grain,
        );
      }
    }
    canvas.restore();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xCCFFFFFF);
    canvas.drawRRect(body, stroke);
    canvas.drawRect(neck, stroke);
    canvas.drawRRect(
      RRect.fromLTRBR(w * 0.32, h * 0.02, w * 0.68, h * 0.14, const Radius.circular(3)),
      Paint()..color = const Color(0xFF6D4C41),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.18, h * 0.66, w * 0.82, h * 0.84),
      Paint()..color = const Color(0xEEFFFFFF),
    );
  }

  @override
  bool shouldRepaint(BottlePainter old) =>
      old.content != content || old.selected != selected || old.solid != solid;
}

/// Simplified GHS pictogram: red diamond with a black symbol (§6.8).
class GhsPainter extends CustomPainter {
  GhsPainter(this.code);
  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final d = Path()
      ..moveTo(c.dx, c.dy - s / 2)
      ..lineTo(c.dx + s / 2, c.dy)
      ..lineTo(c.dx, c.dy + s / 2)
      ..lineTo(c.dx - s / 2, c.dy)
      ..close();
    canvas.drawPath(d, Paint()..color = Colors.white);
    canvas.drawPath(
      d,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.09
        ..color = const Color(0xFFE53935),
    );
    final ink = Paint()..color = Colors.black;
    final u = s / 10;
    switch (code) {
      case 'GHS02' || 'GHS03':
        final f = Path()
          ..moveTo(c.dx - u * 1.6, c.dy + u * 1.6)
          ..quadraticBezierTo(c.dx - u * 2, c.dy - u, c.dx, c.dy - u * 2.6)
          ..quadraticBezierTo(c.dx + u * 2, c.dy - u, c.dx + u * 1.6, c.dy + u * 1.6)
          ..close();
        canvas.drawPath(f, ink);
        if (code == 'GHS03') {
          canvas.drawCircle(
            c + Offset(0, u * 2),
            u * 1.2,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.6,
          );
        }
      case 'GHS04':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: u * 2, height: u * 4.4),
            Radius.circular(u),
          ),
          ink,
        );
      case 'GHS05':
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(-u, 0), width: u * 1.2, height: u * 3),
          ink,
        );
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(u * 1.2, u * 1.4), width: u * 2.6, height: u * 0.9),
          ink,
        );
        canvas.drawCircle(c + Offset(-u, u * 2.1), u * 0.5, ink);
      case 'GHS06':
        canvas.drawCircle(c + Offset(0, -u * 0.6), u * 1.7, ink);
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(0, u * 1.4), width: u * 1.8, height: u * 1.2),
          ink,
        );
        final w = Paint()..color = Colors.white;
        canvas.drawCircle(c + Offset(-u * 0.7, -u * 0.7), u * 0.45, w);
        canvas.drawCircle(c + Offset(u * 0.7, -u * 0.7), u * 0.45, w);
      case 'GHS07':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, -u * 0.6), width: u * 0.9, height: u * 3),
            Radius.circular(u * 0.4),
          ),
          ink,
        );
        canvas.drawCircle(c + Offset(0, u * 1.9), u * 0.55, ink);
      case 'GHS08':
        canvas.drawCircle(c + Offset(0, -u * 1.8), u * 0.8, ink);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, u * 0.6), width: u * 2.6, height: u * 3),
            Radius.circular(u * 0.6),
          ),
          ink,
        );
        canvas.drawCircle(c + Offset(0, u * 0.5), u * 0.6, Paint()..color = Colors.white);
      case 'GHS09':
        canvas.drawLine(
          c + Offset(-u * 1.8, u * 1.8),
          c + Offset(u * 1.8, u * 1.8),
          ink..strokeWidth = u * 0.5,
        );
        canvas.drawCircle(c + Offset(-u * 0.6, -u * 0.4), u * 1.3, ink);
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(-u * 0.6, u * 1.1), width: u * 0.5, height: u * 1.4),
          ink,
        );
      default:
        final star = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? u * 2.6 : u * 1.1;
          final a = i * math.pi / 8;
          final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(star..close(), ink);
    }
  }

  @override
  bool shouldRepaint(GhsPainter old) => old.code != code;
}

/// Picture for a prediction option, readable without text (§3 level 0).
class FxIconPainter extends CustomPainter {
  FxIconPainter(this.id);
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final u = s / 10;
    // Every icon sits in a small beaker.
    final beaker = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c + Offset(0, u * 1.5), width: u * 5, height: u * 5),
      Radius.circular(u),
    );
    Color liquid = const Color(0xFFBFE3FF);
    switch (id) {
      case 'fx.blue':
        liquid = const Color(0xFF1B1F4A);
      case 'fx.red':
        liquid = const Color(0xFFD7263D);
      case 'fx.pink':
        liquid = const Color(0xFFD6338A);
      case 'fx.color':
        liquid = const Color(0xFF8E44AD);
      case 'fx.copper':
        liquid = const Color(0xFF7FB3E0);
    }
    canvas.save();
    canvas.clipRRect(beaker);
    canvas.drawRect(
      Rect.fromLTRB(0, c.dy + u * 0.5, size.width, size.height),
      Paint()..color = liquid,
    );
    canvas.restore();
    canvas.drawRRect(
      beaker,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.35
        ..color = Colors.white,
    );
    final white = Paint()..color = Colors.white;
    switch (id) {
      case 'fx.foam':
        for (var i = -2; i <= 2; i++) {
          canvas.drawCircle(
            c + Offset(i * u * 1.1, -u * 1.6 - (2 - i.abs()) * u * 0.7),
            u * 1.2,
            white,
          );
        }
      case 'fx.bubbles':
        for (final o in [
          const Offset(-1, 2),
          const Offset(0.8, 1),
          const Offset(-0.4, -0.5),
          const Offset(1, -1.8),
        ]) {
          canvas.drawCircle(
            c + o * u,
            u * 0.5,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.25
              ..color = Colors.white,
          );
        }
      case 'fx.colors':
        final cols = [Colors.red, Colors.purple, Colors.teal, Colors.green];
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(
            c + Offset((i - 1.5) * u * 1.2, u * 2),
            u * 0.55,
            Paint()..color = cols[i],
          );
        }
      case 'fx.flame' || 'fx.bang':
        final f = Path()
          ..moveTo(c.dx - u * 1.4, c.dy - u)
          ..quadraticBezierTo(c.dx - u * 1.6, c.dy - u * 3, c.dx, c.dy - u * 4.4)
          ..quadraticBezierTo(c.dx + u * 1.6, c.dy - u * 3, c.dx + u * 1.4, c.dy - u)
          ..close();
        canvas.drawPath(f, Paint()..color = const Color(0xFFFF9A00));
        if (id == 'fx.bang') {
          final star = Path();
          for (var i = 0; i < 16; i++) {
            final r = i.isEven ? u * 2.6 : u * 1.2;
            final a = i * math.pi / 8;
            final p = c + Offset(0, -u * 2.6) + Offset(math.cos(a) * r, math.sin(a) * r);
            i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
          }
          canvas.drawPath(star..close(), Paint()..color = const Color(0xFFFFE066));
        }
      case 'fx.clear':
        canvas.drawCircle(
          c + Offset(u * 1.6, -u * 2.4),
          u * 0.6,
          Paint()..color = const Color(0xFFFFE066),
        );
      case 'fx.copper':
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(0, u * 0.2), width: u * 0.8, height: u * 5),
          Paint()..color = const Color(0xFFB87333),
        );
      case 'fx.boil':
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(c + Offset((i - 1) * u * 1.4, u * 0.8), u * 0.6, white);
        }
        canvas.drawCircle(c + Offset(0, -u * 2.2), u * 1.2, Paint()..color = Colors.white54);
      case 'fx.balloon':
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(0, -u * 2.8), width: u * 3.6, height: u * 4.2),
          Paint()..color = const Color(0xFFFF6F91),
        );
        canvas.drawLine(
          c + Offset(0, -u * 0.7),
          c + Offset(0, u * 0.3),
          Paint()
            ..strokeWidth = u * 0.5
            ..color = const Color(0xFFFF6F91),
        );
      case 'fx.crystals':
        for (final o in [const Offset(-1.4, 2.4), const Offset(0, 2.0), const Offset(1.3, 2.5)]) {
          canvas.save();
          canvas.translate(c.dx + o.dx * u, c.dy + o.dy * u);
          canvas.rotate(0.6);
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: u * 1.2, height: u * 1.2),
            Paint()..color = const Color(0xFFF5F9FF),
          );
          canvas.restore();
        }
        canvas.drawCircle(c + Offset(u * 1.8, -u * 1.4), u * 0.35, white);
      case 'fx.light':
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6;
          canvas.drawLine(
            c + Offset(0, -u * 2) + Offset(math.cos(a), math.sin(a)) * u * 1.4,
            c + Offset(0, -u * 2) + Offset(math.cos(a), math.sin(a)) * u * 3.2,
            Paint()
              ..strokeWidth = u * 0.35
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFFFF8D6),
          );
        }
        canvas.drawCircle(c + Offset(0, -u * 2), u * 1.2, white);
      case 'fx.smoke':
        for (final o in [
          const Offset(-1.2, -2.4),
          const Offset(0.4, -3.2),
          const Offset(1.4, -2.2),
        ]) {
          canvas.drawCircle(c + o * u, u * 1.1, Paint()..color = const Color(0xEEF5F5F5));
        }
      case 'fx.warm':
        // A red thermometer and heat waves above the beaker.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(u * 1.2, -u * 1.2), width: u * 0.9, height: u * 6),
            Radius.circular(u * 0.45),
          ),
          white,
        );
        canvas.drawCircle(
          c + Offset(u * 1.2, u * 1.8),
          u * 0.8,
          Paint()..color = const Color(0xFFD7263D),
        );
        canvas.drawRect(
          Rect.fromLTRB(c.dx + u * 0.95, c.dy - u * 2.8, c.dx + u * 1.45, c.dy + u * 1.8),
          Paint()..color = const Color(0xFFD7263D),
        );
        for (var i = 0; i < 2; i++) {
          final x = c.dx - u * (1.6 - i * 1.3);
          final wave = Path()..moveTo(x, c.dy - u * 1.2);
          for (var k = 0; k < 3; k++) {
            wave.quadraticBezierTo(
              x + (k.isEven ? u * 0.6 : -u * 0.6),
              c.dy - u * (1.8 + k * 1.1),
              x,
              c.dy - u * (2.4 + k * 1.1),
            );
          }
          canvas.drawPath(
            wave,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.3
              ..color = const Color(0xFFFFB199),
          );
        }
      case 'fx.precipitate':
        canvas.drawRect(
          Rect.fromLTRB(c.dx - u * 2.3, c.dy + u * 2.6, c.dx + u * 2.3, c.dy + u * 3.8),
          Paint()..color = const Color(0xFF4FA3E0),
        );
      case 'fx.nothing':
        final tp = TextPainter(
          text: TextSpan(
            text: 'z z',
            style: TextStyle(color: Colors.white, fontSize: u * 2.4, fontWeight: FontWeight.w900),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, c + Offset(-tp.width / 2, -u * 4.4));
    }
  }

  @override
  bool shouldRepaint(FxIconPainter old) => old.id != id;
}

/// The mascot, pracovně Bublík: a round-bottom flask with a face (§17 #12).
class MascotPainter extends CustomPainter {
  MascotPainter(this.t, {this.happy = true});
  final double t;
  final bool happy;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bob = math.sin(t * 2.2) * h * 0.02;
    final c = Offset(w / 2, h * 0.62 + bob);
    final r = w * 0.38;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(c.dx, h * 0.16 + bob), width: w * 0.26, height: h * 0.3),
      Paint()..color = const Color(0x88DDEEFF),
    );
    canvas.drawCircle(c, r, Paint()..color = const Color(0x88DDEEFF));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawRect(
      Rect.fromLTRB(0, c.dy - r * 0.1, w, h),
      Paint()..color = const Color(0xFF4FC3A1),
    );
    canvas.restore();
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
    final eye = Paint()..color = const Color(0xFF263238);
    final blink = (t % 4) < 0.12 ? 0.15 : 1.0;
    for (final dx in [-r * 0.35, r * 0.35]) {
      canvas.drawOval(
        Rect.fromCenter(center: c + Offset(dx, -r * 0.3), width: r * 0.22, height: r * 0.3 * blink),
        eye,
      );
    }
    final mouth = Path()
      ..moveTo(c.dx - r * 0.3, c.dy + r * 0.05)
      ..quadraticBezierTo(
        c.dx,
        c.dy + (happy ? r * 0.35 : -r * 0.05),
        c.dx + r * 0.3,
        c.dy + r * 0.05,
      );
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF263238),
    );
    final b = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white;
    canvas.drawCircle(c + Offset(r * 0.4, r * 0.55 - (t * 20 % 30)), 3, b);
    canvas.drawCircle(c + Offset(-r * 0.3, r * 0.6 - ((t * 20 + 15) % 30)), 2, b);
  }

  @override
  bool shouldRepaint(MascotPainter old) => true;
}
