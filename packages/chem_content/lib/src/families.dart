import 'package:chem_core/chem_core.dart';

/// Rule families (§6.4 B): reactions derived from ion tables for any pair
/// of substances, instead of being written one by one.
///
/// M6 adds the burning of organic substances: CxHyOz + O2 → CO2 + H2O.
///
/// M4 brings two families:
/// - neutralisation: acid + hydroxide → salt + water,
/// - carbonate + acid: → salt + CO2 + water.
///
/// A derived reaction exists only if its salt is in the data and the
/// equation balances with small coefficients; otherwise the pair is left
/// out and listed in [FamilyResult.skipped]. Hand-written reactions with the
/// same reactants win (they carry their own effects and cards).
class FamilyResult {
  final List<Reaction> reactions = [];

  /// Reaction id → family name.
  final Map<String, String> familyOf = {};

  /// Pairs the rules could not complete, e.g. `c6h8o7 + naoh: no salt Na+ C6H7O7-`.
  final List<String> skipped = [];
}

/// Family names and the cards their reactions unlock.
const familyCards = {
  'neutralization': 'spell.rodina_neutralizace',
  'carbonate_acid': 'spell.rodina_uhlicitany',
  'precipitation': 'spell.rodina_srazeni',
  'metal_acid': 'spell.rodina_kov_kyselina',
  'displacement': 'spell.rodina_vytesnovani',
  'combustion': 'spell.rodina_horeni',
};

/// Tables the rules read (`families.json`): the reactivity series and the
/// flame colours of metals (§6.4).
class FamilyTables {
  const FamilyTables({
    this.reactivity = const [],
    this.reactsWithWater = const {},
    this.flameColors = const {},
  });

  /// Element symbols, most reactive first; `H` marks hydrogen's place.
  final List<String> reactivity;

  /// Metals that react with water and so are left out of the metal rules.
  final Set<String> reactsWithWater;

  /// Element symbol → flame colour (#RRGGBB).
  final Map<String, String> flameColors;

  factory FamilyTables.fromJson(Map<String, Object?> j) => FamilyTables(
    reactivity: ((j['reactivity'] as List?) ?? const []).cast<String>(),
    reactsWithWater: ((j['reacts_with_water'] as List?) ?? const []).cast<String>().toSet(),
    flameColors: ((j['flame_colors'] as Map?) ?? const {}).cast<String, String>(),
  );

  int rank(String symbol) => reactivity.indexOf(symbol);
}

/// The single element of a cation like `Zn^2+`, or null (NH4+, H+).
String? cationElement(String cation) {
  try {
    final comp = Ion.parse(cation).formula.composition;
    return comp.length == 1 ? comp.keys.single : null;
  } on ChemParseException {
    return null;
  }
}

