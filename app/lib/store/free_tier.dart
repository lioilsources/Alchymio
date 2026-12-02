import 'package:chem_content/chem_content.dart';

/// What the free game holds (§13): chapters 1–3 of the Factory and the
/// experiments with one and two stars; the Lexikon follows by itself.
abstract final class FreeTier {
  /// Whether the full game is sold at all. Off for now (owner, 2026-12-02):
  /// the whole game is free, no store is touched and nothing is locked.
  /// The purchase code stays for a later Ol1n Pass.
  static bool sale = false;

  /// Whether this player has the whole game.
  static bool open(bool bought) => !sale || bought;

  static const chapters = 3;
  static const stars = 2;

  /// The one non-consumable purchase that opens the rest (rules/flutter.md:
  /// `com.ol1n.<app>.pack.<packId>`, USD 0.99 price point).
  static const product = 'com.ol1n.chemomat.pack.full';

  static bool experimentFree(Experiment x) => x.stars <= stars;
}
