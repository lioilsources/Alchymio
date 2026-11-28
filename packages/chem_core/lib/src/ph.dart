import 'models.dart';
import 'tuning.dart';
import 'vessel.dart';

/// The seven pH steps of the v1 model (§6.4).
const List<int> phSteps = [1, 3, 5, 7, 9, 11, 13];

/// pH step of the liquid in [v], or null when there is no water.
int? phStep(Vessel v, ChemData data) {
  final water = v.amount('h2o');
  if (water <= Tuning.epsilon) return null;
  var strong = 0.0;
  String? weakest;
  var weakAmount = 0.0;
  v.contents.forEach((id, n) {
    final s = data.substances[id];
    if (s == null || s.soluble == Solubility.no || s.acidEq == 0) return;
    if (s.strength == Strength.strong) {
      strong += s.acidEq * n;
    } else if (s.strength == Strength.weak && s.phStep != null && n > weakAmount) {
      weakAmount = n;
      weakest = id;
    }
  });
  final c = strong / water;
  final a = c.abs();
  if (a < 1e-12) {
    return weakest == null ? 7 : data.substances[weakest]!.phStep;
  }
  final acid = c > 0;
  if (a >= 0.5) return acid ? 1 : 13;
  if (a >= 0.05) return acid ? 3 : 11;
  return acid ? 5 : 9;
}

/// Colour of the dominant indicator in the vessel, or null without one.
String? indicatorColor(Vessel v, ChemData data) {
  final step = phStep(v, data);
  if (step == null) return null;
  Indicator? best;
  var bestAmount = 0.0;
  for (final ind in data.indicators) {
    final n = v.amount(ind.carrier);
    if (n > bestAmount) {
      bestAmount = n;
      best = ind;
    }
  }
  return best?.colors[step];
}

/// Colour of the liquid: detection rule, then indicator, then the
/// amount-weighted blend of coloured dissolved substances (§6.5).
String? liquidColor(Vessel v, ChemData data) {
  if (!v.hasWater()) return null;
  for (final d in data.detections) {
    if (d.needs.every((id) => v.amount(id) > Tuning.epsilon)) return d.color;
  }
  final ind = indicatorColor(v, data);
  if (ind != null) return ind;
  var r = 0.0, g = 0.0, b = 0.0, total = 0.0;
  v.contents.forEach((id, n) {
    final s = data.substances[id];
    final m = data.materials[id];
    final dissolved = s != null && s.soluble != Solubility.no;
    final color = s != null ? (dissolved ? s.aqColor : null) : m?.aqColor;
    if (color == null) return;
    final rgb = int.parse(color.substring(1, 7), radix: 16);
    r += ((rgb >> 16) & 0xff) * n;
    g += ((rgb >> 8) & 0xff) * n;
    b += (rgb & 0xff) * n;
    total += n;
  });
  if (total == 0) return null;
  String hex(double x) => (x / total).round().toRadixString(16).padLeft(2, '0');
  return '#${hex(r)}${hex(g)}${hex(b)}'.toUpperCase();
}