FamilyResult deriveFamilies(
  Map<String, Substance> substances,
  Iterable<Reaction> manual, [
  FamilyTables tables = const FamilyTables(),
]) {
  final out = FamilyResult();
  final taken = <String>{
    for (final r in manual) (r.equation.left.map((t) => t.id).toList()..sort()).join('+'),
  };

  bool isAcid(Substance s) =>
      s.cls == SubstanceClass.acid &&
      s.aq?.cation == 'H+' &&
      !const {'HCO3-', 'CO3^2-'}.contains(s.aq?.anion);
  bool isHydroxide(Substance s) => s.cls == SubstanceClass.base && s.aq?.anion == 'OH-';
  bool isCarbonate(Substance s) =>
      s.aq != null &&
      const {'CO3^2-', 'HCO3-'}.contains(s.aq!.anion) &&
      s.cls == SubstanceClass.salt;

  final ids = substances.keys.toList()..sort();
  final acids = [
    for (final id in ids)
      if (isAcid(substances[id]!)) substances[id]!,
  ];
  final bases = [
    for (final id in ids)
      if (isHydroxide(substances[id]!)) substances[id]!,
  ];
  final carbs = [
    for (final id in ids)
      if (isCarbonate(substances[id]!)) substances[id]!,
  ];

  /// The salt of [cation] and [anion]: an anhydrous one if there is a choice.
  Substance? saltOf(String cation, String anion) {
    Substance? best;
    for (final id in ids) {
      final s = substances[id]!;
      if (s.cls != SubstanceClass.salt || s.aq?.cation != cation || s.aq?.anion != anion) continue;
      if (best == null || (best.hydrateWater > 0 && s.hydrateWater == 0)) best = s;
    }
    return best;
  }

  Safety safetyOf(List<Substance> xs) {
    var i = 0;
    for (final s in xs) {
      final k = s.safety == Safety.alarm ? Safety.game_only.index : s.safety.index;
      if (k > i) i = k;
    }
    return Safety.values[i];
  }

  void add(
    String family,
    List<Substance> left,
    List<String> right,
    Rate rate,
    double heat, {
    TempLevel temp = TempLevel.room,
  }) {
    final key = (left.map((s) => s.id).toList()..sort()).join('+');
    final pair = left.map((s) => s.id).join(' + ');
    if (taken.contains(key)) return;
    if (!right.every(substances.containsKey)) return; // broken data: the validator reports it
    final eq = _balance([for (final s in left) s.id], right, (id) => substances[id]!.formula);
    if (eq == null) {
      out.skipped.add('$pair: does not balance');
      return;
    }
    final id = 'fam.$family.${left.map((s) => s.id).join('.')}';
    out.reactions.add(
      Reaction(
        id: id,
        equation: eq,
        conditions: Conditions(medium: Medium.aq, temp: temp),
        rate: rate,
        heat: heat,
        safety: safetyOf([...left, for (final r in right) substances[r]!]),
        card: familyCards[family]!,
      ),
    );
    out.familyOf[id] = family;
    taken.add(key);
  }

  for (final a in acids) {
    for (final b in bases) {
      final salt = saltOf(b.aq!.cation, a.aq!.anion);
      if (salt == null) {
        out.skipped.add('${a.id} + ${b.id}: no salt ${b.aq!.cation} ${a.aq!.anion}');
        continue;
      }
      final strong = a.strength == Strength.strong;
      add('neutralization', [a, b], [salt.id, 'h2o'], strong ? Rate.instant : Rate.fast, 6);
    }
  }
  for (final c in carbs) {
    for (final a in acids) {
      final salt = saltOf(c.aq!.cation, a.aq!.anion);
      if (salt == null) {
        out.skipped.add('${c.id} + ${a.id}: no salt ${c.aq!.cation} ${a.aq!.anion}');
        continue;
      }
      final strong = a.strength == Strength.strong;
      add('carbonate_acid', [c, a], [salt.id, 'co2', 'h2o'], strong ? Rate.fast : Rate.medium, 0);
    }
  }

  // Precipitation: two dissolved ionic substances swap partners; it runs
  // when one of the new pairs is insoluble (solubility from the data).
  bool dissolvedIonic(Substance s) =>
      s.aq != null &&
      s.aq!.cation != 'H+' &&
      s.soluble == Solubility.yes &&
      s.hydrateWater == 0 && // in water a crystal hydrate is its anhydrous salt
      (s.cls == SubstanceClass.salt || s.cls == SubstanceClass.base);
  final ionic = [
    for (final id in ids)
      if (dissolvedIonic(substances[id]!)) substances[id]!,
  ];
  for (var i = 0; i < ionic.length; i++) {
    for (var j = i + 1; j < ionic.length; j++) {
      final a = ionic[i], b = ionic[j];
      if (a.aq!.cation == b.aq!.cation || a.aq!.anion == b.aq!.anion) continue;
      final p1 =
          saltOf(a.aq!.cation, b.aq!.anion) ?? _hydroxide(substances, a.aq!.cation, b.aq!.anion);
      final p2 =
          saltOf(b.aq!.cation, a.aq!.anion) ?? _hydroxide(substances, b.aq!.cation, a.aq!.anion);
      if (p1 == null || p2 == null) {
        final insoluble = [p1, p2].any((p) => p != null && p.soluble == Solubility.no);
        if (insoluble) out.skipped.add('${a.id} + ${b.id}: one product missing');
        continue;
      }
      if (p1.soluble != Solubility.no && p2.soluble != Solubility.no) continue;
      add('precipitation', [a, b], [p1.id, p2.id], Rate.instant, 0);
    }
  }

  // Metals from the series, without the ones that react with water.
  String? metalSymbol(Substance s) {
    if (s.cls != SubstanceClass.element) return null;
    final comp = s.formula.composition;
    if (comp.length != 1 || comp.values.single != 1) return null;
    final sym = comp.keys.single;
    if (tables.rank(sym) < 0 || tables.reactsWithWater.contains(sym)) return null;
    return sym;
  }

  final metals = [
    for (final id in ids)
      if (metalSymbol(substances[id]!) != null) substances[id]!,
  ];
  final hRank = tables.rank('H');

  /// The salt of metal [sym] with [anion] (any charge of the metal).
  Substance? metalSalt(String sym, String anion) {
    for (final id in ids) {
      final s = substances[id]!;
      if (s.cls == SubstanceClass.salt &&
          s.aq?.anion == anion &&
          cationElement(s.aq!.cation) == sym &&
          s.hydrateWater == 0) {
        return s;
      }
    }
    return null;
  }

  // Metal + acid: a metal before hydrogen gives a salt and hydrogen.
  for (final m in metals) {
    final sym = metalSymbol(m)!;
    if (hRank < 0 || tables.rank(sym) > hRank) continue;
    for (final a in acids) {
      if (a.strength != Strength.strong || a.aq!.anion == 'NO3-') continue; // nitric acid oxidises
      final salt = metalSalt(sym, a.aq!.anion);
      if (salt == null) {
        out.skipped.add('${m.id} + ${a.id}: no salt $sym ${a.aq!.anion}');
        continue;
      }
      add('metal_acid', [m, a], [salt.id, 'h2'], Rate.medium, 8);
    }
  }

  // Displacement: a more reactive metal pushes a nobler one out of its salt.
  for (final m in metals) {
    final sym = metalSymbol(m)!;
    for (final id in ids) {
      final s = substances[id]!;
      if (s.cls != SubstanceClass.salt || s.soluble != Solubility.yes || s.hydrateWater > 0) {
        continue;
      }
      final other = cationElement(s.aq!.cation);
      if (other == null || tables.rank(other) <= tables.rank(sym) || other == 'H') continue;
      final noble = substances.values
          .where((x) => metalSymbol(x) == other || x.id == other.toLowerCase())
          .firstOrNull;
      final salt = metalSalt(sym, s.aq!.anion);
      if (noble == null || salt == null) {
        out.skipped.add(
          '${m.id} + ${s.id}: ${salt == null ? 'no salt $sym ${s.aq!.anion}' : 'no metal $other'}',
        );
        continue;
      }
      add('displacement', [m, s], [salt.id, noble.id], Rate.slow, 4);
    }
  }

  // Burning of organic substances (§6.4 B, M6): CxHyOz + O2 → CO2 + H2O.
  // Only what still needs oxygen burns (H2CO3 is as burnt as it gets).
  for (final id in ids) {
    final s = substances[id]!;
    final eq = combustionOf(s);
    if (eq == null || !substances.containsKey('o2')) continue;
    final key = ([id, 'o2']..sort()).join('+');
    if (taken.contains(key)) continue;
    if (!substances.containsKey('co2') || !substances.containsKey('h2o')) continue;
    final gas = s.state == MatterState.g;
    final rid = 'fam.combustion.$id';
    out.reactions.add(
      Reaction(
        id: rid,
        equation: eq,
        conditions: gas
            ? const Conditions(ignite: true)
            : const Conditions(medium: Medium.dry, temp: TempLevel.flame),
        rate: Rate.medium,
        heat: 30,
        fx: [
          FxSpec('flame', const {'color': '#FFB347', 'size': 'medium'}),
        ],
        safety: s.safety.index > Safety.school.index && s.safety != Safety.alarm
            ? s.safety
            : Safety.school,
        card: familyCards['combustion']!,
      ),
    );
    out.familyOf[rid] = 'combustion';
    taken.add(key);
  }
  return out;
}

