import 'dart:math' as math;

import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart';
import 'package:flutter/foundation.dart';

import 'progress.dart';
import 'supply.dart';
import 'tracker.dart';

/// Table layout in world units (the scene scales it to the screen).
abstract final class LabLayout {
  static const double width = 1600;
  static const double height = 700;

  /// Vessels are placed with their bottom on this line.
  static const double tableY = 600;
  static const double sinkRight = 230;
  static const double hoodLeft = 1360;
  static const double burnerReach = 75;
  static const double pourReach = 110;
}

enum LabTool { none, spoon, dropper, rod, splint }

/// What the mascot says. The UI turns it into localized text.
sealed class MascotLine {
  const MascotLine();
}

class SimpleLine extends MascotLine {
  const SimpleLine(this.key);

  /// welcome, goggles, hood, nothing, splintUnlit, splintLit, alarm,
  /// predictionRight, predictionWrong, success, full, locked, emptied,
  /// relight, extinguish, pickBottle
  final String key;
}

/// A known reason why nothing happened (U3).
class WhyLine extends MascotLine {
  const WhyLine(this.why);
  final L10n why;
}

/// One thing for the scene to show or play.
class LabFx {
  const LabFx(this.vesselId, {this.event, this.kind});
  final int vesselId;
  final FxEvent? event;

  /// App-level effects: add, pour, stir, splintRelight, splintOut, overflow, ignite.
  final String? kind;
}

/// A vessel standing on the table.
class TableVessel {
  TableVessel(this.id, this.equipment, this.vessel, this.x);
  final int id;
  final Equipment equipment;
  final Vessel vessel;
  double x;

  /// Seconds left of a splint at the mouth.
  double igniteFor = 0;

  /// Gas id → seconds since it last left this vessel.
  final Map<String, double> recentGas = {};

  /// Watching whether anything happens after an addition (U3).
  double? watchNothing;

  /// Foam height in ml above the liquid; grows with gas + soap.
  double foamMl = 0;
  bool reactedDuringWatch = false;
}

/// The LAB table: vessels, tools, burner, engine ticks and experiments.
/// Pure logic; the Flame scene and Flutter widgets only read and call it.
class LabController extends ChangeNotifier {
  LabController(this.content, {LabSupply? supply, ProgressStore? progress})
    : progress = progress ?? ProgressStore(),
      supply =
          supply ??
          UnlimitedSupply({
            for (final r in content.reagents.values)
              if (!r.later) r.id,
          }) {
    engine = ReactionEngine(content.chemData, discovered: this.progress.discovered);
  }

  final ChemContent content;
  final LabSupply supply;
  final ProgressStore progress;
  late final ReactionEngine engine;

  final List<TableVessel> vessels = [];
  int _nextId = 1;

  bool goggles = false;
  LabTool tool = LabTool.none;
  String? heldBottle;
  double? burnerX;
  int burnerLevel = 0;
  bool splintLit = false;

  ExperimentTracker? tracker;

  /// Set when an experiment was won; the UI shows the result.
  ExperimentResult? result;
  ExperimentResult? _pending;
  double _pendingIn = 0;

  /// Seconds between winning and showing the result.
  static const resultDelay = 2.5;
  MascotLine? line = const SimpleLine('welcome');
  final List<LabFx> _fx = [];

  /// Effects since the last call.
  List<LabFx> drainFx() {
    final out = List.of(_fx);
    _fx.clear();
    return out;
  }

  List<Reagent> shelf(Shelf s) =>
      content.reagents.values.where((r) => r.shelf == s && !r.later).toList();

  TableVessel? vesselById(int id) {
    for (final v in vessels) {
      if (v.id == id) return v;
    }
    return null;
  }

  void say(MascotLine l) {
    line = l;
    notifyListeners();
  }

  // ---------------------------------------------------------------- setup

  void wearGoggles() {
    goggles = true;
    say(const SimpleLine('pickBottle'));
  }

