import 'dart:convert';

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

  void recordStars(String experiment, int n) {
    if (n > (stars[experiment] ?? 0)) stars[experiment] = n;
  }

  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  String toJson() => jsonEncode({
    'schema': schema,
    'stars': stars,
    'cards': cards.toList()..sort(),
    'discovered': discovered.toList()..sort(),
  });

  factory ProgressStore.fromJson(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    final p = ProgressStore();
    if (j['schema'] != schema) return p; // migrations start with the first release (§9)
    (j['stars'] as Map? ?? const {}).forEach((k, v) => p.stars[k as String] = v as int);
    p.cards.addAll(((j['cards'] as List?) ?? const []).cast<String>());
    p.discovered.addAll(((j['discovered'] as List?) ?? const []).cast<String>());
    return p;
  }
}
