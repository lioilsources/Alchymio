import 'dart:convert';

import 'package:chem_core/chem_core.dart';

import 'content_models.dart';
import 'families.dart';
import 'molecule.dart';
import 'unknown.dart';

/// One problem found while loading or validating content.
class Issue {
  Issue(this.file, this.id, this.message);
  final String file;
  final String id;
  final String message;
  @override
  String toString() => '$file: $id: $message';
}

/// The data files the loader reads, in order.
const contentFiles = [
  'meta.json',
  'substances.json',
  'materials.json',
  'reagents.json',
  'reactions.json',
  'processes.json',
  'cards.json',
  'equipment.json',
  'experiments.json',
  'home.json',
  'elements.json',
  'machines.json',
  'factory.json',
  'indicators.json',
  'detections.json',
  'non_reactions.json',
  'forbidden.json',
  'families.json',
  'unknowns.json',
  'molecules.json',
];

/// All content, parsed. Malformed records are skipped and reported in
/// [loadIssues] so the validator can list every problem at once.
class ChemContent {
  ChemContent._(this.raw);

  /// Decoded JSON per file, kept for whole-text checks (forbidden words).
  final Map<String, Object?> raw;
  final List<Issue> loadIssues = [];

  int contentVersion = 0;

  /// Chapters in the released game (validator §11.6, §11.7).
  int releasedChapters = 3;
  final Map<String, Substance> substances = {};
  final Map<String, Material> materials = {};
  final Map<String, Reagent> reagents = {};
  final Map<String, Reaction> reactions = {};
  final Map<String, Process> processes = {};

  /// Reactions derived by rule families (§6.4 B), also in [reactions].
  final Map<String, String> familyOf = {};

  /// Reactivity series and flame colours (`families.json`).
  FamilyTables familyTables = const FamilyTables();

  /// The daily unknown sample: candidate bottles and tests (§14 M5).
  UnknownSetup unknowns = const UnknownSetup();

  /// Family pairs left out because a product is missing (validator §11.9).
  final List<String> familySkipped = [];
  final Map<String, Card> cards = {};
  final Map<String, Machine> machines = {};
  final Map<String, Equipment> equipment = {};
  final Map<String, Experiment> experiments = {};
  final Map<String, HomeGuide> homeGuides = {};
  FactoryData factory = FactoryData.empty();

  /// Substance id → 2D drawing from PubChem (molecule viewer, §14 M6).
  final Map<String, Molecule> molecules = {};

  /// Element symbol → names, in Z order.
  final Map<String, ElementInfo> elements = {};
  final List<Indicator> indicators = [];
  final List<Detection> detections = [];
  final List<NonReaction> nonReactions = [];
  List<String> forbiddenFormulas = [];
  List<String> forbiddenNames = [];

  /// Record id → file, for error messages.
  final Map<String, String> fileOf = {};

  /// Ids that appear more than once anywhere.
  final List<Issue> duplicates = [];

  /// Parses content from file name → JSON text.
  factory ChemContent.fromStrings(Map<String, String> files) {
    final raw = <String, Object?>{};
    final c = ChemContent._(raw);
    for (final name in contentFiles) {
      final text = files[name];
      if (text == null) {
        c.loadIssues.add(Issue(name, '-', 'file missing'));
        continue;
      }
      try {
        raw[name] = jsonDecode(text);
      } on FormatException catch (e) {
        c.loadIssues.add(Issue(name, '-', 'invalid JSON: ${e.message}'));
      }
    }
    c._parse();
    return c;
  }

