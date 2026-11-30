// Writes molecules.json: the 2D drawing of every substance with a
// `pubchem_cid` (atoms with coordinates, bonds with their order), taken
// from PubChem's 2D conformer record. The molecule viewer in the Lexikon
// draws it (§14 M6); the validator checks the atoms against the formula.
//
//   dart run chemomat_tools:molecule_fetch [path/to/data]
import 'dart:convert';
import 'dart:io';

const _base = 'https://pubchem.ncbi.nlm.nih.gov/rest/pug';

Future<void> main(List<String> args) async {
  final dir = args.isEmpty ? 'packages/chem_content/data' : args.first;
  final subs = (jsonDecode(await File('$dir/substances.json').readAsString()) as List)
      .cast<Map<String, Object?>>();
  final elements =
      (jsonDecode(await File('$dir/elements.json').readAsString()) as Map)['elements'] as List;
  final symbol = {
    for (final e in elements.cast<Map<String, Object?>>()) e['z'] as int: e['symbol'] as String,
  };
  final client = HttpClient()..userAgent = 'chemomat-content-tool';
  final out = <Map<String, Object?>>[];
  var problems = 0;
  for (final s in subs) {
    final cid = s['pubchem_cid'] as int?;
    if (cid == null) continue;
    try {
      final j = await _json(client, '$_base/compound/cid/$cid/record/JSON?record_type=2d');
      final pc = ((j['PC_Compounds'] as List).first as Map).cast<String, Object?>();
      final atoms = (pc['atoms'] as Map).cast<String, Object?>();
      final aids = (atoms['aid'] as List).cast<int>();
      final zs = (atoms['element'] as List).cast<int>();
      final charges = {
        for (final c in (atoms['charge'] as List? ?? const []).cast<Map<String, Object?>>())
          c['aid'] as int: c['value'] as int,
      };
      final conf = (((pc['coords'] as List).first as Map)['conformers'] as List).first as Map;
      final xs = (conf['x'] as List).cast<num>();
      final ys = (conf['y'] as List).cast<num>();
      final index = {for (var i = 0; i < aids.length; i++) aids[i]: i};
      final bonds = pc['bonds'] as Map?;
      double r2(num v) => (v * 100).round() / 100;
      out.add({
        'id': s['id'],
        'cid': cid,
        'atoms': [
          for (var i = 0; i < aids.length; i++)
            [symbol[zs[i]], r2(xs[i]), r2(ys[i]), if (charges[aids[i]] != null) charges[aids[i]]],
        ],
        'bonds': bonds == null
            ? []
            : [
                for (var i = 0; i < (bonds['aid1'] as List).length; i++)
                  // Ionic "bonds" (order 7) are left out: salts are drawn as ions.
                  if ((bonds['order'] as List)[i] as int <= 3)
                    [
                      index[(bonds['aid1'] as List)[i]],
                      index[(bonds['aid2'] as List)[i]],
                      (bonds['order'] as List)[i],
                    ],
              ],
      });
      stdout.writeln('${s['id']}: CID $cid, ${aids.length} atoms');
    } catch (e) {
      stderr.writeln('${s['id']}: $e');
      problems++;
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  client.close();
  // One molecule per line keeps diffs readable.
  final source =
      'PubChem 2D conformers (pubchem.ncbi.nlm.nih.gov), fetched '
      '${DateTime.now().toIso8601String().substring(0, 10)} by tools/bin/molecule_fetch.dart';
  final body = [for (final m in out) '    ${jsonEncode(m)}'].join(',\n');
  await File(
    '$dir/molecules.json',
  ).writeAsString('{\n  "source": ${jsonEncode(source)},\n  "molecules": [\n$body\n  ]\n}\n');
  stdout.writeln(problems == 0 ? 'ok, ${out.length} molecules' : '$problems problem(s)');
  if (problems > 0) exitCode = 1;
}

Future<Map<String, Object?>> _json(HttpClient c, String url) async {
  final req = await c.getUrl(Uri.parse(url));
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode} $url');
  return jsonDecode(body) as Map<String, Object?>;
}
