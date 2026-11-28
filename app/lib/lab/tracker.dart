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

  bool get allowsIgnite => !lockedAfterPrediction;

  void added(String bottle, String vesselKind, int vesselId, double doses) {
    final k = (bottle, vesselKind, vesselId);
    _added[k] = (_added[k] ?? 0) + doses;
  }

  void stirred(String vesselKind) => _stirred.add(vesselKind);
  void ignited(String vesselKind) => _ignited.add(vesselKind);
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
