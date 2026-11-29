import 'models.dart';

/// Single source of tunable LAB constants. Change numbers here only.
abstract final class Tuning {
  static const double ambientC = 20;
  static const double warmC = 40;
  static const double hotC = 80;
  static const double waterBoilC = 100;

  /// A dry vessel on the burner never gets hotter than this.
  static const double labMaxC = 400;

  /// °C per second for burner levels 0–3 (§6.3).
  static const List<double> burnerRate = [0, 5, 10, 20];

  /// Time constant of cooling back to ambient, seconds.
  static const double coolingTauS = 30;

  /// Cooling time constant of small porcelain and tongs (dish, crucible).
  static const double smallCoolingTauS = 8;

  /// How much faster time runs with the hourglass (§6.2).
  static const double hourglassSpeed = 10;

  /// Water doses per second leaving an open vessel at boiling.
  static const double evaporationPerS = 0.2;

  /// Millilitres per unit of liquid. A liquid bottle dose holds 1 part of
  /// the active substance + 1 part water = 10 ml (§6.3).
  static const double mlPerLiquidUnit = 5;

  /// Seconds for one unit of extent at each rate (§6.4). `instant` = 0.
  static double secondsPerUnit(Rate r) => switch (r) {
    Rate.instant => 0,
    Rate.fast => 2,
    Rate.medium => 6,
    Rate.slow => 20,
  };

  /// A crystal hydrate dissolves once there are at least this many doses of
  /// free water per dose of salt; below it, water re-forms the crystals.
  static const double hydrateDissolveRatio = 2;

  /// Big Show (XXL): vessels drawn this many times larger…
  static const double showScale = 2.4;

  /// …holding and getting this many times more per dose.
  static const double showDoses = 6;

  /// Seconds the indicator paper stays visible after dipping.
  static const double paperSeconds = 6;

  /// Amounts below this are treated as zero and removed.
  static const double epsilon = 1e-9;
}