  /// Clears the table for the free mode.
  void freeTable() {
    _clear();
    tracker = null;
    notifyListeners();
  }

  /// Opens a catalogue experiment with its table ready (§6.6 "Vyzkoušej").
  void startExperiment(String id) {
    final x = content.experiments[id]!;
    _clear();
    tracker = ExperimentTracker(x);
    final vesselIds = x.equipment.where((e) => content.equipment[e]!.isVessel).toList();
    final copies = x.success.event == 'colors' ? (x.success.count ?? 1) : 1;
    final total = vesselIds.length * copies;
    var slot = 0;
    for (final e in vesselIds) {
      for (var k = 0; k < copies; k++) {
        final pos = 520 + (slot - (total - 1) / 2) * 150;
        placeVessel(e, pos.toDouble());
        slot++;
      }
    }
    if (x.equipment.contains('eq.burner')) burnerX = 1040;
    say(goggles ? const SimpleLine('pickBottle') : const SimpleLine('goggles'));
  }

  void _clear() {
    vessels.clear();
    _pending = null;
    burnerX = null;
    burnerLevel = 0;
    splintLit = false;
    heldBottle = null;
    tool = LabTool.none;
    result = null;
  }

  /// Puts a vessel (or the burner) from the drawer on the table.
  TableVessel? placeVessel(String equipmentId, double x) {
    final eq = content.equipment[equipmentId];
    if (eq == null) return null;
    if (equipmentId == 'eq.burner') {
      burnerX = x.clamp(LabLayout.sinkRight + 60, LabLayout.width - 60);
      notifyListeners();
      return null;
    }
    if (!eq.isVessel) {
      selectTool(switch (equipmentId) {
        'eq.spoon' => LabTool.spoon,
        'eq.dropper' => LabTool.dropper,
        'eq.rod' => LabTool.rod,
        'eq.splint' => LabTool.splint,
        _ => LabTool.none,
      });
      return null;
    }
    final v = TableVessel(_nextId++, eq, Vessel(capacityMl: eq.capacityMl!), x);
    vessels.add(v);
    notifyListeners();
    return v;
  }

  void selectTool(LabTool t) {
    tool = tool == t ? LabTool.none : t;
    if (tool != LabTool.splint) splintLit = false;
    notifyListeners();
  }

  void tapBottle(String id) {
    if (!goggles) {
      say(const SimpleLine('goggles'));
      return;
    }
    heldBottle = heldBottle == id ? null : id;
    notifyListeners();
  }

  // ---------------------------------------------------------------- actions

  void tapBurner() {
    if (tool == LabTool.splint && burnerLevel > 0) {
      splintLit = true;
      say(const SimpleLine('splintLit'));
      return;
    }
    burnerLevel = (burnerLevel + 1) % 4;
    notifyListeners();
  }

  void tapVessel(int id) {
    final tv = vesselById(id);
    if (tv == null) return;
    switch (tool) {
      case LabTool.rod:
        tracker?.stirred(tv.equipment.id);
        _fx.add(LabFx(id, kind: 'stir'));
        notifyListeners();
        return;
      case LabTool.splint:
        _splint(tv);
        return;
      default:
    }
    final bottleId = heldBottle;
    if (bottleId == null) {
      say(const SimpleLine('pickBottle'));
      return;
    }
    addBottle(tv, bottleId);
  }

