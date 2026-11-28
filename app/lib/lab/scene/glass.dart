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

  double get innerHeight => innerBottom - innerTop;

  static GlassShape forEquipment(String id) => switch (id) {
    'eq.flask' => flask(),
    'eq.test_tube' => testTube(),
    _ => beaker(),
  };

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
