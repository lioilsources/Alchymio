import 'package:chem_core/chem_core.dart';

Map<String, String> _l10n(Object? v, String key) {
  if (v is! Map) throw RecordException('field "$key" must be {cs, en}');
  return v.map((k, val) => MapEntry(k as String, val as String));
}

String _str(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v is! String) throw RecordException('field "$key" missing or not a String');
  return v;
}

/// A Lexikon card (§7). Texts for the "why" depths arrive in M2.
class Card {
  Card({
    required this.id,
    required this.type,
    required this.kidName,
    required this.name,
    this.rx = const [],
    this.process,
    this.simplification,
    this.reviewed = false,
  });
  final String id;
  final String type;
  final L10n kidName;
  final L10n name;
  final List<String> rx;
  final String? process;

  /// What the game simplifies, stated openly (U1).
  final L10n? simplification;
  final bool reviewed;

  static const types = {'spell', 'warning', 'process'};

  factory Card.fromJson(Map<String, Object?> j) => Card(
    id: _str(j, 'id'),
    type: _str(j, 'type'),
    kidName: _l10n(j['kid_name'], 'kid_name'),
    name: _l10n(j['name'], 'name'),
    rx: ((j['rx'] as List<Object?>?) ?? const []).cast<String>().toList(),
    process: j['process'] as String?,
    simplification: j['simplification'] == null
        ? null
        : _l10n(j['simplification'], 'simplification'),
    reviewed: j['reviewed'] as bool? ?? false,
  );
}

/// A Factory recipe: a reaction (optionally in reverse) or a process.
class Recipe {
  Recipe({this.rx, this.process, this.reverse = false, required this.cycle});
  final String? rx;
  final String? process;
  final bool reverse;
  final int cycle;

  factory Recipe.fromJson(Map<String, Object?> j) {
    final rx = j['rx'] as String?;
    final process = j['process'] as String?;
    if ((rx == null) == (process == null)) {
      throw RecordException('recipe needs exactly one of "rx" or "process"');
    }
    return Recipe(
      rx: rx,
      process: process,
      reverse: j['dir'] == 'reverse',
      cycle: j['cycle'] as int? ?? 20,
    );
  }
}

/// A Factory machine (§5.4). Ports, power and cost arrive in M3.
class Machine {
  Machine({
    required this.id,
    required this.names,
    required this.size,
    required this.caps,
    required this.chapter,
    required this.recipes,
  });
  final String id;
  final L10n names;
  final (int, int) size;
  final Set<String> caps;
  final int chapter;
  final List<Recipe> recipes;

  factory Machine.fromJson(Map<String, Object?> j) {
    final size = (j['size'] as List<Object?>).cast<int>();
    return Machine(
      id: _str(j, 'id'),
      names: _l10n(j['names'], 'names'),
      size: (size[0], size[1]),
      caps: ((j['caps'] as List<Object?>?) ?? const []).cast<String>().toSet(),
      chapter: j['chapter'] as int,
      recipes: ((j['recipes'] as List<Object?>?) ?? const [])
          .map((r) => Recipe.fromJson((r as Map).cast<String, Object?>()))
          .toList(),
    );
  }
}

/// Capabilities a machine needs to meet one set of conditions (§5.6).
/// `hood` is a LAB-only rule and maps to nothing.
Set<String> requiredCaps(Conditions c) => {
  if (c.medium == Medium.aq) 'liquid',
  if (c.temp == TempLevel.warm || c.temp == TempLevel.hot) 'heat',
  if (c.temp == TempLevel.flame) 'flame',
  if (c.temp == TempLevel.furnace) 'furnace',
  if (c.catalysts.isNotEmpty) 'catalyst_slot',
  if (c.ignite) 'ignite',
  if (c.current) 'current',
  if (c.pressure) 'pressure',
  if (c.melt) 'melt',
};
