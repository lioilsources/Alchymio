import 'formula.dart';

/// One side term of an equation: coefficient and substance id.
class Term {
  const Term(this.coef, this.id);
  final int coef;
  final String id;
  @override
  String toString() => coef == 1 ? id : '$coef $id';
}

/// An equation written once in the data as a string of substance ids,
/// e.g. `zn + 2 hcl -> zncl2 + h2` (§10).
class Equation {
  Equation(this.text, this.left, this.right);
  final String text;
  final List<Term> left;
  final List<Term> right;

  static Equation parse(String text) {
    final sides = text.split('->');
    if (sides.length != 2) throw ChemParseException('needs one "->"', text);
    List<Term> side(String s) {
      final terms = <Term>[];
      for (final raw in s.split(' + ')) {
        final t = raw.trim();
        if (t.isEmpty) throw ChemParseException('empty term', text);
        final m = RegExp(r'^(?:(\d+)\s+)?([a-z0-9_]+)$').firstMatch(t);
        if (m == null) throw ChemParseException('bad term "$t"', text);
        final coef = m.group(1) == null ? 1 : int.parse(m.group(1)!);
        if (coef == 0) throw ChemParseException('zero coefficient', text);
        terms.add(Term(coef, m.group(2)!));
      }
      return terms;
    }

    return Equation(text, side(sides[0]), side(sides[1]));
  }

  Iterable<String> get ids => [...left, ...right].map((t) => t.id);

  /// Element difference right − left (empty when balanced).
  /// [formulaOf] resolves a substance id to its formula.
  Map<String, int> imbalance(Formula Function(String id) formulaOf) {
    final diff = <String, int>{};
    void add(List<Term> side, int sign) {
      for (final t in side) {
        formulaOf(
          t.id,
        ).composition.forEach((el, n) => diff[el] = (diff[el] ?? 0) + sign * n * t.coef);
      }
    }

    add(right, 1);
    add(left, -1);
    diff.removeWhere((_, v) => v == 0);
    return diff;
  }
}
