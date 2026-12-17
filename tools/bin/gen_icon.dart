// Generates app icon candidates in ComfyUI (Qwen-Image by default, see comfy.dart).
//
// Run through the broker (it heartbeats and reports done/fail):
//   sparkctl exec chemomat comfyui 20 10 "chemomat icon" -- \
//     dart run chemomat_tools:gen_icon --seeds 4 [--model flux]
// Outputs run/icon/<model>/candidate-<seed>.png. Last stdout line is the metrics JSON.
// COMFY_URL comes from the environment or .env (see .env.example).
import 'dart:convert';
import 'dart:io';

import 'package:chemomat_tools/comfy.dart';

const defaultPrompt =
    'Cute flat vector app icon for a kids chemistry game, centered on a smooth gradient '
    'background from teal (#4FC3A1) to deep blue (#2E3B55). A round-bottom glass flask with a '
    'happy cartoon face, filled with glowing green liquid, three bubbles rising from it and a '
    'tiny sparkle, chunky soft shapes, gentle shadow, bold simple silhouette readable at small '
    'size, generous padding, modern iOS app icon style, no text, no letters, no border, no frame';

Future<void> main(List<String> args) async {
  int opt(String name, int def) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? int.parse(args[i + 1]) : def;
  }

  final seeds = opt('seeds', 4);
  final first = opt('first-seed', 4201);
  final model = modelArg(args);
  final steps = opt('steps', model.defaultSteps);
  final pi = args.indexOf('--prompt');
  final prompt = pi >= 0 ? args[pi + 1] : defaultPrompt;
  final base = comfyBase();
  final out = Directory('run/icon/${model.name}')..createSync(recursive: true);
  final client = HttpClient();
  var ok = 0, failed = 0;

  for (var seed = first; seed < first + seeds; seed++) {
    try {
      final bytes = await renderImage(
        client,
        base,
        prompt,
        seed: seed,
        model: model,
        steps: steps,
        prefix: 'chemomat_icon',
      );
      File('${out.path}/candidate-$seed.png').writeAsBytesSync(bytes);
      ok++;
      stderr.writeln('ok seed $seed');
    } catch (e) {
      failed++;
      stderr.writeln('FAILED seed $seed: $e');
    }
  }
  client.close();
  stdout.writeln(
    jsonEncode({
      'images': {'ok': ok, 'failed': failed},
    }),
  );
  exitCode = ok > 0 ? 0 : 1;
}
