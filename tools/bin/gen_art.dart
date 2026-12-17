// Generates look-curation candidates with FLUX.1-dev in ComfyUI on SPARK:
// every style x subject x seed from a spec file (plan §12, curated via an artifact).
//
// Run through the broker (it heartbeats and reports done/fail):
//   sparkctl exec chemomat comfyui 60 10 "chemomat art pilot" -- \
//     dart run chemomat_tools:gen_art tools/art/pilot.json
// A spec has either top-level `subjects` + `suffix`, or `groups` that each carry
// their own `subjects`, `suffix` and optional `width`/`height`.
// Outputs run/art/<spec>/<style>/[<group>/]<subject>-<seed>.png and skips files that exist,
// so a rerun after an interrupt continues. Last stdout line is the metrics JSON.
import 'dart:convert';
import 'dart:io';

import 'package:chemomat_tools/comfy.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: gen_art <spec.json> [--steps N]');
    exitCode = 64;
    return;
  }
  final specFile = File(args.first);
  final spec = jsonDecode(specFile.readAsStringSync()) as Map<String, Object?>;
  final si = args.indexOf('--steps');
  final steps = si >= 0 ? int.parse(args[si + 1]) : 28;
  final seeds = (spec['seeds'] as List).cast<int>();
  final styles = (spec['styles'] as Map).cast<String, String>();
  final groups = <String, Map<String, Object?>>{
    if (spec['groups'] case final Map<String, Object?> g)
      for (final e in g.entries) e.key: (e.value as Map).cast<String, Object?>()
    else
      '': {'suffix': spec['suffix'], 'subjects': spec['subjects']},
  };
  final name = specFile.uri.pathSegments.last.replaceAll('.json', '');
  final base = comfyBase();
  final client = HttpClient();
  var ok = 0, failed = 0, skipped = 0;

  for (final style in styles.entries) {
    for (final group in groups.entries) {
      final g = group.value;
      final suffix = g['suffix'] as String;
      final width = g['width'] as int? ?? 1024;
      final height = g['height'] as int? ?? 1024;
      final sub = group.key.isEmpty ? '' : '/${group.key}';
      final dir = Directory('run/art/$name/${style.key}$sub')..createSync(recursive: true);
      for (final subject in (g['subjects'] as Map).cast<String, String>().entries) {
        for (final seed in seeds) {
          final file = File('${dir.path}/${subject.key}-$seed.png');
          if (file.existsSync()) {
            skipped++;
            continue;
          }
          final prompt = '${subject.value}, ${style.value}, $suffix';
          try {
            final bytes = await renderFlux(
              client,
              base,
              prompt,
              seed: seed,
              steps: steps,
              width: width,
              height: height,
              prefix: 'chemomat_art',
            );
            file.writeAsBytesSync(bytes);
            ok++;
            stderr.writeln('ok ${style.key}$sub/${subject.key}-$seed');
          } catch (e) {
            failed++;
            stderr.writeln('FAILED ${style.key}$sub/${subject.key}-$seed: $e');
          }
        }
      }
    }
  }
  client.close();
  stdout.writeln(
    jsonEncode({
      'images': {'ok': ok, 'failed': failed, 'skipped': skipped},
    }),
  );
  exitCode = failed == 0 ? 0 : 1;
}
