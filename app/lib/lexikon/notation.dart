import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart' hide Material;

/// One substance in an equation as the notation levels see it (§3).
class EqTerm {
  const EqTerm(this.id, this.coef);
  final String id;
  final int coef;
}

/// Left and right side of [r]; `reverse` swaps them.
(List<EqTerm>, List<EqTerm>) eqSides(Reaction r, {bool reverse = false}) {
  List<EqTerm> side(List<Term> t) => [for (final x in t) EqTerm(x.id, x.coef)];
  final l = side(r.equation.left), rr = side(r.equation.right);
  return reverse ? (rr, l) : (l, rr);
}

/// Splits `rx.id:reverse` into the reaction and its direction.
(Reaction?, bool) reactionOf(ChemContent c, String key) {
  final parts = key.split(':');
  return (c.reactions[parts.first], parts.length > 1 && parts[1] == 'reverse');
}

String _pick(L10n t, String lang) => t[lang] ?? t['en'] ?? t.values.first;

/// Word for a substance at level 1: its everyday name.
String wordFor(ChemContent c, String id, String lang) {
  final s = c.substances[id];
  if (s != null) return _pick(s.names, lang);
  final m = c.materials[id];
  if (m != null) return _pick(m.names, lang);
  return id;
}

/// Formula at levels 2–3; materials (air, sea water) have none and keep a word.
String formulaFor(ChemContent c, String id, [String lang = 'en']) =>
    c.substances[id]?.formula.pretty ?? wordFor(c, id, lang);

/// Number written before a term at level 3 (`2`, `0.5` stays `0.5`).
String _coef(num n) => n == n.roundToDouble() ? '${n.round()}' : '$n';

/// The equation as text at notation level 1–3 (level 0 is pictures only):
/// 1 = words, 2 = formulas without numbers, 3 = balanced with coefficients.
String equationText(ChemContent c, Reaction r, int level, String lang, {bool reverse = false}) {
  final (left, right) = eqSides(r, reverse: reverse);
  return sidesText(c, left, right, level, lang);
}

/// Like [equationText] for any two sides (Factory recipes, processes).
String sidesText(ChemContent c, List<EqTerm> left, List<EqTerm> right, int level, String lang) {
  String term(EqTerm t) => switch (level) {
    <= 1 => wordFor(c, t.id, lang),
    2 => formulaFor(c, t.id, lang),
    _ => t.coef == 1 ? formulaFor(c, t.id, lang) : '${_coef(t.coef)} ${formulaFor(c, t.id, lang)}',
  };
  return '${left.map(term).join(' + ')} → ${right.map(term).join(' + ')}';
}

/// Molar masses for level 3, e.g. `H₂ 2,02 · O₂ 32,00 g/mol`.
String molarMassLine(ChemContent c, Reaction r, String lang, {bool reverse = false}) {
  final (left, right) = eqSides(r, reverse: reverse);
  return sidesMolarMassLine(c, left, right, lang);
}

String sidesMolarMassLine(ChemContent c, List<EqTerm> left, List<EqTerm> right, String lang) {
  final seen = <String>{};
  final parts = <String>[];
  for (final t in [...left, ...right]) {
    final s = c.substances[t.id];
    if (s == null || !seen.add(t.id)) continue;
    final m = s.formula.molarMass.toStringAsFixed(2);
    parts.add('${s.formula.pretty} ${lang == 'cs' ? m.replaceAll('.', ',') : m}');
  }
  return '${parts.join(' · ')} g/mol';
}

enum ElementState { none, compound, pure }

/// How far the player got with one element (§7.4): half lit once met in a
/// compound, fully lit once met pure.
ElementState elementState(ChemContent c, Set<String> seen, String symbol) {
  var state = ElementState.none;
  for (final id in seen) {
    final s = c.substances[id];
    if (s == null) continue;
    final comp = s.formula.composition;
    if (!comp.containsKey(symbol)) continue;
    if (comp.length == 1) return ElementState.pure;
    state = ElementState.compound;
  }
  return state;
}

/// Substances already met that contain [symbol] (element card list).
List<String> substancesWith(ChemContent c, Set<String> seen, String symbol) => [
  for (final id in seen)
    if (c.substances[id]?.formula.composition.containsKey(symbol) ?? false) id,
]..sort();

/// Cards the player can open right now. Equipment of M1–M2 is in the drawer
/// from the start; substance cards open once the substance was in a vessel.
bool cardUnlocked(ChemContent c, Set<String> cards, Set<String> seen, Card k) => switch (k.type) {
  'equipment' => true,
  'substance' => seen.contains(k.subject),
  _ => cards.contains(k.id),
};

/// Position of an element in the 18-column table; lanthanides and actinides
/// get rows 8 and 9 (0-based).
(int, int) tablePosition(int z) {
  if (z == 1) return (0, 0);
  if (z == 2) return (0, 17);
  int col(int i, int start) => i - start;
  if (z <= 10) return (1, z <= 4 ? col(z, 3) : col(z, 5) + 12);
  if (z <= 18) return (2, z <= 12 ? col(z, 11) : col(z, 13) + 12);
  if (z <= 36) return (3, z - 19);
  if (z <= 54) return (4, z - 37);
  if (z <= 56) return (5, z - 55);
  if (z <= 71) return (8, z - 57 + 2);
  if (z <= 86) return (5, z - 72 + 3);
  if (z <= 88) return (6, z - 87);
  if (z <= 103) return (9, z - 89 + 2);
  return (6, z - 104 + 3);
}
