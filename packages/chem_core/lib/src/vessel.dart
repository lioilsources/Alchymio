import 'models.dart';
import 'tuning.dart';

enum Closure { open, closed, balloon }

/// A container on the LAB table (§6.3). Amounts are in doses (1 dose =
/// 1 mol-like "packet"; the word mol appears only at notation level 3).
class Vessel {
  Vessel({
    required this.capacityMl,
    this.closure = Closure.open,
    double? temperature,
    this.coolingTauS = Tuning.coolingTauS,
  }) : temperature = temperature ?? Tuning.ambientC;

  final double capacityMl;

  /// Time constant of cooling back to ambient; small porcelain cools faster.
  final double coolingTauS;
  Closure closure;
  double temperature;

  /// Substance or material id → amount in doses.
  final Map<String, double> contents = {};

  /// Net amounts that left (positive) or entered (negative, e.g. O2 from
  /// air) the vessel. Contents + exchange keeps atoms constant.
  final Map<String, double> exchange = {};

  /// Solids that are in a fine form (powder, wool).
  final Set<String> fineSolids = {};

  /// Reactions that started; `dry` is checked only at the start.
  final Set<String> running = {};

  bool get isOpen => closure == Closure.open;

  double amount(String id) => contents[id] ?? 0;

  void add(String id, double amount, {bool fine = false}) {
    if (amount <= 0) return;
    contents[id] = this.amount(id) + amount;
    if (fine) fineSolids.add(id);
  }

  /// Adds [doses] of a bottle (its per-dose mixture).
  void addReagent(Reagent r, double doses) {
    r.perDose.forEach((id, n) => add(id, n * doses, fine: r.fine));
  }

  /// Removes up to [amount]; returns what was actually removed.
  double remove(String id, double amount) {
    final have = this.amount(id);
    final taken = amount >= have ? have : amount;
    final left = have - taken;
    if (left <= Tuning.epsilon) {
      contents.remove(id);
      fineSolids.remove(id);
    } else {
      contents[id] = left;
    }
    return taken;
  }

  /// Moves an amount out of the vessel and books it in [exchange].
  void release(String id, double amount) {
    final taken = remove(id, amount);
    if (taken > 0) exchange[id] = (exchange[id] ?? 0) + taken;
  }

  bool hasWater() => amount('h2o') > Tuning.epsilon;

  /// Liquid volume in ml, derived from liquid substances and materials.
  double volumeMl(ChemData data) {
    var units = 0.0;
    contents.forEach((id, n) {
      if (data.isLiquid(id)) units += n;
    });
    return units * Tuning.mlPerLiquidUnit;
  }

  /// Empties the vessel (sink).
  void clear() {
    contents.clear();
    exchange.clear();
    fineSolids.clear();
    running.clear();
    temperature = Tuning.ambientC;
  }
}
