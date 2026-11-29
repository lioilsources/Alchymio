import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../lab_controller.dart';
import '../scene/glass.dart';

/// Picks the text for the current language from a {cs, en} map.
String tr(BuildContext context, L10n text) {
  final lang = Localizations.localeOf(context).languageCode;
  return text[lang] ?? text['en'] ?? text.values.first;
}

/// Colour of what a bottle holds: its first non-water ingredient.
Color bottleColor(ChemContent content, Reagent r) {
  for (final id in r.perDose.keys) {
    if (id == 'h2o' && r.perDose.length > 1) continue;
    final hex =
        content.substances[id]?.aqColor ??
        content.materials[id]?.aqColor ??
        content.substances[id]?.color ??
        content.materials[id]?.color;
    if (hex == null) continue;
    final c = hexColor(hex);
    return c.a < 0.1 ? const Color(0x88BFE3FF) : c;
  }
  return const Color(0x88BFE3FF);
}

bool bottleIsSolid(ChemContent content, Reagent r) => r.perDose.keys.every(
  (id) => content.substances[id]?.isSolid ?? content.materials[id]?.state == MatterState.s,
);

/// GHS pictograms for a bottle. Kitchen bottles (`home_ok`) carry the
/// household strength, so the pure substance's symbols are not shown.
List<String> bottleHazards(ChemContent content, Reagent r) {
  if (r.safety == Safety.home_ok) return const [];
  final out = <String>{};
  for (final id in r.perDose.keys) {
    if (id == 'h2o') continue;
    out.addAll(content.substances[id]?.hazards ?? content.materials[id]?.hazards ?? const []);
  }
  return out.toList()..sort();
}

String fxLabel(AppLocalizations l, String id) => switch (id) {
  'fx.nothing' => l.fx_nothing,
  'fx.foam' => l.fx_foam,
  'fx.bubbles' => l.fx_bubbles,
  'fx.color' => l.fx_color,
  'fx.colors' => l.fx_colors,
  'fx.flame' => l.fx_flame,
  'fx.blue' => l.fx_blue,
  'fx.red' => l.fx_red,
  'fx.pink' => l.fx_pink,
  'fx.clear' => l.fx_clear,
  'fx.bang' => l.fx_bang,
  'fx.copper' => l.fx_copper,
  'fx.boil' => l.fx_boil,
  'fx.balloon' => l.fx_balloon,
  'fx.crystals' => l.fx_crystals,
  'fx.light' => l.fx_light,
  'fx.warm' => l.fx_warm,
  'fx.smoke' => l.fx_smoke,
  'fx.precipitate' => l.fx_precipitate,
  _ => id,
};

String lineText(BuildContext context, MascotLine line) {
  final l = AppLocalizations.of(context);
  return switch (line) {
    WhyLine(:final why) => tr(context, why),
    SimpleLine(:final key) => switch (key) {
      'welcome' => l.lineWelcome,
      'goggles' => l.lineGoggles,
      'pickBottle' => l.linePickBottle,
      'hood' => l.lineHood,
      'nothing' => l.lineNothing,
      'splintUnlit' => l.lineSplintUnlit,
      'splintLit' => l.lineSplintLit,
      'alarm' => l.lineAlarm,
      'predictionRight' => l.linePredictionRight,
      'predictionWrong' => l.linePredictionWrong,
      'success' => l.lineSuccess,
      'full' => l.lineFull,
      'locked' => l.lineLocked,
      'emptied' => l.lineEmptied,
      'relight' => l.lineRelight,
      'extinguish' => l.lineExtinguish,
      'solidsOnly' => l.lineSolidsOnly,
      'balloonNo' => l.lineBalloonNo,
      'coolFirst' => l.lineCoolFirst,
      'hourglassOn' => l.lineHourglassOn,
      'hourglassOff' => l.lineHourglassOff,
      'paperDry' => l.linePaperDry,
      'blueprint' => l.lineBlueprint,
      'buretteEmpty' => l.lineBuretteEmpty,
      'unknown' => l.unknownHint,
      'unknownRight' => l.unknownRight,
      'unknownWrong' => l.unknownWrong,
      _ => key,
    },
  };
}
