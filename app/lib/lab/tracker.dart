import 'package:chem_content/chem_content.dart';

/// Follows one catalogue experiment and ticks its steps from what happens on
/// the table (§6.6). Knows nothing about rendering.
class ExperimentTracker {
  ExperimentTracker(this.experiment);

  final Experiment experiment;

  /// (bottle, vessel kind, vessel id) → doses added.
  final Map<(String, String, int), double> _added = {};
  final Set<String> _stirred = {};
  final Set<String> _ignited = {};
  final Set<(String, String)> _poured = {};
  final Set<String> _heated = {};
  final Set<String> _flamed = {};
  final Set<String> _dried = {};
  final Set<String> _balloons = {};
  final Set<String> _measured = {};
  final Set<String> _dipped = {};
  final Set<String> _funnels = {};
  final Set<String> _distils = {};
  final Set<String> _currents = {};

  /// (bottle, vessel kind) → doses from the burette.
  final Map<(String, String), double> _burette = {};

  /// Flame colours seen in a flame test (success `flames`).
  final Set<String> flames = {};
  bool _hourglass = false;

  /// pH steps the indicator paper has shown (success `papers`).
  final Set<int> papers = {};

  /// Vessel ids that boiled dry since the start.
  final Set<int> driedIds = {};

  /// Bottles used, in order, for the journal.
  final List<String> bottlesUsed = [];

  /// Reactions that ran in each vessel since the start.
  final Map<int, Set<String>> reactionsIn = {};

  int? predictionChoice;
  bool finished = false;

  List<ExperimentStep> get steps => experiment.steps;

  int get predictIndex => steps.indexWhere((s) => s is PredictStep);

  bool isDone(int i) => switch (steps[i]) {
    AddStep(:final what, :final to, :final min) => _added.entries.any(
      (e) => e.key.$1 == what && e.key.$2 == to && e.value >= min - 1e-9,
    ),
    StirStep(:final vessel) => _stirred.contains(vessel),
    IgniteStep(:final vessel) => _ignited.contains(vessel),
    PourStep(:final from, :final to) => _poured.contains((from, to)),
    HeatStep(:final vessel) => _heated.contains(vessel),
    DryStep(:final vessel) => _dried.contains(vessel),
    FlameStep(:final vessel) => _flamed.contains(vessel),
    BalloonStep(:final vessel) => _balloons.contains(vessel),
    HourglassStep() => _hourglass,
    MeasureStep(:final vessel) => _measured.contains(vessel),
    DipStep(:final vessel) => _dipped.contains(vessel),
    FunnelStep(:final vessel) => _funnels.contains(vessel),
    DistilStep(:final vessel) => _distils.contains(vessel),
    CurrentStep(:final vessel) => _currents.contains(vessel),
    BuretteStep(:final what, :final to, :final min) => (_burette[(what, to)] ?? 0) >= min - 1e-9,
    PredictStep() => predictionChoice != null,
  };

  /// The prediction is asked when every step before it is done (§6.7).
  bool get wantsPrediction {
    final p = predictIndex;
    if (p < 0 || predictionChoice != null) return false;
    for (var i = 0; i < p; i++) {
      if (!isDone(i)) return false;
    }
    return true;
  }

  /// Steps after the prediction stay locked until it is answered.
  bool get lockedAfterPrediction => predictIndex >= 0 && predictionChoice == null;

  /// Whether adding [bottle] is allowed now (only the step after an
  /// unanswered prediction is held back).
  bool allowsAdd(String bottle) {
    if (!lockedAfterPrediction) return true;
    for (var i = predictIndex + 1; i < steps.length; i++) {
      final s = steps[i];
      if (s is AddStep && s.what == bottle) {
        // Allowed if the same bottle is also needed before the prediction and not done yet.
        for (var j = 0; j < predictIndex; j++) {
          final b = steps[j];
          if (b is AddStep && b.what == bottle && !isDone(j)) return true;
        }
        return false;
      }
    }
    return true;
  }

  bool get allowsIgnite => allows((s) => s is IgniteStep);

  /// Whether an action of a kind is allowed now: held back only when a step
  /// of that kind waits after an unanswered prediction.
  bool allows(bool Function(ExperimentStep) isKind) {
    if (!lockedAfterPrediction) return true;
    for (var i = 0; i < predictIndex; i++) {
      if (isKind(steps[i]) && !isDone(i)) return true;
    }
    for (var i = predictIndex + 1; i < steps.length; i++) {
      if (isKind(steps[i])) return false;
    }
    return true;
  }

  void added(String bottle, String vesselKind, int vesselId, double doses) {
    final k = (bottle, vesselKind, vesselId);
    _added[k] = (_added[k] ?? 0) + doses;
    if (!bottlesUsed.contains(bottle)) bottlesUsed.add(bottle);
  }

  void stirred(String vesselKind) => _stirred.add(vesselKind);
  void ignited(String vesselKind) => _ignited.add(vesselKind);
  void poured(String fromKind, String toKind) => _poured.add((fromKind, toKind));
  void heated(String vesselKind) => _heated.add(vesselKind);
  void flamed(String vesselKind) => _flamed.add(vesselKind);
  void balloon(String vesselKind) => _balloons.add(vesselKind);
  void hourglass() => _hourglass = true;
  void measured(String vesselKind) => _measured.add(vesselKind);
  void funnel(String vesselKind) => _funnels.add(vesselKind);
  void distil(String vesselKind) => _distils.add(vesselKind);
  void current(String vesselKind) => _currents.add(vesselKind);

  void burette(String bottle, String vesselKind, double doses) {
    _burette[(bottle, vesselKind)] = (_burette[(bottle, vesselKind)] ?? 0) + doses;
    if (!bottlesUsed.contains(bottle)) bottlesUsed.add(bottle);
  }

  void dipped(String vesselKind, int? ph) {
    _dipped.add(vesselKind);
    if (ph != null) papers.add(ph);
  }

  void dried(String vesselKind, int vesselId) {
    _dried.add(vesselKind);
    driedIds.add(vesselId);
  }

  /// The picked prediction option, for the journal.
  String? get predictedOption {
    final p = predictIndex;
    final c = predictionChoice;
    if (p < 0 || c == null) return null;
    return (steps[p] as PredictStep).options[c];
  }

  void reacted(int vesselId, String rx) => (reactionsIn[vesselId] ??= {}).add(rx);

  void predict(int choice) => predictionChoice = choice;

  bool get predictionRight {
    final p = predictIndex;
    if (p < 0) return false;
    return predictionChoice == (steps[p] as PredictStep).answer;
  }

  int get starsEarned => experiment.rewardStars + (predictionRight ? 1 : 0);

  bool get allStepsDone => List.generate(steps.length, isDone).every((d) => d);
}
