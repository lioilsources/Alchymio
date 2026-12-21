import 'dart:math' as math;

import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart';
import 'package:flutter/foundation.dart';

import '../art.dart';
import '../store/free_tier.dart';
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

  /// A vessel on the tripod stands this much above the table.
  static const double tripodLift = 46;
}

enum LabTool {
  none,
  spoon,
  dropper,
  rod,
  splint,
  balloon,
  thermometer,
  paper,
  funnel,
  burette,
  distillation,
}

/// What the mascot says. The UI turns it into localized text.
sealed class MascotLine {
  const MascotLine();
}

class SimpleLine extends MascotLine {
  const SimpleLine(this.key);

  /// welcome, goggles, hood, nothing, splintUnlit, splintLit, alarm,
  /// predictionRight, predictionWrong, success, full, locked, emptied,
  /// relight, extinguish, pickBottle, solidsOnly, balloonNo, coolFirst,
  /// hourglassOn, hourglassOff, tripodNeedsBurner, paperDry, blueprint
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

  /// App-level effects: add, pour, stir, splintRelight, splintOut, overflow,
  /// ignite, balloon, crystals.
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

  /// Height above the table (on the tripod); set by the controller.
  double lift = 0;

  /// Held right in the flame this tick.
  bool inFlame = false;

  /// The thermometer stands in this vessel (§6.2).
  bool thermometer = false;

  /// Indicator paper: pH step it shows (null = dry) and seconds left.
  int? paperPh;
  double paperFor = 0;

  /// Big Show: drawn this many times larger (DECISIONS §2.1).
  double scale = 1;

  /// A funnel with filter paper sits on this vessel; what does not
  /// dissolve stays on the paper when something is poured in (§6.2).
  bool funnel = false;
  final Map<String, double> filterCake = {};

  /// Distillation: water boiling off here condenses in this vessel.
  int? receiver;

  /// Hofmann voltameter: current switched on.
  bool current = false;

  /// Colour of the flame test now (a metal salt held in the flame).
  String? flameColor;

  /// For the journal: bottles poured in and pictures of what was seen.
  final List<String> bottles = [];
  final Set<String> seen = {};
}

/// The LAB table: vessels, tools, burner, engine ticks and experiments.
/// Pure logic; the Flame scene and Flutter widgets only read and call it.
class LabController extends ChangeNotifier {
  LabController(this.content, {LabSupply? supply, ProgressStore? progress})
    : progress = progress ?? ProgressStore(),
      supply = supply ?? UnlimitedSupply({}) {
    refreshShelf();
    engine = ReactionEngine(content.chemData, discovered: this.progress.discovered);
  }

  final ChemContent content;
  final LabSupply supply;
  final ProgressStore progress;
  late final ReactionEngine engine;

  /// What the LAB can reach with the bottles on the shelf now.
  LabReach get reach => _reach ??= LabReach.of(content, bottles: shelfIds);
  LabReach? _reach;

  /// A bottle is on the shelf from the start, or once the warehouse has
  /// held a sample of its substance (§5.8).
  bool onShelf(Reagent r) =>
      !r.later || (r.storage != null && progress.samples.contains(r.storage));

  /// An experiment of a biome waits until that biome opens (§14 M6).
  bool experimentOpen(Experiment x) => x.unlock == null || progress.unlocks.contains(x.unlock);

  /// Whether the player has [p]: no sale, the full game or the pack itself.
  bool owns(Pack p) => !FreeTier.sale || progress.fullGame || progress.packs.contains(p.name);

  /// Packs on sale the player has bought one by one (the full-game discount).
  int get packsOwned =>
      Pack.values.where((p) => p.onSale && progress.packs.contains(p.name)).length;

  /// An experiment of a pack the player does not have (§13).
  bool experimentPaid(Experiment x) => switch (FreeTier.packOf(x)) {
    null => false,
    final p => !owns(p),
  };

  Set<String> get shelfIds => {
    for (final r in content.reagents.values)
      if (onShelf(r)) r.id,
  };

  /// Puts newly arrived warehouse bottles on the shelf.
  void refreshShelf() {
    final s = supply;
    if (s is UnlimitedSupply) s.unlocked.addAll(shelfIds);
    _reach = null;
    notifyListeners();
  }

  /// Called with a reaction id when a discovery carries a Factory blueprint.
  void Function(String rx)? onBlueprint;

