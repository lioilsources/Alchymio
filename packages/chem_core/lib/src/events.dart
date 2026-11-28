import 'models.dart';

/// Events the engine emits; the LAB scene turns them into effects (§6.5).
sealed class FxEvent {
  const FxEvent();
}

/// A reaction advanced by [amount] units of extent.
class ReactionProgressed extends FxEvent {
  const ReactionProgressed(this.rx, this.amount, {this.reverse = false});
  final String rx;
  final double amount;
  final bool reverse;
}

/// First time a reaction ran for this player.
class Discovered extends FxEvent {
  const Discovered(this.rx);
  final String rx;
}

/// A gas formed; [inLiquid] means bubbles.
class GasEvolved extends FxEvent {
  const GasEvolved(this.substance, this.amount, {required this.inLiquid});
  final String substance;
  final double amount;
  final bool inLiquid;
}

/// Gas left an open vessel (cloud in the gas colour).
class GasEscaped extends FxEvent {
  const GasEscaped(this.substance, this.amount);
  final String substance;
  final double amount;
}

/// An insoluble solid formed in a liquid.
class PrecipitateFormed extends FxEvent {
  const PrecipitateFormed(this.substance, this.amount);
  final String substance;
  final double amount;
}

/// A solid reactant got smaller.
class SolidConsumed extends FxEvent {
  const SolidConsumed(this.substance, this.amount);
  final String substance;
  final double amount;
}

/// Reaction heat changed the vessel temperature by [deltaC].
class HeatChanged extends FxEvent {
  const HeatChanged(this.rx, this.deltaC);
  final String rx;
  final double deltaC;
}

class Boiling extends FxEvent {
  const Boiling();
}

/// The last water evaporated; dissolved solids are left as crystals.
class EvaporatedDry extends FxEvent {
  const EvaporatedDry();
}

/// A hand-authored effect from the reaction's `fx` list.
class ManualFx extends FxEvent {
  const ManualFx(this.rx, this.fx);
  final String rx;
  final FxSpec fx;
}

/// A reaction would run, but only in the fume hood; it did not run.
class HoodRequired extends FxEvent {
  const HoodRequired(this.rx);
  final String rx;
}

/// A dangerous combination (§6.8). The LAB ends the experiment.
class Alarm extends FxEvent {
  const Alarm(this.rx);
  final String rx;
}
