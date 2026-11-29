import 'package:chem_core/chem_core.dart';

import 'loader.dart';

/// What a player can reach in the LAB, starting from the shelf bottles
/// (by default the fixed ones; [GameReach] adds bottles from the warehouse)
/// and air: reactions (reverse directions as `id:reverse`), substances and
/// the cards they unlock. Used by validator point 7 and the Lexikon.
class LabReach {
  LabReach._(this.reactions, this.substances, this.cards);

  final Set<String> reactions;
  final Set<String> substances;
  final Set<String> cards;

  /// [tools]: equipment in the drawer (default: all without a warehouse
  /// condition). The Hofmann voltameter brings electric current.
  factory LabReach.of(ChemContent c, {Set<String>? bottles, Set<String>? tools}) {
    final drawer =
        tools ??
        {
          for (final q in c.equipment.values)
            if (q.storage == null) q.id,
        };
    final have = <String>{'o2'};
    for (final r in c.reagents.values) {
      if (bottles == null ? !r.later : bottles.contains(r.id)) have.addAll(r.perDose.keys);
    }
    bool labCan(Conditions k) =>
        (!k.current || drawer.contains('eq.hofmann')) &&
        !k.pressure &&
        !k.melt &&
        k.temp != TempLevel.furnace &&
        k.catalysts.every(have.contains);
    final rx = <String>{};
    var changed = true;
    while (changed) {
      changed = false;
      for (final r in c.reactions.values) {
        final left = r.equation.left.map((t) => t.id);
        final right = r.equation.right.map((t) => t.id);
        if (!rx.contains(r.id) && left.every(have.contains) && r.allConditions.any(labCan)) {
          rx.add(r.id);
          have.addAll(right);
          changed = true;
        }
        final rev = r.reverse;
        final revId = '${r.id}:reverse';
        if (rev != null &&
            !rx.contains(revId) &&
            right.every(have.contains) &&
            labCan(rev.conditions)) {
          rx.add(revId);
          have.addAll(left);
          changed = true;
        }
      }
    }
    final cards = <String>{
      for (final id in rx) c.reactions[id.split(':').first]!.card,
      for (final d in c.detections)
        if (d.needs.every(have.contains)) d.card,
      for (final x in c.experiments.values)
        if (x.bottles.every((b) => bottles == null ? !c.reagents[b]!.later : bottles.contains(b)) &&
            x.equipment.every(drawer.contains))
          ...x.rewardCards,
      for (final k in c.cards.values)
        if (k.type == 'warning') k.id,
      for (final k in c.cards.values)
        if (k.type == 'substance' && have.contains(k.subject)) k.id,
      for (final k in c.cards.values)
        if (k.type == 'equipment' && {'M1', 'M2', 'M4'}.contains(c.equipment[k.subject]?.milestone))
          k.id,
    };
    return LabReach._(rx, have, cards);
  }
}