/// CxHyOz + O2 → CO2 + H2O with the smallest whole coefficients, or null
/// when [s] is not such a substance or needs no oxygen.
Equation? combustionOf(Substance s) {
  if (s.cls != SubstanceClass.molecular && s.cls != SubstanceClass.acid) return null;
  final comp = s.formula.composition;
  if (comp.keys.any((e) => !const {'C', 'H', 'O'}.contains(e))) return null;
  final x = comp['C'] ?? 0, y = comp['H'] ?? 0, z = comp['O'] ?? 0;
  if (x == 0 || y == 0) return null;
  // 4 CxHyOz + (4x + y − 2z) O2 → 4x CO2 + 2y H2O, then divided down.
  final o2 = 4 * x + y - 2 * z;
  if (o2 <= 0) return null;
  var g = _gcd(_gcd(4, o2), _gcd(4 * x, 2 * y));
  if (g < 1) g = 1;
  String t(int n, String id) => n == 1 ? id : '$n $id';
  return Equation.parse(
    '${t(4 ~/ g, s.id)} + ${t(o2 ~/ g, 'o2')} -> ${t(4 * x ~/ g, 'co2')} + ${t(2 * y ~/ g, 'h2o')}',
  );
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

/// A hydroxide is a base, not a salt: `Cu^2+` + `OH-` → copper hydroxide.
Substance? _hydroxide(Map<String, Substance> substances, String cation, String anion) {
  if (anion != 'OH-') return null;
  for (final s in substances.values) {
    if (s.cls == SubstanceClass.base && s.aq?.cation == cation && s.aq?.anion == 'OH-') return s;
  }
  return null;
}

/// Smallest coefficients (1–8) that balance left → right, or null.
/// The solutions form one line, so the first hit in order is the smallest.
Equation? _balance(List<String> left, List<String> right, Formula Function(String) formulaOf) {
  final all = [...left, ...right];
  final comp = [for (final id in all) formulaOf(id).composition];
  final elements = {for (final c in comp) ...c.keys};
  final coefs = List.filled(all.length, 1);

  bool balanced() {
    for (final el in elements) {
      var d = 0;
      for (var i = 0; i < all.length; i++) {
        d += (i < left.length ? -1 : 1) * coefs[i] * (comp[i][el] ?? 0);
      }
      if (d != 0) return false;
    }
    return true;
  }

  bool search(int i) {
    if (i == all.length) return balanced();
    for (var k = 1; k <= 8; k++) {
      coefs[i] = k;
      if (search(i + 1)) return true;
    }
    return false;
  }

  if (!search(0)) return null;
  String side(int from, int to) => [
    for (var i = from; i < to; i++) coefs[i] == 1 ? all[i] : '${coefs[i]} ${all[i]}',
  ].join(' + ');
  return Equation.parse('${side(0, left.length)} -> ${side(left.length, all.length)}');
}