  /// The last blueprint sent to the Factory, for the "test tube to factory"
  /// animation; the UI clears it.
  String? blueprintShown;

  /// The whole game's unlock graph: which cards the Lexikon lists.
  late final GameReach game = GameReach.of(content);

  /// "Vyrob ve velkém": opens the Factory with this machine picked.
  void Function(String machine)? onMakeBig;

  /// A released machine with a recipe from [card] (reaction or process).
  String? machineFor(Card card) {
    for (final m in content.machines.values) {
      if (m.chapter > content.releasedChapters) continue;
      for (final r in m.recipes) {
        if (card.rx.contains(r.rx) || (r.process != null && r.process == card.process)) return m.id;
      }
    }
    return null;
  }

  /// Big Show: the XXL version of the experiment (DECISIONS §2.1).
  bool bigShow = false;

  /// Today's unknown sample, while the detective table is open (§14 M5).
  UnknownPuzzle? unknown;

  /// Tests already run on it, and the last answer (null = none yet).
  final Set<String> unknownTestsRun = {};
  bool? unknownRight;

  /// The bottle the burette was filled from.
  String? buretteBottle;

  /// Doses let out of the burette in this experiment (shown on its scale).
  double buretteUsed = 0;

  /// Equipment in the drawer: lab glass comes from the Glassworks (§6.2).
  bool inDrawer(String equipmentId) {
    final q = content.equipment[equipmentId];
    return q != null && (q.storage == null || progress.samples.contains(q.storage));
  }

  final List<TableVessel> vessels = [];
  int _nextId = 1;

  bool goggles = false;
  LabTool tool = LabTool.none;
  String? heldBottle;
  double? burnerX;
  int burnerLevel = 0;
  bool splintLit = false;

  /// The tripod stands over the burner when placed (§6.2).
  bool tripod = false;

  /// Hourglass: time on the table runs [Tuning.hourglassSpeed] times faster.
  bool fastTime = false;

  /// Bottles to try, highlighted on the shelf after "Vyzkoušej" on a card
  /// that has no catalogue experiment.
  Set<String> suggested = {};

  /// Called when a journal page or a card was added (to save progress).
  VoidCallback? onJournal;

  /// Called when an experiment was won (the app's core action).
  VoidCallback? onExperimentDone;

  ExperimentTracker? tracker;

  /// Set when an experiment was won; the UI shows the result.
  ExperimentResult? result;
  ExperimentResult? _pending;
  double _pendingIn = 0;

  /// Seconds between winning and showing the result.
  static const resultDelay = 2.5;

  /// The Big Show is the effect itself: it plays longer before the result.
  static const showResultDelay = 6.0;
  MascotLine? line = const SimpleLine('welcome');
  final List<LabFx> _fx = [];

  /// Effects since the last call.
  List<LabFx> drainFx() {
    final out = List.of(_fx);
    _fx.clear();
    return out;
  }

  List<Reagent> shelf(Shelf s) =>
      content.reagents.values.where((r) => r.shelf == s && onShelf(r)).toList();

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

  /// The catalogue experiment that unlocks [cardId], if any.
  Experiment? experimentFor(String cardId) {
    for (final x in content.experiments.values) {
      if (x.rewardCards.contains(cardId) && experimentOpen(x) && !experimentPaid(x)) return x;
    }
    return null;
  }

