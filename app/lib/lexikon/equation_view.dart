import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart' hide Material;
import 'package:flutter/material.dart' hide Card;

import '../lab/scene/glass.dart';
import 'notation.dart';

/// Colour of a substance or material for pictures.
Color matterColor(ChemContent c, String id) {
  final hex =
      c.substances[id]?.aqColor ??
      c.substances[id]?.color ??
      c.materials[id]?.aqColor ??
      c.materials[id]?.color;
  if (hex == null) return Colors.white54;
  final col = hexColor(hex);
  return col.a < 0.15 ? const Color(0xFFBFE3FF) : col.withValues(alpha: 1);
}

/// A small round picture of a substance: gas as a cloud ring, solid as a
/// square, liquid as a drop-like circle (level 0 needs no reading).
class MatterDot extends StatelessWidget {
  const MatterDot(this.content, this.id, {super.key, this.size = 26});
  final ChemContent content;
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = content.substances[id];
    final state = s?.state ?? content.materials[id]?.state;
    final color = matterColor(content, id);
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: state == MatterState.g ? Colors.transparent : color,
        border: Border.all(color: state == MatterState.g ? color : Colors.white70, width: 3),
        borderRadius: BorderRadius.circular(state == MatterState.s ? size * 0.2 : size / 2),
      ),
    );
  }
}

/// An equation drawn at notation level 0–3 (§3).
class EquationView extends StatelessWidget {
  const EquationView({
    super.key,
    required this.content,
    required Reaction this.reaction,
    required this.level,
    this.reverse = false,
    this.color = Colors.white,
    this.fontSize = 20,
  }) : sides = null;

  /// Any two sides: Factory recipes and processes.
  const EquationView.sides({
    super.key,
    required this.content,
    required (List<EqTerm>, List<EqTerm>) this.sides,
    required this.level,
    this.color = Colors.white,
    this.fontSize = 20,
  }) : reaction = null,
       reverse = false;

  final ChemContent content;
  final Reaction? reaction;
  final (List<EqTerm>, List<EqTerm>)? sides;
  final int level;
  final bool reverse;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final style = TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.w700);
    final (left, right) = sides ?? eqSides(reaction!, reverse: reverse);
    if (level == 0 || level == 2) {
      Widget term(EqTerm t) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (level == 0)
            MatterDot(content, t.id)
          else
            Text(formulaFor(content, t.id, lang), style: style),
          if (level == 2)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (var i = 0; i < t.coef; i++) MatterDot(content, t.id, size: 10)],
            ),
        ],
      );
      final op = TextStyle(color: color, fontSize: fontSize + 4, fontWeight: FontWeight.w900);
      List<Widget> side(List<EqTerm> s) => [
        for (var i = 0; i < s.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text('+', style: op),
            ),
          term(s[i]),
        ],
      ];
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ...side(left),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text('→', style: op),
          ),
          ...side(right),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(sidesText(content, left, right, level, lang), style: style),
        if (level >= 3)
          Text(
            sidesMolarMassLine(content, left, right, lang),
            style: TextStyle(color: color.withValues(alpha: 0.75), fontSize: fontSize * 0.6),
          ),
      ],
    );
  }
}
