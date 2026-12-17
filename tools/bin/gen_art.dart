// Generates look-curation candidates in ComfyUI (Qwen-Image by default, see comfy.dart):
// every style x subject x seed from a spec file (plan §12, curated via an artifact).
//
// Run through the broker (it heartbeats and reports done/fail):
//   sparkctl exec chemomat comfyui 60 10 "chemomat art pilot" -- \
//     dart run chemomat_tools:gen_art tools/art/pilot.json
// A spec has either top-level `subjects` + `suffix`, or `groups` that each carry
// their own `subjects`, `suffix` and optional `width`/`height`.
// `--seeds N` renders only the first N seeds of the spec; `--model flux` picks FLUX.1-dev.
// Outputs run/art/<model>/<spec>/<style>/[<group>/]<subject>-<seed>.png and skips files that exist,
// so a rerun after an interrupt continues. Last stdout line is the metrics JSON.
import 'dart:convert';
import 'dart:io';

import 'package:chemomat_tools/comfy.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: gen_art <spec.json> [--model qwen|flux] [--steps N] [--seeds N]');
    exitCode = 64;
    return;
  }
  final specFile = File(args.first);
  final spec = jsonDecode(specFile.readAsStringSync()) as Map<String, Object?>;
  int? opt(String name) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? int.parse(args[i + 1]) : null;
  }

  final model = modelArg(args);
  final steps = opt('steps');
  final allSeeds = (spec['seeds'] as List).cast<int>();
  final seeds = allSeeds.take(opt('seeds') ?? allSeeds.length).toList();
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
      final dir = Directory('run/art/${model.name}/$name/${style.key}$sub')
        ..createSync(recursive: true);
      for (final subject in (g['subjects'] as Map).cast<String, String>().entries) {
        for (final seed in seeds) {
          final file = File('${dir.path}/${subject.key}-$seed.png');
          if (file.existsSync()) {
            skipped++;
            continue;
          }
          final prompt = '${subject.value}, ${style.value}, $suffix';
          try {
            final bytes = await renderImage(
              client,
              base,
              prompt,
              seed: seed,
              model: model,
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