  /// "Vyzkoušej" on a Lexikon card (§6.6): the matching experiment, or a
  /// free table with the bottles that hold the reactants highlighted.
  void tryCard(String cardId) {
    final x = experimentFor(cardId);
    if (x != null) {
      startExperiment(x.id);
      return;
    }
    freeTable();
    final card = content.cards[cardId];
    if (card == null) return;
    final needs = <String>{};
    var heat = false;
    for (final id in card.rx) {
      final r = content.reactions[id];
      if (r == null) continue;
      if (reach.reactions.contains(id)) {
        needs.addAll(r.equation.left.map((t) => t.id));
      } else if (reach.reactions.contains('$id:reverse')) {
        // Soda water: only the backward direction runs in the LAB.
        needs.addAll(r.equation.right.map((t) => t.id));
      } else {
        continue;
      }
      needs.addAll(r.conditions.catalysts);
      heat |= r.conditions.temp != TempLevel.room || r.conditions.ignite;
    }
    for (final d in content.detections) {
      if (d.card == cardId) needs.addAll(d.needs);
    }
    needs.remove('o2');
    // A reactant no bottle holds (copper hydroxide…) is made first: add the
    // reactants of the reactions that produce it, two levels deep.
    final inBottles = {
      for (final b in content.reagents.values)
        if (onShelf(b)) ...b.perDose.keys,
    };
    for (var depth = 0; depth < 2; depth++) {
      for (final id in needs.where((n) => !inBottles.contains(n)).toList()) {
        for (final r in content.reactions.values) {
          if (reach.reactions.contains(r.id) && r.equation.right.any((t) => t.id == id)) {
            needs.addAll(r.equation.left.map((t) => t.id));
            break;
          }
        }
      }
    }
    needs.remove('o2');
    suggested = {
      for (final b in shelf(Shelf.kitchen) + shelf(Shelf.school))
        if (b.perDose.keys.any((k) => k != 'h2o' && needs.contains(k))) b.id,
    };
    placeVessel('eq.beaker', 640);
    if (heat) burnerX = 900;
    say(goggles ? const SimpleLine('pickBottle') : const SimpleLine('goggles'));
  }

  /// Opens a catalogue experiment with its table ready (§6.6 "Vyzkoušej").
  void startExperiment(String id, {bool show = false}) {
    final x = content.experiments[id]!;
    _clear();
    tracker = ExperimentTracker(x);
    bigShow = show;
    if (show) progress.shows.add(id);
    final vesselIds = x.equipment.where((e) => content.equipment[e]!.isVessel).toList();
    final copies = const {'colors', 'papers', 'flames'}.contains(x.success.event)
        ? (x.success.count ?? 1)
        : 1;
    final total = vesselIds.length * copies;
    var slot = 0;
    for (final e in vesselIds) {
      for (var k = 0; k < copies; k++) {
        final pos = 520 + (slot - (total - 1) / 2) * (show ? 420 : 150);
        placeVessel(e, pos.toDouble());
        slot++;
      }
    }
    // Experiments with an irritating gas stand in the fume hood (§6.8).
    final hood = content.reactions[x.success.rx]?.conditions.hood ?? false;
    if (x.equipment.contains('eq.burner')) burnerX = hood ? 1460 : 1040;
    if (x.equipment.contains('eq.tripod')) tripod = true;
    // Without a burner, vessels of a hood experiment start in the hood.
    if (hood && burnerX == null) {
      var i = 0;
      for (final tv in vessels) {
        tv.x = LabLayout.hoodLeft + 100 + 150.0 * i++;
      }
    }
    // Vessels that heat on the tripod start on it; tongs wait next to the
    // flame, side by side when there are several (flame colours).
    var held = 0;
    for (final tv in vessels) {
      if (burnerX == null) continue;
      if (tv.equipment.heat == 'stand' && !vessels.any((o) => o != tv && o.x == burnerX)) {
        tv.x = burnerX!;
      } else if (tv.equipment.heat == 'flame') {
        tv.x = burnerX! - 220 - 150.0 * held++;
      }
    }
    _layout();
    say(goggles ? const SimpleLine('pickBottle') : const SimpleLine('goggles'));
  }

  void _clear() {
    vessels.clear();
    _pending = null;
    burnerX = null;
    burnerLevel = 0;
    splintLit = false;
    tripod = false;
    fastTime = false;
    suggested = {};
    heldBottle = null;
    tool = LabTool.none;
    result = null;
    bigShow = false;
    buretteBottle = null;
    buretteUsed = 0;
    unknown = null;
    unknownTestsRun.clear();
    unknownRight = null;
  }

  /// Opens the detective table with the unknown sample of [day].
  void startUnknown(DateTime day) {
    _clear();
    tracker = null;
    unknown = UnknownPuzzle.forDay(content, day, shelfIds);
    say(goggles ? const SimpleLine('unknown') : const SimpleLine('goggles'));
  }

  bool get unknownSolvedToday => unknown != null && progress.unknownsSolved.contains(unknown!.seed);

