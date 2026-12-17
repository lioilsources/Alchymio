import 'dart:math';

import 'package:chem_content/chem_content.dart';

/// A pack sold on its own for USD 0.99 (owner, 2026-12-17). The Kitchen
/// experiments, chapters 1–3 of the Factory and the flat art style stay free.
enum Pack {
  metals,
  colors,
  lab,

  /// Chapters 4–8 of the Factory with the Mars map; the Mars experiments wait for
  /// the Mars map anyway, so they come with it.
  factory,

  /// The clay, storybook and cartoon art styles (docs/art-direction.md).
  styles;

  /// `com.ol1n.<app>.pack.<packId>` (non-consumable).
  String get product => 'com.ol1n.chemomat.pack.$name';

  /// Sold now. The styles wait until the art is in the app.
  bool get onSale => this != styles;

  static Pack? ofProduct(String product) => values.where((p) => p.product == product).firstOrNull;
}

/// What the free game holds and what each pack opens (§13, owner 2026-12-17).
abstract final class FreeTier {
  /// Whether anything is sold at all. With no sale the whole game is open and
  /// no store is touched.
  static bool sale = true;

  static const chapters = 3;

  /// Everything: every pack, now and later. Each pack the player already has
  /// takes USD 1 off through the `_s1`–`_s4` tiers (rules/stores.md).
  static const full = 'com.ol1n.chemomat.pack.full';

  /// The full-game product to offer when [owned] packs are already bought.
  static String fullFor(int owned) => owned <= 0 ? full : '${full}_s${min(owned, 4)}';

  static bool isFull(String product) => product == full || product.startsWith('${full}_s');

  /// Every experiment outside the free Kitchen, by pack. The ids are tested
  /// against experiments.json.
  static const experiments = <String, Pack>{
    'exp.oslnivy_horcik': Pack.metals,
    'exp.modry_plamen_siry': Pack.metals,
    'exp.plamenove_zkousky': Pack.metals,
    'exp.lihovy_plamen': Pack.metals,
    'exp.cukr_hori': Pack.metals,
    'exp.pomedeny_hrebik': Pack.metals,
    'exp.zinek_skalice': Pack.metals,
    'exp.hrebik_kyselina': Pack.metals,
    'exp.hlinik_kyselina': Pack.metals,
    'exp.stekajici_vodik': Pack.metals,
    'exp.kouzelna_ruzova': Pack.colors,
    'exp.modra_bila_modra': Pack.colors,
    'exp.zlaty_dest': Pack.colors,
    'exp.zluta_srazenina': Pack.colors,
    'exp.cerny_had': Pack.colors,
    'exp.horke_vapno': Pack.colors,
    'exp.tepla_neutralizace': Pack.colors,
    'exp.modra_skalice': Pack.colors,
    'exp.filtrace': Pack.lab,
    'exp.destilace': Pack.lab,
    'exp.titrace': Pack.lab,
    'exp.hofmann': Pack.lab,
    'exp.ovocna_vune': Pack.lab,
    'exp.mydlo': Pack.lab,
    'exp.rezava_planeta': Pack.factory,
    'exp.dech_marsu': Pack.factory,
    'exp.kyslik_pro_posadku': Pack.factory,
    'exp.palivo_pro_raketu': Pack.factory,
    'exp.kamen_z_marsu': Pack.factory,
  };

  /// The pack of [x], or null for a free Kitchen experiment.
  static Pack? packOf(Experiment x) => experiments[x.id];
}
