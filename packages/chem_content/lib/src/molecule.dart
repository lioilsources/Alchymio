import 'package:chem_core/chem_core.dart';

/// One atom of a 2D drawing: element, position in PubChem units (a bond
/// is about 1 long) and charge.
class MolAtom {
  const MolAtom(this.element, this.x, this.y, [this.charge = 0]);
  final String element;
  final double x;
  final double y;
  final int charge;
}

/// A bond between atoms [a] and [b] (indexes) of [order] 1–3.
class MolBond {
  const MolBond(this.a, this.b, this.order);
  final int a;
  final int b;
  final int order;
}

/// The 2D drawing of a substance from PubChem (`molecules.json`, §14 M6:
/// the molecule viewer). Salts are drawn as separate ions without bonds.
class Molecule {
  Molecule(this.id, this.cid, this.atoms, this.bonds);
  final String id;
  final int cid;
  final List<MolAtom> atoms;
  final List<MolBond> bonds;

  factory Molecule.fromJson(Map<String, Object?> j) => Molecule(
    j['id'] as String,
    j['cid'] as int,
    [
      for (final a in (j['atoms'] as List).cast<List<Object?>>())
        MolAtom(
          a[0] as String,
          (a[1] as num).toDouble(),
          (a[2] as num).toDouble(),
          a.length > 3 ? a[3] as int : 0,
        ),
    ],
    [
      for (final b in (j['bonds'] as List).cast<List<Object?>>())
        MolBond(b[0] as int, b[1] as int, b[2] as int),
    ],
  );

  /// Element → count, to compare with the formula.
  Composition get composition {
    final out = <String, int>{};
    for (final a in atoms) {
      out[a.element] = (out[a.element] ?? 0) + 1;
    }
    return out;
  }
}