  /// Adds one dose (or one drop with the dropper) of [bottleId].
  bool addBottle(TableVessel tv, String bottleId) {
    final bottle = content.reagents[bottleId]!;
    if (!goggles) {
      say(const SimpleLine('goggles'));
      return false;
    }
    if (tracker != null && !tracker!.allowsAdd(bottleId)) {
      say(const SimpleLine('locked'));
      return false;
    }
    final doses = tool == LabTool.dropper ? 0.1 : 1.0;
    if (!supply.canTake(bottle, doses)) return false;
    final v = tv.vessel;
    final extraMl = bottle.perDose.entries
        .where((e) => content.chemData.isLiquid(e.key))
        .fold(0.0, (s, e) => s + e.value * doses * Tuning.mlPerLiquidUnit);
    if (v.volumeMl(content.chemData) + extraMl > v.capacityMl + 1e-6) {
      say(const SimpleLine('full'));
      return false;
    }
    supply.take(bottle, doses);
    final hadSomething = v.contents.isNotEmpty;
    v.addReagent(bottle, doses);
    tracker?.added(bottleId, tv.equipment.id, tv.id, doses);
    _fx.add(LabFx(tv.id, kind: 'add'));
    if (hadSomething) {
      tv.watchNothing = 2.5;
      tv.reactedDuringWatch = false;
    }
    notifyListeners();
    return true;
  }

  void _splint(TableVessel tv) {
    if (!splintLit) {
      say(const SimpleLine('splintUnlit'));
      return;
    }
    if (tracker != null && !tracker!.allowsIgnite) {
      say(const SimpleLine('locked'));
      return;
    }
    tv.igniteFor = 1.0;
    tracker?.ignited(tv.equipment.id);
    _fx.add(LabFx(tv.id, kind: 'ignite'));
    bool recent(String g) => (tv.recentGas[g] ?? 99) < 2.5 || tv.vessel.amount(g) > 0.05;
    if (recent('o2')) {
      _fx.add(LabFx(tv.id, kind: 'splintRelight'));
      say(const SimpleLine('relight'));
    } else if (recent('co2')) {
      _fx.add(LabFx(tv.id, kind: 'splintOut'));
      splintLit = false;
      say(const SimpleLine('extinguish'));
    }
    notifyListeners();
  }

  /// Moves a vessel; returns its clamped position.
  void moveVessel(int id, double x) {
    final tv = vesselById(id);
    if (tv == null) return;
    tv.x = x.clamp(40, LabLayout.width - 40);
  }

  /// Dropped after a drag: sink empties it, another vessel gets poured into.
  void dropVessel(int id) {
    final tv = vesselById(id);
    if (tv == null) return;
    if (tv.x < LabLayout.sinkRight) {
      tv.vessel.clear();
      tv.foamMl = 0;
      tv.x = LabLayout.sinkRight + 80;
      say(const SimpleLine('emptied'));
      return;
    }
    TableVessel? target;
    for (final o in vessels) {
      if (o.id != id && (o.x - tv.x).abs() < LabLayout.pourReach) target = o;
    }
    if (target != null && tv.vessel.contents.isNotEmpty) _pour(tv, target);
    notifyListeners();
  }

  void _pour(TableVessel from, TableVessel to) {
    final data = content.chemData;
    final room = to.vessel.capacityMl - to.vessel.volumeMl(data);
    final vol = from.vessel.volumeMl(data);
    final share = vol <= 0 ? 1.0 : math.min(1.0, room / vol);
    if (share <= 0) {
      say(const SimpleLine('full'));
      return;
    }
    for (final e in from.vessel.contents.entries.toList()) {
      final n = from.vessel.remove(e.key, e.value * share);
      to.vessel.add(e.key, n);
    }
    to.vessel.temperature = (to.vessel.temperature + from.vessel.temperature) / 2;
    to.watchNothing = 2.5;
    to.reactedDuringWatch = false;
    _fx.add(LabFx(to.id, kind: 'pour'));
  }

  void predict(int choice) {
    final t = tracker;
    if (t == null) return;
    t.predict(choice);
    say(SimpleLine(t.predictionRight ? 'predictionRight' : 'predictionWrong'));
  }

  // ---------------------------------------------------------------- time

