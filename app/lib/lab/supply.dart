import 'package:chem_core/chem_core.dart';

/// Where the LAB takes bottles from (DECISIONS §2.2). The normal game never
/// runs out (U6); a future survival mode plugs in another implementation.
abstract interface class LabSupply {
  bool canTake(Reagent bottle, double doses);
  void take(Reagent bottle, double doses);
}

/// Normal game: an unlocked bottle can always give a dose.
class UnlimitedSupply implements LabSupply {
  UnlimitedSupply(this.unlocked);

  /// Bottle ids on the shelf; grows when the warehouse sends samples.
  final Set<String> unlocked;

  @override
  bool canTake(Reagent bottle, double doses) => unlocked.contains(bottle.id);

  @override
  void take(Reagent bottle, double doses) {}
}
