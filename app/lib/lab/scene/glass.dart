import 'dart:ui';

/// Procedural glass shapes (§12: vector, clipped, filled and tinted).
class GlassShape {
  GlassShape(
    this.size,
    this.outline,
    this.interior,
    this.innerTop,
    this.innerBottom, {
    required this.mouthX,
    required this.mouthWidth,
    this.mouthY = 0,
    this.porcelain = false,
  });

  final Size size;

  /// Outer outline for the glass stroke.
  final Path outline;

  /// Where liquid may be; liquid is clipped to it.
  final Path interior;
  final double innerTop;
  final double innerBottom;
  final double mouthX;
  final double mouthWidth;

  /// Where flames and gas leave; tongs hold their sample at the bottom.
  final double mouthY;

  /// Opaque white porcelain instead of glass (dish, crucible).
  final bool porcelain;

  double get innerHeight => innerBottom - innerTop;

  static GlassShape forEquipment(String id) => switch (id) {
    'eq.flask' => flask(),
    'eq.test_tube' => testTube(),
    'eq.dish' => dish(),
    'eq.crucible' => crucible(),
    'eq.tongs' => tongs(),
    'eq.hofmann' => beaker(),
    _ => beaker(),
  };

  static GlassShape dish() {
    const w = 150.0, h = 46.0;
    final outline = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(10, h, w / 2, h)
      ..quadraticBezierTo(w - 10, h, w, 0);
    final interior = Path()
      ..moveTo(6, 2)
      ..quadraticBezierTo(14, h - 5, w / 2, h - 5)
      ..quadraticBezierTo(w - 14, h - 5, w - 6, 2)
      ..close();
    return GlassShape(
      const Size(w, h),
      outline,
      interior,
      2,
      h - 5,
      mouthX: w / 2,
      mouthWidth: w - 20,
      porcelain: true,
    );
  }

  static GlassShape crucible() {
    const w = 64.0, h = 62.0;
    final outline = Path()
      ..moveTo(0, 0)
      ..lineTo(10, h - 8)
      ..quadraticBezierTo(12, h, 20, h)
      ..lineTo(w - 20, h)
      ..quadraticBezierTo(w - 12, h, w - 10, h - 8)
      ..lineTo(w, 0);
    final interior = Path()
      ..moveTo(5, 2)
      ..lineTo(14, h - 8)
      ..lineTo(w - 14, h - 8)
      ..lineTo(w - 5, 2)
      ..close();
    return GlassShape(
      const Size(w, h),
      outline,
      interior,
      2,
      h - 8,
      mouthX: w / 2,
      mouthWidth: w - 12,
      porcelain: true,
    );
  }

  /// Crucible tongs: two arms from a handle up top, the sample between the
  /// jaws at the bottom.
  static GlassShape tongs() {
    const w = 44.0, h = 190.0;
    final outline = Path()
      ..moveTo(w / 2 - 6, 0)
      ..lineTo(4, h - 30)
      ..lineTo(w / 2 - 4, h - 4)
      ..moveTo(w / 2 + 6, 0)
      ..lineTo(w - 4, h - 30)
      ..lineTo(w / 2 + 4, h - 4);
    final interior = Path()..addRect(const Rect.fromLTRB(8, h - 26, w - 8, h - 6));
    return GlassShape(
      const Size(w, h),
      outline,
      interior,
      h - 26,
      h - 6,
      mouthX: w / 2,
      mouthWidth: 20,
      mouthY: h - 12,
    );
  }

  static GlassShape beaker() {
    const w = 150.0, h = 180.0;
    final outline = Path()
      ..moveTo(0, 0)
      ..lineTo(8, 6)
      ..lineTo(8, h - 14)
      ..quadraticBezierTo(8, h, 22, h)
      ..lineTo(w - 22, h)
      ..quadraticBezierTo(w - 8, h, w - 8, h - 14)
      ..lineTo(w - 8, 0);
    final interior = Path()
      ..addRRect(RRect.fromLTRBR(12, 4, w - 12, h - 4, const Radius.circular(12)));
    return GlassShape(
      const Size(w, h),
      outline,
      interior,
      10,
      h - 4,
      mouthX: w / 2,
      mouthWidth: w - 16,
    );
  }

  static GlassShape flask() {
    const w = 170.0, h = 200.0;
    final outline = Path()
      ..moveTo(w / 2 - 28, 0)
      ..lineTo(w / 2 - 22, 4)
      ..lineTo(w / 2 - 22, 60)
      ..lineTo(6, h - 18)
      ..quadraticBezierTo(2, h, 22, h)
      ..lineTo(w - 22, h)
      ..quadraticBezierTo(w - 2, h, w - 6, h - 18)
      ..lineTo(w / 2 + 22, 60)
      ..lineTo(w / 2 + 22, 4)
      ..lineTo(w / 2 + 28, 0);
    final interior = Path()
      ..moveTo(w / 2 - 18, 2)
      ..lineTo(w / 2 - 18, 62)
      ..lineTo(11, h - 18)
      ..quadraticBezierTo(8, h - 4, 24, h - 4)
      ..lineTo(w - 24, h - 4)
      ..quadraticBezierTo(w - 8, h - 4, w - 11, h - 18)
      ..lineTo(w / 2 + 18, 62)
      ..lineTo(w / 2 + 18, 2)
      ..close();
    return GlassShape(const Size(w, h), outline, interior, 8, h - 4, mouthX: w / 2, mouthWidth: 40);
  }

  static GlassShape testTube() {
    const w = 46.0, h = 190.0;
    final outline = Path()
      ..moveTo(0, 0)
      ..lineTo(4, 4)
      ..lineTo(4, h - 21)
      ..arcToPoint(const Offset(w - 4, h - 21), radius: const Radius.circular(19), clockwise: false)
      ..lineTo(w - 4, 4)
      ..lineTo(w, 0);
    final interior = Path()
      ..moveTo(8, 2)
      ..lineTo(8, h - 21)
      ..arcToPoint(const Offset(w - 8, h - 21), radius: const Radius.circular(15), clockwise: false)
      ..lineTo(w - 8, 2)
      ..close();
    return GlassShape(const Size(w, h), outline, interior, 8, h - 6, mouthX: w / 2, mouthWidth: 34);
  }
}

/// Parses #RRGGBB or #RRGGBBAA.
Color hexColor(String hex, {double alpha = 1}) {
  final v = int.parse(hex.substring(1, 7), radix: 16);
  final a = hex.length == 9 ? int.parse(hex.substring(7, 9), radix: 16) / 255 : alpha;
  return Color(v | 0xFF000000).withValues(alpha: a);
}
