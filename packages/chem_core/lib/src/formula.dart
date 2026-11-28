import 'elements.dart';

/// Thrown when a formula or equation string cannot be parsed.
class ChemParseException implements Exception {
  ChemParseException(this.message, this.input);
  final String message;
  final String input;
  @override
  String toString() => 'ChemParseException: $message in "$input"';
}

/// Element counts, e.g. {H: 2, O: 1}.
typedef Composition = Map<String, int>;

/// A parsed chemical formula. Supports groups in parentheses and hydrates
/// written with a dot (`CuSO4.5H2O`, `Na2O.CaO.6SiO2`).
class Formula {
  Formula._(this.text, this.parts, this.composition);

  /// The formula as written in the data.
  final String text;

  /// Dot-separated parts with their leading multiplier, e.g.
  /// `CuSO4.5H2O` → [(1, {Cu:1,S:1,O:4}), (5, {H:2,O:1})].
  final List<(int, Composition)> parts;

  /// Total element counts.
  final Composition composition;

  static Formula parse(String text) {
    if (text.isEmpty) throw ChemParseException('empty formula', text);
    final parts = <(int, Composition)>[];
    final total = <String, int>{};
    for (final raw in text.split('.')) {
      if (raw.isEmpty) throw ChemParseException('empty hydrate part', text);
      var i = 0;
      var mult = 0;
      while (i < raw.length && _isDigit(raw.codeUnitAt(i))) {
        mult = mult * 10 + raw.codeUnitAt(i) - 48;
        i++;
      }
      if (i == 0) mult = 1;
      if (mult == 0) throw ChemParseException('zero multiplier', text);
      final p = _Parser(raw, i, text);
      final comp = p.parseSequence(closing: false);
      if (p.pos != raw.length) {
        throw ChemParseException('unexpected "${raw[p.pos]}"', text);
      }
      if (comp.isEmpty) throw ChemParseException('no elements', text);
      parts.add((mult, comp));
      comp.forEach((el, n) => total[el] = (total[el] ?? 0) + n * mult);
    }
    return Formula._(text, parts, total);
  }

  /// Molar mass in g/mol, always computed, never stored (§11 point 1).
  double get molarMass =>
      composition.entries.fold(0.0, (sum, e) => sum + elements[e.key]!.mass * e.value);

  /// Composition without hydrate water parts (`CuSO4.5H2O` → CuSO4).
  Composition get anhydrous {
    final out = <String, int>{};
    for (var i = 0; i < parts.length; i++) {
      final (mult, comp) = parts[i];
      final isWater = comp.length == 2 && comp['H'] == 2 && comp['O'] == 1;
      if (i > 0 && isWater) continue;
      comp.forEach((el, n) => out[el] = (out[el] ?? 0) + n * mult);
    }
    return out;
  }

  /// Formula with Unicode subscripts and a middle dot, e.g. `CuSO₄·5H₂O`.
  String get pretty {
    final b = StringBuffer();
    var atPartStart = true;
    for (final ch in text.split('')) {
      if (ch == '.') {
        b.write('·');
        atPartStart = true;
        continue;
      }
      final c = ch.codeUnitAt(0);
      if (_isDigit(c) && !atPartStart) {
        b.writeCharCode(0x2080 + c - 48);
      } else {
        b.write(ch);
        if (!_isDigit(c)) atPartStart = false;
      }
    }
    return b.toString();
  }

  /// Id derived from a formula (§8.2): lower case, brackets and dots → `_`.
  static String idFor(String formula) {
    final s = formula.toLowerCase().replaceAll(RegExp(r'[().]'), '_');
    return s.replaceAll(RegExp(r'_+'), '_').replaceAll(RegExp(r'^_|_$'), '');
  }

  /// Hill-notation key for comparing compositions (C, H first, then A–Z).
  static String hillKey(Composition c) {
    final keys = c.keys.toList();
    final hasC = keys.contains('C');
    keys.sort((a, b) {
      int rank(String s) => hasC
          ? (s == 'C'
                ? 0
                : s == 'H'
                ? 1
                : 2)
          : 2;
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.compareTo(b);
    });
    return keys.map((k) => c[k] == 1 ? k : '$k${c[k]}').join();
  }
}

bool _isDigit(int c) => c >= 48 && c <= 57;
bool _isUpper(int c) => c >= 65 && c <= 90;
bool _isLower(int c) => c >= 97 && c <= 122;

class _Parser {
  _Parser(this.s, this.pos, this.whole);
  final String s;
  final String whole;
  int pos;

  Composition parseSequence({required bool closing}) {
    final out = <String, int>{};
    while (pos < s.length) {
      final c = s.codeUnitAt(pos);
      if (c == 41 /* ) */ ) {
        if (!closing) throw ChemParseException('unmatched ")"', whole);
        return out;
      }
      Composition group;
      if (c == 40 /* ( */ ) {
        pos++;
        group = parseSequence(closing: true);
        if (pos >= s.length || s.codeUnitAt(pos) != 41) {
          throw ChemParseException('missing ")"', whole);
        }
        pos++;
        if (group.isEmpty) throw ChemParseException('empty group', whole);
      } else if (_isUpper(c)) {
        var sym = s[pos++];
        if (pos < s.length && _isLower(s.codeUnitAt(pos))) sym += s[pos++];
        if (!elements.containsKey(sym)) {
          throw ChemParseException('unknown element "$sym"', whole);
        }
        group = {sym: 1};
      } else {
        throw ChemParseException('unexpected "${s[pos]}"', whole);
      }
      final n = _count();
      group.forEach((el, k) => out[el] = (out[el] ?? 0) + k * n);
    }
    if (closing) throw ChemParseException('missing ")"', whole);
    return out;
  }

  int _count() {
    var n = 0;
    final start = pos;
    while (pos < s.length && _isDigit(s.codeUnitAt(pos))) {
      n = n * 10 + s.codeUnitAt(pos) - 48;
      pos++;
    }
    if (pos == start) return 1;
    if (n == 0) throw ChemParseException('zero count', whole);
    return n;
  }
}

/// An ion such as `SO4^2-`, `Na+`, `Ca^2+`.
class Ion {
  Ion._(this.text, this.formula, this.charge);
  final String text;
  final Formula formula;
  final int charge;

  static Ion parse(String text) {
    final m = RegExp(r'^(.+?)(?:\^(\d+))?([+-])$').firstMatch(text);
    if (m == null) throw ChemParseException('ion needs a charge', text);
    final mag = m.group(2) == null ? 1 : int.parse(m.group(2)!);
    final sign = m.group(3) == '+' ? 1 : -1;
    return Ion._(text, Formula.parse(m.group(1)!), sign * mag);
  }
}
