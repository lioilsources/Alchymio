// Generates app icon candidates with FLUX.1-dev in ComfyUI on SPARK.
//
// Run through the broker (it heartbeats and reports done/fail):
//   sparkctl exec chemomat comfyui 20 10 "chemomat icon" -- \
//     dart run chemomat_tools:gen_icon --seeds 4
// Outputs run/icon/candidate-<seed>.png. Last stdout line is the metrics JSON.
// COMFY_URL comes from the environment or .env (see .env.example).
import 'dart:convert';
import 'dart:io';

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
  final steps = opt('steps', 28);
  final pi = args.indexOf('--prompt');
  final prompt = pi >= 0 ? args[pi + 1] : defaultPrompt;
  final base =
      Platform.environment['COMFY_URL'] ?? _envFile()['COMFY_URL'] ?? 'http://localhost:8188';
  final out = Directory('run/icon')..createSync(recursive: true);
  final client = HttpClient();
  var ok = 0, failed = 0;

  for (var seed = first; seed < first + seeds; seed++) {
    try {
      final res = await _call(client, '$base/prompt', {
        'prompt': _workflow(seed, prompt, steps),
        'client_id': 'chemomat-icon',
      });
      if ((res['node_errors'] as Map?)?.isNotEmpty ?? false) {
        throw StateError('node_errors: ${res['node_errors']}');
      }
      final id = res['prompt_id'] as String;
      final deadline = DateTime.now().add(const Duration(minutes: 10));
      Map<String, Object?>? entry;
      while (DateTime.now().isBefore(deadline)) {
        final hist = await _call(client, '$base/history/$id', null);
        if (hist.containsKey(id)) {
          entry = (hist[id] as Map).cast<String, Object?>();
          break;
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (entry == null) throw StateError('render timeout');
      final status = (entry['status'] as Map?)?['status_str'];
      if (status == 'error') throw StateError(jsonEncode(entry['status']));
      final img = ((((entry['outputs'] as Map)['9'] as Map)['images'] as List).first as Map);
      final q = Uri(
        queryParameters: {
          'filename': img['filename'] as String,
          'subfolder': img['subfolder'] as String,
          'type': img['type'] as String,
        },
      ).query;
      final req = await client.getUrl(Uri.parse('$base/view?$q'));
      final resp = await req.close();
      final bytes = await resp.fold<List<int>>([], (a, b) => a..addAll(b));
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

Map<String, String> _envFile() {
  final f = File('.env');
  if (!f.existsSync()) return {};
  return {
    for (final line in f.readAsLinesSync())
      if (line.contains('=') && !line.trimLeft().startsWith('#'))
        line.substring(0, line.indexOf('=')).trim(): line.substring(line.indexOf('=') + 1).trim(),
  };
}

Map<String, Object?> _workflow(int seed, String prompt, int steps) => {
  '1': {
    'class_type': 'UNETLoader',
    'inputs': {'unet_name': 'flux1-dev.safetensors', 'weight_dtype': 'default'},
  },
  '2': {
    'class_type': 'DualCLIPLoader',
    'inputs': {
      'clip_name1': 'clip_l.safetensors',
      'clip_name2': 't5xxl_fp16.safetensors',
      'type': 'flux',
    },
  },
  '3': {
    'class_type': 'VAELoader',
    'inputs': {'vae_name': 'ae.safetensors'},
  },
  '4': {
    'class_type': 'CLIPTextEncode',
    'inputs': {
      'text': prompt,
      'clip': ['2', 0],
    },
  },
  '5': {
    'class_type': 'FluxGuidance',
    'inputs': {
      'conditioning': ['4', 0],
      'guidance': 3.5,
    },
  },
  '6': {
    'class_type': 'EmptySD3LatentImage',
    'inputs': {'width': 1024, 'height': 1024, 'batch_size': 1},
  },
  '7': {
    'class_type': 'KSampler',
    'inputs': {
      'model': ['1', 0],
      'positive': ['5', 0],
      'negative': ['5', 0],
      'latent_image': ['6', 0],
      'seed': seed,
      'steps': steps,
      'cfg': 1.0,
      'sampler_name': 'euler',
      'scheduler': 'simple',
      'denoise': 1.0,
    },
  },
  '8': {
    'class_type': 'VAEDecode',
    'inputs': {
      'samples': ['7', 0],
      'vae': ['3', 0],
    },
  },
  '9': {
    'class_type': 'SaveImage',
    'inputs': {
      'images': ['8', 0],
      'filename_prefix': 'chemomat_icon',
    },
  },
};

Future<Map<String, Object?>> _call(HttpClient c, String url, Object? body) async {
  final req = body == null ? await c.getUrl(Uri.parse(url)) : await c.postUrl(Uri.parse(url));
  if (body != null) {
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(body));
  }
  final res = await req.close();
  final text = await res.transform(utf8.decoder).join();
  if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}: $text');
  return jsonDecode(text) as Map<String, Object?>;
}