  /// Advances the table by [dt] seconds.
  void tick(double dt) {
    final data = content.chemData;
    var changed = false;
    for (final tv in vessels.toList()) {
      final onBurner = burnerX != null && (tv.x - burnerX!).abs() < LabLayout.burnerReach;
      final env = LabEnv(
        burnerLevel: onBurner ? burnerLevel : 0,
        ignite: tv.igniteFor > 0,
        inHood: tv.x > LabLayout.hoodLeft,
      );
      tv.igniteFor = math.max(0, tv.igniteFor - dt);
      tv.recentGas.updateAll((_, t) => t + dt);
      final soap = tv.vessel.amount('mat.saponat') > 0;
      for (final e in engine.step(tv.vessel, dt, env)) {
        _fx.add(LabFx(tv.id, event: e));
        switch (e) {
          case ReactionProgressed(:final rx):
            tv.reactedDuringWatch = true;
            tracker?.reacted(tv.id, rx);
          case GasEvolved(:final substance, :final amount, :final inLiquid):
            if (inLiquid && soap) tv.foamMl += amount * 160;
            tv.recentGas[substance] = 0;
          case GasEscaped(:final substance):
            tv.recentGas[substance] = 0;
          case HoodRequired():
            if (line is! SimpleLine || (line as SimpleLine).key != 'hood') {
              say(const SimpleLine('hood'));
            }
          case Alarm():
            _alarm(tv);
            changed = true;
          default:
        }
      }
      tv.foamMl = math.max(0, tv.foamMl - dt * 4);
      final w = tv.watchNothing;
      if (w != null) {
        if (indicatorColor(tv.vessel, data) != null || liquidColor(tv.vessel, data) != null) {
          tv.reactedDuringWatch = true;
        }
        if (tv.reactedDuringWatch) {
          tv.watchNothing = null;
        } else if (w - dt <= 0) {
          tv.watchNothing = null;
          final why = engine.explainNothing(tv.vessel);
          say(why != null ? WhyLine(why.why) : const SimpleLine('nothing'));
        } else {
          tv.watchNothing = w - dt;
        }
      }
    }
    if (_checkSuccess()) changed = true;
    if (_pending != null) {
      _pendingIn -= dt;
      if (_pendingIn <= 0) {
        result = _pending;
        _pending = null;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void _alarm(TableVessel tv) {
    tv.vessel.clear();
    tv.foamMl = 0;
    tracker = null;
    final id = 'warn.necisti_cistice';
    progress.cards.add(id);
    result = ExperimentResult.alarm(id);
    say(const SimpleLine('alarm'));
  }

  bool _checkSuccess() {
    final t = tracker;
    if (t == null || t.finished) return false;
    if (t.predictIndex >= 0 && t.predictionChoice == null) return false;
    final data = content.chemData;
    final s = t.experiment.success;
    var won = false;
    switch (s.event) {
      case 'reaction':
        for (final tv in vessels) {
          if (!(t.reactionsIn[tv.id]?.contains(s.rx) ?? false)) continue;
          final ph = phStep(tv.vessel, data);
          if (s.phMax == null || (ph != null && ph <= s.phMax!)) won = true;
        }
      case 'detection':
        final d = content.detections.firstWhere((d) => d.id == s.detection);
        won = vessels.any((tv) => liquidColor(tv.vessel, data) == d.color);
      case 'colors':
        final colors = {for (final tv in vessels) indicatorColor(tv.vessel, data)}..remove(null);
        won = colors.length >= (s.count ?? 99);
    }
    if (!won) return false;
    t.finished = true;
    final x = t.experiment;
    final stars = t.starsEarned;
    progress.recordStars(x.id, stars);
    progress.cards.addAll(x.rewardCards);
    // Let the effect play before the result covers the table.
    _pending = ExperimentResult(x.id, stars, x.rewardCards);
    _pendingIn = resultDelay;
    say(const SimpleLine('success'));
    return true;
  }
}

/// Shown when an experiment ends.
class ExperimentResult {
  ExperimentResult(this.experiment, this.stars, this.cards) : alarm = false;
  ExperimentResult.alarm(String card) : experiment = null, stars = 0, cards = [card], alarm = true;
  final String? experiment;
  final int stars;
  final List<String> cards;
  final bool alarm;
}
