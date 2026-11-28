// Fills `hazards`, `pubchem_cid` and `source` in substances.json from PubChem
// and cross-checks each formula against PubChem's molecular formula.
//
//   dart run chemomat_tools:pubchem_fetch [path/to/substances.json] [--force]
//
// Only records with a `pubchem` query and an empty `source` are fetched,
// unless --force is given. Records with `hazards_manual: true` keep their
// hand-checked hazards (reason in `hazards_note`). GHS pictograms come from the first GHS
// classification block PubChem lists for the compound.
import 'dart:convert';
import 'dart:io';

import 'package:chem_core/chem_core.dart';

const _base = 'https://pubchem.ncbi.nlm.nih.gov/rest';

Future<void> main(List<String> args) async {
  final force = args.contains('--force');
  final path = args.firstWhere(
    (a) => !a.startsWith('--'),
    orElse: () => 'packages/chem_content/data/substances.json',
  );
  final file = File(path);
  final list = (jsonDecode(await file.readAsString()) as List<Object?>)
      .cast<Map<String, Object?>>();
  final client = HttpClient()..userAgent = 'chemomat-content-tool';
  final today = DateTime.now().toIso8601String().substring(0, 10);
  var problems = 0;

  for (final s in list) {
    final query = s['pubchem'] as String?;
    if (query == null) continue;
    if (!force && (s['source'] as String? ?? '').isNotEmpty) continue;
    try {
      final props = await _json(
        client,
        '$_base/pug/compound/name/${Uri.encodeComponent(query)}/property/MolecularFormula/JSON',
      );
      final p = ((props['PropertyTable'] as Map)['Properties'] as List).first as Map;
      final cid = p['CID'] as int;
      final pcFormula = p['MolecularFormula'] as String;
      final ours = Formula.parse(s['formula'] as String).composition;
      final theirs = Formula.parse(pcFormula.replaceAll(RegExp(r'[+-]\d*'), '')).composition;
      if (Formula.hillKey(ours) != Formula.hillKey(theirs)) {
        stderr.writeln('${s['id']}: formula ${s['formula']} != PubChem $pcFormula (CID $cid)');
        problems++;
        continue;
      }
      final manual = s['hazards_manual'] == true;
      final hazards = manual
          ? (s['hazards'] as List).cast<String>()
          : await _pictograms(client, cid);
      s['hazards'] = hazards;
      s['pubchem_cid'] = cid;
      s['source'] = manual
          ? 'PubChem CID $cid (vzorec, $today); GHS ručně, viz hazards_note'
          : 'PubChem CID $cid (vzorec a GHS, $today)';
      stdout.writeln('${s['id']}: CID $cid ${hazards.join(' ')}');
    } catch (e) {
      stderr.writeln('${s['id']}: $e');
      problems++;
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  client.close();
  await file.writeAsString('${const JsonEncoder.withIndent('  ').convert(list)}\n');
  stdout.writeln(problems == 0 ? 'ok' : '$problems problem(s)');
  if (problems > 0) exitCode = 1;
}

Future<Map<String, Object?>> _json(HttpClient c, String url) async {
  final req = await c.getUrl(Uri.parse(url));
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode} $url');
  return jsonDecode(body) as Map<String, Object?>;
}

/// Pictograms implied by hazard statements (GHS, CLP Annex V).
String? _pictogramFor(int h) {
  if ((h >= 200 && h <= 205) || h == 240) return 'GHS01';
  if ((h >= 220 && h <= 228) || (h >= 241 && h <= 261)) return 'GHS02';
  if (h >= 270 && h <= 272) return 'GHS03';
  if (h == 280 || h == 281) return 'GHS04';
  if (h == 290 || h == 314 || h == 318) return 'GHS05';
  if ({300, 301, 310, 311, 330, 331}.contains(h)) return 'GHS06';
  if ({302, 312, 332, 315, 317, 319, 335, 336}.contains(h)) return 'GHS07';
  if ({304, 334, 340, 341, 350, 351, 360, 361, 370, 371, 372, 373}.contains(h)) {
    return 'GHS08';
  }
  if ({400, 410, 411}.contains(h)) return 'GHS09';
  return null;
}

/// A hazard statement counts when at least half of the ECHA reports give it
/// (harmonised statements always count); a substance that most reports call
/// "not meeting GHS criteria" gets no pictograms.
Future<List<String>> _pictograms(HttpClient c, int cid) async {
  Map<String, Object?> view;
  try {
    view = await _json(c, '$_base/pug_view/data/compound/$cid/JSON?heading=GHS+Classification');
  } on HttpException {
    return const []; // no GHS classification on record
  }
  final record = view['Record'] as Map;
  final refs = {
    for (final r in (record['Reference'] as List? ?? const []))
      (r as Map)['ReferenceNumber']: r['SourceName'] as String? ?? '',
  };
  final infos = <Map<Object?, Object?>>[];
  void walk(Object? node) {
    if (node is Map) {
      for (final i in (node['Information'] as List? ?? const [])) {
        infos.add(i as Map);
      }
      node.values.forEach(walk);
    } else if (node is List) {
      node.forEach(walk);
    }
  }

  walk(record);
  String text(Map<Object?, Object?> i) =>
      (((i['Value'] as Map?)?['StringWithMarkup'] as List?) ?? const [])
          .map((x) => (x as Map)['String'] as String? ?? '')
          .join('\n');
  // Prefer the EU harmonised classification (CLP Annex VI); otherwise the
  // first ECHA C&L notification group.
  int? pick(bool Function(String) source) {
    for (final i in infos) {
      if (source(refs[i['ReferenceNumber']] ?? '') && i['Name'] == 'GHS Hazard Statements') {
        return i['ReferenceNumber'] as int;
      }
    }
    return null;
  }

  final ref =
      pick((s) => s.startsWith('Regulation (EC) No 1272/2008')) ?? pick((s) => s.contains('ECHA'));
  final pool = ref == null ? infos : infos.where((i) => i['ReferenceNumber'] == ref).toList();
  for (final i in pool.where((i) => i['Name'] == 'Note')) {
    final m = RegExp(r'does not meet GHS hazard criteria for ([\d.]+)%').firstMatch(text(i));
    if (m != null && double.parse(m.group(1)!) >= 50) return const [];
  }
  final marks = <String>{};
  for (final i in pool.where((i) => i['Name'] == 'GHS Hazard Statements')) {
    for (final line in text(i).split('\n')) {
      final m = RegExp(r'^H(\d{3})(?:\s*\(([\d.]+)%\))?').firstMatch(line.trim());
      if (m == null) continue;
      final pct = m.group(2) == null ? 100.0 : double.parse(m.group(2)!);
      if (pct < 50) continue;
      final g = _pictogramFor(int.parse(m.group(1)!));
      if (g != null) marks.add(g);
    }
  }
  // CLP precedence: the skull replaces the exclamation mark.
  if (marks.contains('GHS06')) marks.remove('GHS07');
  return marks.toList()..sort();
}
