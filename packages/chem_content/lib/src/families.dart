import 'package:chem_core/chem_core.dart';

/// Rule families (§6.4 B): reactions derived from ion tables for any pair
/// of substances, instead of being written one by one.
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
};

FamilyResult deriveFamilies(Map<String, Substance> substances, Iterable<Reaction> manual) {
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

  void add(String family, List<Substance> left, List<String> right, Rate rate, double heat) {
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
        conditions: Conditions(medium: Medium.aq),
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
  return out;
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