  void _parse() {
    final meta = raw['meta.json'];
    if (meta is Map) {
      contentVersion = meta['content_version'] as int? ?? 0;
      releasedChapters = meta['released_chapters'] as int? ?? 3;
    }

    void each<T>(
      String file,
      T Function(Map<String, Object?>) parse,
      void Function(String id, T v) put,
    ) {
      final list = raw[file];
      if (list == null) return;
      if (list is! List) {
        loadIssues.add(Issue(file, '-', 'top level must be a list'));
        return;
      }
      for (final item in list) {
        final j = (item as Map).cast<String, Object?>();
        final id = j['id'] as String? ?? '?';
        try {
          final v = parse(j);
          if (fileOf.containsKey(id)) {
            duplicates.add(Issue(file, id, 'duplicate id (also in ${fileOf[id]})'));
          }
          fileOf[id] = file;
          put(id, v);
        } catch (e) {
          loadIssues.add(Issue(file, id, e.toString()));
        }
      }
    }

    each('substances.json', Substance.fromJson, (id, v) => substances[id] = v);
    each('materials.json', Material.fromJson, (id, v) => materials[id] = v);
    each('reagents.json', Reagent.fromJson, (id, v) => reagents[id] = v);
    each('reactions.json', Reaction.fromJson, (id, v) => reactions[id] = v);
    final un = raw['unknowns.json'];
    if (un is Map) unknowns = UnknownSetup.fromJson(un.cast<String, Object?>());
    final ft = raw['families.json'];
    if (ft is Map) familyTables = FamilyTables.fromJson(ft.cast<String, Object?>());
    final fam = deriveFamilies(substances, reactions.values, familyTables);
    for (final r in fam.reactions) {
      reactions[r.id] = r;
      fileOf[r.id] = 'families';
    }
    familyOf.addAll(fam.familyOf);
    familySkipped.addAll(fam.skipped);
    each('processes.json', Process.fromJson, (id, v) => processes[id] = v);
    each('cards.json', Card.fromJson, (id, v) => cards[id] = v);
    // Family cards list their derived reactions themselves.
    familyOf.forEach((rx, _) {
      final card = cards[reactions[rx]!.card];
      if (card != null && !card.rx.contains(rx)) card.rx.add(rx);
    });
    each('machines.json', Machine.fromJson, (id, v) => machines[id] = v);
    each('equipment.json', Equipment.fromJson, (id, v) => equipment[id] = v);
    each('experiments.json', Experiment.fromJson, (id, v) => experiments[id] = v);
    each('home.json', HomeGuide.fromJson, (id, v) => homeGuides[id] = v);
    final el = raw['elements.json'];
    if (el is Map) {
      for (final e in (el['elements'] as List? ?? const [])) {
        final info = ElementInfo.fromJson((e as Map).cast<String, Object?>());
        elements[info.symbol] = info;
      }
    }
    final mj = raw['molecules.json'];
    if (mj is Map) {
      for (final m in (mj['molecules'] as List? ?? const [])) {
        try {
          final mol = Molecule.fromJson((m as Map).cast<String, Object?>());
          molecules[mol.id] = mol;
        } catch (e) {
          loadIssues.add(Issue('molecules.json', '${(m as Map?)?['id']}', e.toString()));
        }
      }
    }
    final fj = raw['factory.json'];
    if (fj is Map) {
      try {
        factory = FactoryData.fromJson(fj.cast<String, Object?>());
      } catch (e) {
        loadIssues.add(Issue('factory.json', '-', e.toString()));
      }
    }
    each('indicators.json', Indicator.fromJson, (_, v) => indicators.add(v));
    each('detections.json', Detection.fromJson, (_, v) => detections.add(v));
    each('non_reactions.json', NonReaction.fromJson, (_, v) => nonReactions.add(v));

    final f = raw['forbidden.json'];
    if (f is Map) {
      forbiddenFormulas = ((f['formulas'] as List?) ?? const []).cast<String>();
      forbiddenNames = ((f['names'] as List?) ?? const []).cast<String>();
    }
  }

  /// The chemistry view used by the engine.
  ChemData get chemData => ChemData(
    substances: substances,
    materials: materials,
    reactions: reactions.values.toList(),
    indicators: indicators,
    detections: detections,
    nonReactions: nonReactions,
  );
}
