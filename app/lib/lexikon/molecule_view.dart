import 'dart:math' as math;

import 'package:chem_content/chem_content.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../lab/widgets/bits.dart';

/// Atom colours as chemists draw them (CPK); unknown elements are pink.
const atomColors = {
  'H': Color(0xFFF5F5F5),
  'C': Color(0xFF424242),
  'N': Color(0xFF3F6FE0),
  'O': Color(0xFFE53935),
  'S': Color(0xFFFDD835),
  'Cl': Color(0xFF43A047),
  'I': Color(0xFF7B1FA2),
  'Na': Color(0xFFAB47BC),
  'K': Color(0xFF8E24AA),
  'Ca': Color(0xFF2E7D32),
  'Mg': Color(0xFF558B2F),
  'Al': Color(0xFFB0A4A4),
  'Fe': Color(0xFFEF6C00),
  'Cu': Color(0xFFC46A2E),
  'Zn': Color(0xFF78909C),
  'Ag': Color(0xFFBDBDBD),
  'Pb': Color(0xFF455A64),
  'Si': Color(0xFFD7B98E),
  'Mn': Color(0xFF9E9E9E),
  'V': Color(0xFF90A4AE),
  'Ni': Color(0xFF66BB6A),
  'Pt': Color(0xFFE0E0E0),
};

Color atomColor(String el) => atomColors[el] ?? const Color(0xFFFF80AB);

/// The molecule viewer (§14 M6): the 2D drawing from PubChem, atoms as
/// coloured balls and bonds as sticks. Pinch to zoom; a tap on an atom
/// names its element. Salts are separate ions with their charges.
class MoleculeView extends StatefulWidget {
  const MoleculeView({
    super.key,
    required this.content,
    required this.molecule,
    this.symbols = true,
  });
  final ChemContent content;
  final Molecule molecule;

  /// Letters on the balls (from notation level 1 up).
  final bool symbols;

  @override
  State<MoleculeView> createState() => _MoleculeViewState();
}

class _MoleculeViewState extends State<MoleculeView> {
  int? _picked;

  String _name(BuildContext context, String el) {
    final e = widget.content.elements[el];
    return e == null ? '' : tr(context, e.names);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = widget.molecule;
    final counts = m.composition;
    final picked = _picked == null ? null : m.atoms[_picked!];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 280,
          decoration: BoxDecoration(
            color: const Color(0xFF1C262B),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = Size(box.maxWidth, box.maxHeight);
              final layout = MoleculeLayout(m, size);
              return InteractiveViewer(
                maxScale: 6,
                child: GestureDetector(
                  onTapUp: (d) => setState(() => _picked = layout.hit(d.localPosition)),
                  child: CustomPaint(
                    size: size,
                    painter: MoleculePainter(layout, symbols: widget.symbols, picked: _picked),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          picked == null ? l.moleculeTap : '${picked.element}  ${_name(context, picked.element)}',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            for (final e in counts.entries)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(radius: 9, backgroundColor: atomColor(e.key)),
                  const SizedBox(width: 4),
                  Text(
                    '${e.key} × ${e.value}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Where every atom lands on screen: the drawing fitted into [size].
class MoleculeLayout {
  MoleculeLayout(this.molecule, Size size) {
    final atoms = molecule.atoms;
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final a in atoms) {
      minX = math.min(minX, a.x);
      maxX = math.max(maxX, a.x);
      minY = math.min(minY, a.y);
      maxY = math.max(maxY, a.y);
    }
    final w = math.max(maxX - minX, 1.0), h = math.max(maxY - minY, 1.0);
    // At most 70 px per bond: small molecules stay small and round.
    unit = math.min(70, math.min((size.width - 60) / w, (size.height - 60) / h));
    final ox = size.width / 2 - (minX + maxX) / 2 * unit;
    final oy = size.height / 2 + (minY + maxY) / 2 * unit;
    // PubChem's y grows upwards, the screen's downwards.
    points = [for (final a in atoms) Offset(ox + a.x * unit, oy - a.y * unit)];
  }

  final Molecule molecule;
  late final double unit;
  late final List<Offset> points;

  double radius(String el) => unit * (el == 'H' ? 0.22 : 0.32);

  /// The atom under [p], or null.
  int? hit(Offset p) {
    for (var i = 0; i < points.length; i++) {
      final r = math.max(radius(molecule.atoms[i].element), 14);
      if ((points[i] - p).distance <= r) return i;
    }
    return null;
  }
}

class MoleculePainter extends CustomPainter {
  MoleculePainter(this.layout, {this.symbols = true, this.picked});
  final MoleculeLayout layout;
  final bool symbols;
  final int? picked;

  @override
  void paint(Canvas canvas, Size size) {
    final m = layout.molecule;
    final pts = layout.points;
    final stick = Paint()
      ..color = const Color(0xFFB0BEC5)
      ..strokeWidth = math.max(2, layout.unit * 0.07)
      ..strokeCap = StrokeCap.round;
    for (final b in m.bonds) {
      final a = pts[b.a], c = pts[b.b];
      final d = c - a;
      final n = d.distance == 0 ? Offset.zero : Offset(-d.dy, d.dx) / d.distance;
      final gap = layout.unit * 0.12;
      for (var k = 0; k < b.order; k++) {
        final off = n * gap * (k - (b.order - 1) / 2);
        canvas.drawLine(a + off, c + off, stick);
      }
    }
    final many = m.atoms.length > 40;
    for (var i = 0; i < m.atoms.length; i++) {
      final a = m.atoms[i];
      final r = layout.radius(a.element);
      final col = atomColor(a.element);
      canvas.drawCircle(
        pts[i],
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [Color.lerp(col, Colors.white, 0.45)!, col],
          ).createShader(Rect.fromCircle(center: pts[i], radius: r)),
      );
      if (i == picked) {
        canvas.drawCircle(
          pts[i],
          r + 3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFFFFE066),
        );
      }
      // Letters on everything but the crowd of C and H in big molecules.
      final label = symbols && !(many && (a.element == 'C' || a.element == 'H'));
      final charge = a.charge == 0
          ? ''
          : '${a.charge.abs() > 1 ? a.charge.abs() : ''}${a.charge > 0 ? '+' : '−'}';
      if (label || charge.isNotEmpty) {
        final dark = col.computeLuminance() > 0.5;
        final tp = TextPainter(
          text: TextSpan(
            text: label ? a.element : '',
            style: TextStyle(
              color: dark ? Colors.black87 : Colors.white,
              fontSize: math.max(10, r * 0.9),
              fontWeight: FontWeight.w800,
            ),
            children: [
              if (charge.isNotEmpty)
                TextSpan(
                  text: charge,
                  style: TextStyle(
                    fontSize: math.max(9, r * 0.6),
                    color: dark ? Colors.black87 : Colors.white,
                  ),
                ),
            ],
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pts[i] - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(MoleculePainter old) => old.picked != picked || old.layout != layout;
}