  /// Runs one test on the sample: the real chemistry, on the table.
  void runUnknownTest(UnknownTest t) {
    final u = unknown;
    if (u == null || unknownTestsRun.contains(t.id)) return;
    if (!goggles) {
      say(const SimpleLine('goggles'));
      return;
    }
    final slot = unknownTestsRun.length;
    unknownTestsRun.add(t.id);
    final x = 380.0 + slot * 150;
    final sample = content.reagents[u.answer]!;
    final water = content.reagents['bottle.voda']!;
    switch (t.kind) {
      case 'flame':
        burnerX = math.min(x, LabLayout.hoodLeft - 80);
        burnerLevel = 3;
        final v = placeVessel('eq.crucible', burnerX!)!;
        v.vessel.addReagent(sample, 1);
      case 'paper':
        final v = placeVessel('eq.test_tube', x)!;
        v.vessel
          ..addReagent(sample, 1)
          ..addReagent(water, 1);
        v.paperPh = phStep(v.vessel, content.chemData);
        v.paperFor = 1e9; // stays for the detective
      default:
        final v = placeVessel('eq.test_tube', x)!;
        v.vessel
          ..addReagent(sample, 1)
          ..addReagent(water, 1)
          ..addReagent(content.reagents[t.bottle]!, 1);
        _fx.add(LabFx(v.id, kind: 'add'));
    }
    _layout();
    notifyListeners();
  }

  /// The child names the sample.
  void answerUnknown(String bottle) {
    final u = unknown;
    if (u == null) return;
    unknownRight = bottle == u.answer;
    if (unknownRight!) {
      progress.unknownsSolved.add(u.seed);
      onJournal?.call();
    }
    say(SimpleLine(unknownRight! ? 'unknownRight' : 'unknownWrong'));
  }

  /// Puts a vessel (or the burner) from the drawer on the table.
  TableVessel? placeVessel(String equipmentId, double x) {
    final eq = content.equipment[equipmentId];
    if (eq == null) return null;
    if (equipmentId == 'eq.burner' || equipmentId == 'eq.tripod') {
      // The tripod always stands over the burner; it brings one along.
      if (equipmentId == 'eq.tripod') tripod = true;
      if (equipmentId == 'eq.burner' || burnerX == null) {
        burnerX = x.clamp(LabLayout.sinkRight + 60, LabLayout.width - 60);
      }
      _layout();
      notifyListeners();
      return null;
    }
    if (equipmentId == 'eq.hourglass') {
      toggleHourglass();
      return null;
    }
    if (!eq.isVessel) {
      selectTool(switch (equipmentId) {
        'eq.spoon' => LabTool.spoon,
        'eq.dropper' => LabTool.dropper,
        'eq.rod' => LabTool.rod,
        'eq.splint' => LabTool.splint,
        'eq.balloon' => LabTool.balloon,
        'eq.thermometer' => LabTool.thermometer,
        'eq.ph_paper' => LabTool.paper,
        'eq.funnel' => LabTool.funnel,
        'eq.burette' => LabTool.burette,
        'eq.distillation' => LabTool.distillation,
        _ => LabTool.none,
      });
      return null;
    }
    final vessel = Vessel(
      capacityMl: eq.capacityMl! * (bigShow ? Tuning.showDoses : 1),
      coolingTauS: eq.heat == 'burner' ? Tuning.coolingTauS : Tuning.smallCoolingTauS,
    );
    if (equipmentId == 'eq.hofmann') vessel.closure = Closure.closed; // gases stay in the arms
    final v = TableVessel(_nextId++, eq, vessel, x)..scale = bigShow ? Tuning.showScale : 1;
    vessels.add(v);
    _layout();
    notifyListeners();
    return v;
  }

  /// Notation level 0–3 for every equation (§3).
  /// A store product was bought or restored: the full game or one pack.
  void own(String product) {
    if (FreeTier.isFull(product)) {
      progress.fullGame = true;
    } else if (Pack.ofProduct(product) case final p?) {
      progress.packs.add(p.name);
    }
    notifyListeners();
  }

  /// The style the pictures are drawn in: the chosen one while the styles
  /// pack is owned, otherwise the free flat style.
  ArtStyle get artStyle {
    final s = ArtStyle.parse(progress.style);
    return s.free || owns(Pack.styles) ? s : ArtStyle.flat;
  }

  void setStyle(ArtStyle s) {
    progress.style = s.dir;
    notifyListeners();
  }

  void setNotation(int level) {
    progress.notation = level.clamp(0, 3);
    notifyListeners();
  }

