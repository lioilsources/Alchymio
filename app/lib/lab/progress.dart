import 'dart:convert';

import 'package:chem_content/chem_content.dart';

/// One page of the lab journal (§6.7). Filled in by the LAB; the child may
/// add a drawing. Equations are stored as reaction ids and drawn at the
/// current notation level when the page is shown.
class JournalEntry {
  JournalEntry({
    required this.date,
    this.experiment,
    this.reactions = const [],
    this.bottles = const [],
    this.seen = const [],
    this.predicted,
    this.predictedRight,
    this.stars = 0,
    List<List<double>>? drawing,
  }) : drawing = drawing ?? [];

  final DateTime date;

  /// Catalogue experiment, or null for a discovery at the free table.
  final String? experiment;

  /// Reaction ids that ran (`id:reverse` for the backward direction).
  final List<String> reactions;
  final List<String> bottles;

  /// Picture ids of what was seen (`fx.foam`, `fx.bubbles`, …).
  final List<String> seen;

  /// The prediction option picked and whether it was right.
  final String? predicted;
  final bool? predictedRight;
  final int stars;

  /// Strokes of the child's drawing; each is x0, y0, x1, y1, … in 0–1.
  final List<List<double>> drawing;

  Map<String, Object?> toJson() => {
    'date': date.toIso8601String(),
    'experiment': ?experiment,
    'reactions': reactions,
    'bottles': bottles,
    'seen': seen,
    'predicted': ?predicted,
    'predicted_right': ?predictedRight,
    'stars': stars,
    if (drawing.isNotEmpty)
      'drawing': [
        for (final s in drawing) [for (final v in s) double.parse(v.toStringAsFixed(3))],
      ],
  };

  factory JournalEntry.fromJson(Map<String, Object?> j) {
    List<String> list(String k) => ((j[k] as List?) ?? const []).cast<String>().toList();
    return JournalEntry(
      date: DateTime.parse(j['date'] as String),
      experiment: j['experiment'] as String?,
      reactions: list('reactions'),
      bottles: list('bottles'),
      seen: list('seen'),
      predicted: j['predicted'] as String?,
      predictedRight: j['predicted_right'] as bool?,
      stars: j['stars'] as int? ?? 0,
      drawing: [
        for (final s in (j['drawing'] as List? ?? const []))
          [for (final v in s as List) (v as num).toDouble()],
      ],
    );
  }
}

/// What the player has achieved. Saved as one versioned JSON (§9).
class ProgressStore {
  ProgressStore();

  static const schema = 1;

  /// Best stars per experiment.
  final Map<String, int> stars = {};

  /// Unlocked Lexikon cards.
  final Set<String> cards = {};

  /// Reactions seen at least once (shared with the engine).
  final Set<String> discovered = {};

  /// Substances and materials that have been in a vessel (Lexikon,
  /// periodic table §7.4).
  final Set<String> seen = {};

  /// Warehouse samples (≥ 10 packets) copied from the Factory: they put
  /// later bottles on the school shelf for good (§5.8).
  final Set<String> samples = {};

  /// Days (`yyyymmdd`) whose unknown sample was solved (§14 M5).
  final Set<int> unknownsSolved = {};

  /// Experiments whose Big Show was played (DECISIONS §2.1).
  final Set<String> shows = {};

  /// Factory unlocks some LAB experiments wait for (a biome: `map.mars`).
  final Set<String> unlocks = {};

  /// The full game was bought (§13). The store is asked again on Restore.
  bool fullGame = false;

  /// Packs bought one by one (`Pack.name`), owner 2026-12-17.
  final Set<String> packs = {};

  /// Notation level 0–3 (§3); default 1.
  int notation = 1;

  /// The picture style (`ArtStyle.dir`); the paid ones need the styles pack.
  String style = 'a-flat';

  final List<JournalEntry> journal = [];

  /// The Factory (`FactoryWorld.toJson`, every map) and when it was saved, for
  /// the offline catch-up (§5.11).
  Map<String, Object?>? factory;
  DateTime? factorySavedAt;

  void recordStars(String experiment, int n) {
    if (n > (stars[experiment] ?? 0)) stars[experiment] = n;
  }

  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  /// The Big Show opens with the star for a right prediction (DECISIONS §2.1).
  bool showUnlocked(Experiment x) => x.show && (stars[x.id] ?? 0) > x.rewardStars;

  String toJson() => jsonEncode({
    'schema': schema,
    'stars': stars,
    'cards': cards.toList()..sort(),
    'discovered': discovered.toList()..sort(),
    'seen': seen.toList()..sort(),
    'samples': samples.toList()..sort(),
    'shows': shows.toList()..sort(),
    'unlocks': unlocks.toList()..sort(),
    'unknowns_solved': unknownsSolved.toList()..sort(),
    'notation': notation,
    if (style != 'a-flat') 'style': style,
    if (fullGame) 'full_game': true,
    if (packs.isNotEmpty) 'packs': packs.toList()..sort(),
    'journal': [for (final e in journal) e.toJson()],
    'factory': ?factory,
    'factory_saved_at': ?factorySavedAt?.toIso8601String(),
  });

  factory ProgressStore.fromJson(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    final p = ProgressStore();
    if (j['schema'] != schema) return p; // migrations start with the first release (§9)
    (j['stars'] as Map? ?? const {}).forEach((k, v) => p.stars[k as String] = v as int);
    p.cards.addAll(((j['cards'] as List?) ?? const []).cast<String>());
    p.discovered.addAll(((j['discovered'] as List?) ?? const []).cast<String>());
    p.seen.addAll(((j['seen'] as List?) ?? const []).cast<String>());
    p.samples.addAll(((j['samples'] as List?) ?? const []).cast<String>());
    p.shows.addAll(((j['shows'] as List?) ?? const []).cast<String>());
    p.unlocks.addAll(((j['unlocks'] as List?) ?? const []).cast<String>());
    p.unknownsSolved.addAll(((j['unknowns_solved'] as List?) ?? const []).cast<int>());
    p.notation = ((j['notation'] as int?) ?? 1).clamp(0, 3);
    p.style = (j['style'] as String?) ?? 'a-flat';
    p.fullGame = j['full_game'] == true;
    p.packs.addAll(((j['packs'] as List?) ?? const []).cast<String>());
    p.factory = (j['factory'] as Map?)?.cast<String, Object?>();
    final at = j['factory_saved_at'] as String?;
    p.factorySavedAt = at == null ? null : DateTime.parse(at);
    for (final e in (j['journal'] as List? ?? const [])) {
      p.journal.add(JournalEntry.fromJson((e as Map).cast<String, Object?>()));
    }
    return p;
  }
}