  void toggleHourglass() {
    if (!fastTime && tracker != null && !tracker!.allows((s) => s is HourglassStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    fastTime = !fastTime;
    if (fastTime) tracker?.hourglass();
    say(SimpleLine(fastTime ? 'hourglassOn' : 'hourglassOff'));
  }

  bool _atBurner(TableVessel tv) =>
      burnerX != null && (tv.x - burnerX!).abs() < LabLayout.burnerReach;

  /// Burner level that reaches this vessel, by how it takes heat.
  int _heatLevel(TableVessel tv) {
    if (!_atBurner(tv)) return 0;
    return switch (tv.equipment.heat) {
      'stand' => tripod ? burnerLevel : 0,
      _ => burnerLevel,
    };
  }

  void _layout() {
    for (final tv in vessels) {
      tv.lift = tripod && _atBurner(tv) && tv.equipment.heat != 'flame' ? LabLayout.tripodLift : 0;
    }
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
    if (tool == LabTool.burette) {
      // Fill the burette; it then drips into the vessel tapped.
      buretteBottle = id;
      notifyListeners();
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
      case LabTool.balloon:
        _balloon(tv);
        return;
      case LabTool.thermometer:
        _thermometer(tv);
        return;
      case LabTool.paper:
        _paper(tv);
        return;
      case LabTool.funnel:
        _funnel(tv);
        return;
      case LabTool.burette:
        _burette(tv);
        return;
      case LabTool.distillation:
        _distil(tv);
        return;
      default:
    }
    if (tv.equipment.id == 'eq.hofmann' && heldBottle == null) {
      _switchCurrent(tv);
      return;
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
    final doses = (tool == LabTool.dropper ? 0.1 : 1.0) * (bigShow ? Tuning.showDoses : 1);
    if (!supply.canTake(bottle, doses)) return false;
    final v = tv.vessel;
    if (tv.equipment.solidsOnly) {
      if (bottle.perDose.keys.any(content.chemData.isLiquid)) {
        say(const SimpleLine('solidsOnly'));
        return false;
      }
      if (v.contents.values.fold(0.0, (a, b) => a + b) >= 1 - 1e-9) {
        say(const SimpleLine('full'));
        return false;
      }
    }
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
    tracker?.added(bottleId, tv.equipment.id, tv.id, bigShow ? doses / Tuning.showDoses : doses);
    if (!tv.bottles.contains(bottleId)) tv.bottles.add(bottleId);
    _fx.add(LabFx(tv.id, kind: 'add'));
    if ((tracker?.experiment.success.reverse ?? false) && v.temperature >= Tuning.hotC) {
      say(const SimpleLine('coolFirst'));
    }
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

  /// Puts the thermometer into a vessel, or takes it out.
  void _thermometer(TableVessel tv) {
    if (tv.thermometer) {
      tv.thermometer = false;
      notifyListeners();
      return;
    }
    if (tracker != null && !tracker!.allows((s) => s is MeasureStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    for (final o in vessels) {
      o.thermometer = false;
    }
    tv.thermometer = true;
    tracker?.measured(tv.equipment.id);
    notifyListeners();
  }

  /// Dips a fresh indicator paper: it shows the pH step on the colour scale.
  void _paper(TableVessel tv) {
    if (tracker != null && !tracker!.allows((s) => s is DipStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    final ph = tv.vessel.hasWater() ? phStep(tv.vessel, content.chemData) : null;
    tv.paperPh = ph;
    tv.paperFor = Tuning.paperSeconds;
    tracker?.dipped(tv.equipment.id, ph);
    _fx.add(LabFx(tv.id, kind: 'paper'));
    if (ph == null) say(const SimpleLine('paperDry'));
    notifyListeners();
  }

  void _funnel(TableVessel tv) {
    if (tracker != null && !tracker!.allows((s) => s is FunnelStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    tv.funnel = !tv.funnel;
    if (tv.funnel) tracker?.funnel(tv.equipment.id);
    notifyListeners();
  }

  /// One drop (0.1 dose) from the burette.
  void _burette(TableVessel tv) {
    final b = buretteBottle;
    if (b == null) {
      say(const SimpleLine('buretteEmpty'));
      return;
    }
    if (tracker != null && !tracker!.allows((s) => s is BuretteStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    final bottle = content.reagents[b]!;
    if (!supply.canTake(bottle, 0.1)) return;
    supply.take(bottle, 0.1);
    tv.vessel.addReagent(bottle, 0.1);
    buretteUsed += 0.1;
    tracker?.burette(b, tv.equipment.id, 0.1);
    if (!tv.bottles.contains(b)) tv.bottles.add(b);
    _fx.add(LabFx(tv.id, kind: 'add'));
    notifyListeners();
  }

  /// Puts the distillation apparatus on a vessel: a receiver stands next to it.
  void _distil(TableVessel tv) {
    if (tv.receiver != null) return;
    if (tracker != null && !tracker!.allows((s) => s is DistilStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    final r = placeVessel('eq.beaker', math.min(tv.x + 260, LabLayout.width - 80));
    if (r == null) return;
    tv.receiver = r.id;
    tracker?.distil(tv.equipment.id);
    notifyListeners();
  }

  void _switchCurrent(TableVessel tv) {
    if (!tv.current && tracker != null && !tracker!.allows((s) => s is CurrentStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    tv.current = !tv.current;
    if (tv.current) tracker?.current(tv.equipment.id);
    notifyListeners();
  }

  /// Gas doses in a vessel (Hofmann arms show hydrogen and oxygen).
  double gasAmount(TableVessel tv, String id) => tv.vessel.amount(id);

  /// Colour of the indicator paper for a pH step (universal indicator).
  String? paperColor(int ph) {
    for (final i in content.indicators) {
      if (i.id == 'ind.univerzalni') return i.colors[ph];
    }
    return null;
  }

  /// Puts a balloon on a narrow neck, or takes it off (gas then escapes).
  void _balloon(TableVessel tv) {
    final v = tv.vessel;
    if (v.closure == Closure.balloon) {
      v.closure = Closure.open;
      notifyListeners();
      return;
    }
    if (!{'eq.flask', 'eq.test_tube'}.contains(tv.equipment.id)) {
      say(const SimpleLine('balloonNo'));
      return;
    }
    if (tracker != null && !tracker!.allows((s) => s is BalloonStep)) {
      say(const SimpleLine('locked'));
      return;
    }
    v.closure = Closure.balloon;
    tracker?.balloon(tv.equipment.id);
    _fx.add(LabFx(tv.id, kind: 'balloon'));
    notifyListeners();
  }

  /// Moves a vessel; returns its clamped position.
  void moveVessel(int id, double x) {
    final tv = vesselById(id);
    if (tv == null) return;
    tv.x = x.clamp(40, LabLayout.width - 40);
    tv.lift = 0;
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
    if (target != null && tv.vessel.contents.isNotEmpty && target.equipment.solidsOnly) {
      say(const SimpleLine('solidsOnly'));
    } else if (target != null && tv.vessel.contents.isNotEmpty) {
      _pour(tv, target);
    }
    _layout();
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
      if (to.funnel && _staysOnFilter(e.key, from.vessel)) {
        to.filterCake[e.key] = (to.filterCake[e.key] ?? 0) + n;
        continue;
      }
      to.vessel.add(e.key, n);
    }
    if (to.funnel && to.filterCake.isNotEmpty) {
      for (final c in content.cards.values) {
        if (c.labEvent == 'filtered') _unlock(c.id);
      }
    }
    to.vessel.temperature = (to.vessel.temperature + from.vessel.temperature) / 2;
    to.watchNothing = 2.5;
    to.reactedDuringWatch = false;
    for (final b in from.bottles) {
      if (!to.bottles.contains(b)) to.bottles.add(b);
    }
    tracker?.poured(from.equipment.id, to.equipment.id);
    _fx.add(LabFx(to.id, kind: 'pour'));
  }

  /// Undissolved solids stay on the filter paper; solutions run through.
  bool _staysOnFilter(String id, Vessel from) {
    final s = content.substances[id];
    if (s != null) return s.isSolid && (s.soluble == Solubility.no || !from.hasWater());
    return content.materials[id]?.state == MatterState.s;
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
    // The hourglass runs the chemistry in ten small steps per frame.
    final steps = fastTime ? Tuning.hourglassSpeed.round() : 1;
    for (final tv in vessels.toList()) {
      final level = _heatLevel(tv);
      tv.inFlame = tv.equipment.heat == 'flame' && level > 0;
      final env = LabEnv(
        burnerLevel: level,
        inFlame: tv.inFlame,
        ignite: tv.igniteFor > 0,
        inHood: tv.x > LabLayout.hoodLeft,
        current: tv.current,
      );
      final boiledBefore = tv.vessel.exchange['h2o'] ?? 0;
      tv.igniteFor = math.max(0, tv.igniteFor - dt);
      tv.paperFor = math.max(0, tv.paperFor - dt);
      tv.recentGas.updateAll((_, t) => t + dt);
      final soap = tv.vessel.amount('mat.saponat') > 0;
      final kind = tv.equipment.id;
      for (var k = 0; k < steps; k++) {
        for (final e in engine.step(tv.vessel, dt, env)) {
          _fx.add(LabFx(tv.id, event: e));
          switch (e) {
            case ReactionProgressed(:final rx, :final reverse):
              tv.reactedDuringWatch = true;
              tracker?.reacted(tv.id, reverse ? '$rx:reverse' : rx);
            case Discovered(:final rx):
              if (_unlock(content.reactions[rx]?.card)) changed = true;
              if (tracker == null) _journalDiscovery(tv, rx);
              if (content.reactions[rx]?.blueprint != null) {
                // From the test tube to the factory (§14 M4).
                blueprintShown = rx;
                onBlueprint?.call(rx);
                say(const SimpleLine('blueprint'));
              }
            case GasEvolved(:final substance, :final amount, :final inLiquid):
              if (inLiquid && soap) tv.foamMl += amount * 160;
              tv.recentGas[substance] = 0;
              if (inLiquid) tv.seen.add(soap ? 'fx.foam' : 'fx.bubbles');
            case GasEscaped(:final substance):
              tv.recentGas[substance] = 0;
            case PrecipitateFormed():
              tv.seen.add('fx.precipitate');
            case Boiling():
              tv.seen.add('fx.boil');
            case EvaporatedDry():
              tracker?.dried(kind, tv.id);
              if (tv.vessel.contents.isNotEmpty) {
                tv.seen.add('fx.crystals');
                _fx.add(LabFx(tv.id, kind: 'crystals'));
                for (final c in content.cards.values) {
                  if (c.labEvent == 'dried' && _unlock(c.id)) changed = true;
                }
              }
            case ManualFx(:final fx):
              if (fx.type == 'flame') {
                tv.seen.add(fx.params['color'] == '#FFFFFF' ? 'fx.light' : 'fx.flame');
              }
              if (fx.type == 'bang') tv.seen.add('fx.bang');
            case HoodRequired():
              if (line is! SimpleLine || (line as SimpleLine).key != 'hood') {
                say(const SimpleLine('hood'));
              }
            case Alarm(:final rx):
              _alarm(tv, rx);
              changed = true;
            default:
          }
        }
        if (!vessels.contains(tv) || tracker == null && result != null) break;
      }
      // Distillation: the steam condenses in the receiver.
      final boiled = (tv.vessel.exchange['h2o'] ?? 0) - boiledBefore;
      final rec = tv.receiver == null ? null : vesselById(tv.receiver!);
      if (rec != null && boiled > 0) {
        rec.vessel.add('h2o', boiled);
        tv.vessel.exchange['h2o'] = boiledBefore;
        if (rec.vessel.amount('h2o') >= 1) {
          for (final c in content.cards.values) {
            if (c.labEvent == 'distilled' && _unlock(c.id)) changed = true;
          }
        }
      }
      // Flame test: a metal salt in the flame colours it (§6.4).
      tv.flameColor = tv.inFlame ? _flameColor(tv.vessel) : null;
      if (tv.flameColor != null) {
        tracker?.flames.add(tv.flameColor!);
        tv.seen.add('fx.flame');
        for (final c in content.cards.values) {
          if (c.labEvent == 'flame_test' && _unlock(c.id)) changed = true;
        }
      }
      if (tv.vessel.temperature >= Tuning.hotC || tv.inFlame) tracker?.heated(kind);
      if (tv.inFlame) tracker?.flamed(kind);
      if (tv.vessel.closure == Closure.balloon && _gasIn(tv) > 0.05) tv.seen.add('fx.balloon');
      final seenBefore = progress.seen.length;
      progress.seen.addAll(tv.vessel.contents.keys);
      if (progress.seen.length > seenBefore) changed = true;
      final color = liquidColor(tv.vessel, data);
      if (color != null) tv.seen.add('fx.color');
      for (final d in content.detections) {
        if (color == d.color && d.needs.every(tv.vessel.contents.containsKey) && _unlock(d.card)) {
          changed = true;
        }
      }
      tv.foamMl = math.max(0, tv.foamMl - dt * 4);
      final w = tv.watchNothing;
      if (w != null) {
        if (indicatorColor(tv.vessel, data) != null || color != null) {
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

  /// The flame colour of the first metal in the vessel that has one.
  String? _flameColor(Vessel v) {
    final colors = content.familyTables.flameColors;
    for (final id in v.contents.keys) {
      final s = content.substances[id];
      final cation = s?.aq?.cation;
      final el = cation == null ? null : cationElement(cation);
      if (el != null && colors.containsKey(el)) return colors[el];
    }
    return null;
  }

  /// Gas doses held in the vessel (a balloon inflates with it).
  double _gasIn(TableVessel tv) {
    var n = 0.0;
    tv.vessel.contents.forEach((id, a) {
      if (content.substances[id]?.state == MatterState.g) n += a;
    });
    return n;
  }

  double gasIn(TableVessel tv) => _gasIn(tv);

  bool _unlock(String? card) {
    if (card == null || !content.cards.containsKey(card)) return false;
    final added = progress.cards.add(card);
    if (added) onJournal?.call();
    return added;
  }

  void _journalDiscovery(TableVessel tv, String rx) {
    progress.journal.add(
      JournalEntry(
        date: DateTime.now(),
        reactions: [rx],
        bottles: List.of(tv.bottles),
        seen: tv.seen.toList(),
      ),
    );
    onJournal?.call();
  }

  void _alarm(TableVessel tv, String rx) {
    tv.vessel.clear();
    tv.foamMl = 0;
    tracker = null;
    final id = content.reactions[rx]!.card;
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
        final key = s.reverse ? '${s.rx}:reverse' : s.rx;
        for (final tv in vessels) {
          if (!(t.reactionsIn[tv.id]?.contains(key) ?? false)) continue;
          final ph = phStep(tv.vessel, data);
          if (s.phMax == null || (ph != null && ph <= s.phMax!)) won = true;
        }
      case 'detection':
        final d = content.detections.firstWhere((d) => d.id == s.detection);
        won = vessels.any((tv) => liquidColor(tv.vessel, data) == d.color);
      case 'colors':
        final colors = {for (final tv in vessels) indicatorColor(tv.vessel, data)}..remove(null);
        won = colors.length >= (s.count ?? 99);
      case 'dried':
        won = vessels.any(
          (tv) =>
              tv.equipment.id == s.vessel &&
              t.driedIds.contains(tv.id) &&
              !tv.vessel.hasWater() &&
              tv.vessel.amount(s.substance!) > 0,
        );
      case 'papers':
        won = t.papers.length >= (s.count ?? 99);
      case 'flames':
        won = t.flames.length >= (s.count ?? 99);
      case 'filtered':
        won = vessels.any(
          (tv) => tv.equipment.id == s.vessel && (tv.filterCake[s.substance] ?? 0) > 0,
        );
      case 'distilled':
        won = vessels.any((tv) {
          final r = tv.receiver == null ? null : vesselById(tv.receiver!);
          if (r == null || r.vessel.amount(s.substance!) < (s.min ?? 1)) return false;
          return r.vessel.contents.keys.every((k) => k == s.substance);
        });
      case 'balloon':
        won = vessels.any(
          (tv) =>
              tv.vessel.closure == Closure.balloon &&
              tv.vessel.amount(s.substance!) >= (s.min ?? 0),
        );
    }
    if (!won) return false;
    t.finished = true;
    final x = t.experiment;
    final stars = t.starsEarned;
    progress.recordStars(x.id, stars);
    progress.cards.addAll(x.rewardCards);
    final ran = <String>{for (final r in t.reactionsIn.values) ...r};
    progress.journal.add(
      JournalEntry(
        date: DateTime.now(),
        experiment: x.id,
        reactions: ran.toList(),
        bottles: List.of(t.bottlesUsed),
        seen: {for (final tv in vessels) ...tv.seen}.toList(),
        predicted: t.predictedOption,
        predictedRight: t.predictionRight,
        stars: stars,
      ),
    );
    // Let the effect play before the result covers the table.
    _pending = ExperimentResult(x.id, stars, x.rewardCards);
    _pendingIn = bigShow ? showResultDelay : resultDelay;
    say(const SimpleLine('success'));
    onExperimentDone?.call();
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
