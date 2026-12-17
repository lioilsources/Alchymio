// Shared ComfyUI client for the art tools: text-to-image on SPARK or the L40S.
// COMFY_URL comes from the environment or .env (see .env.example).
//
// Qwen-Image (Apache 2.0) is the default: its outputs may ship in the app and in
// paid content. FLUX.1-dev stays only for comparison; its non-commercial license
// makes production use unclear (docs/art-direction.md).
import 'dart:convert';
import 'dart:io';

enum ImageModel {
  qwen(20),
  flux(28);

  const ImageModel(this.defaultSteps);
  final int defaultSteps;

  static ImageModel parse(String name) =>
      values.firstWhere((m) => m.name == name, orElse: () => throw ArgumentError('model $name'));
}

/// The `--model` option of a tool's [args], Qwen-Image when absent.
ImageModel modelArg(List<String> args) {
  final i = args.indexOf('--model');
  return i >= 0 && i + 1 < args.length ? ImageModel.parse(args[i + 1]) : ImageModel.qwen;
}

/// Renders one image and returns the PNG bytes. Throws on node errors,
/// a failed render or a 10-minute timeout.
Future<List<int>> renderImage(
  HttpClient client,
  String base,
  String prompt, {
  required int seed,
  ImageModel model = ImageModel.qwen,
  int? steps,
  int width = 1024,
  int height = 1024,
  String prefix = 'chemomat',
}) async {
  final n = steps ?? model.defaultSteps;
  final workflow = switch (model) {
    ImageModel.qwen => qwenWorkflow(seed, prompt, n, width: width, height: height, prefix: prefix),
    ImageModel.flux => fluxWorkflow(seed, prompt, n, width: width, height: height, prefix: prefix),
  };
  final res = await comfyCall(client, '$base/prompt', {
    'prompt': workflow,
    'client_id': 'chemomat-art',
  });
  if ((res['node_errors'] as Map?)?.isNotEmpty ?? false) {
    throw StateError('node_errors: ${res['node_errors']}');
  }
  final id = res['prompt_id'] as String;
  final deadline = DateTime.now().add(const Duration(minutes: 10));
  Map<String, Object?>? entry;
  while (DateTime.now().isBefore(deadline)) {
    final hist = await comfyCall(client, '$base/history/$id', null);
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
  return resp.fold<List<int>>([], (a, b) => a..addAll(b));
}

/// The ComfyUI base URL from COMFY_URL in the environment or in .env.
String comfyBase() =>
    Platform.environment['COMFY_URL'] ?? envFile()['COMFY_URL'] ?? 'http://localhost:8188';

Map<String, String> envFile() {
  final f = File('.env');
  if (!f.existsSync()) return {};
  return {
    for (final line in f.readAsLinesSync())
      if (line.contains('=') && !line.trimLeft().startsWith('#'))
        line.substring(0, line.indexOf('=')).trim(): line.substring(line.indexOf('=') + 1).trim(),
  };
}

/// Qwen-Image fp8: 20 steps, cfg 2.5, AuraFlow shift 3.1 (measured on the L40S).
Map<String, Object?> qwenWorkflow(
  int seed,
  String prompt,
  int steps, {
  int width = 1024,
  int height = 1024,
  String prefix = 'chemomat',
}) => {
  '1': {
    'class_type': 'UNETLoader',
    'inputs': {'unet_name': 'qwen_image_fp8_e4m3fn.safetensors', 'weight_dtype': 'default'},
  },
  '2': {
    'class_type': 'CLIPLoader',
    'inputs': {'clip_name': 'qwen_2.5_vl_7b_fp8_scaled.safetensors', 'type': 'qwen_image'},
  },
  '3': {
    'class_type': 'VAELoader',
    'inputs': {'vae_name': 'qwen_image_vae.safetensors'},
  },
  '4': {
    'class_type': 'CLIPTextEncode',
    'inputs': {
      'text': prompt,
      'clip': ['2', 0],
    },
  },
  '5': {
    'class_type': 'CLIPTextEncode',
    'inputs': {
      'text': 'text, letters, watermark, signature, blurry, deformed, extra limbs, scary',
      'clip': ['2', 0],
    },
  },
  '6': {
    'class_type': 'EmptySD3LatentImage',
    'inputs': {'width': width, 'height': height, 'batch_size': 1},
  },
  '10': {
    'class_type': 'ModelSamplingAuraFlow',
    'inputs': {
      'model': ['1', 0],
      'shift': 3.1,
    },
  },
  '7': {
    'class_type': 'KSampler',
    'inputs': {
      'model': ['10', 0],
      'positive': ['4', 0],
      'negative': ['5', 0],
      'latent_image': ['6', 0],
      'seed': seed,
      'steps': steps,
      'cfg': 2.5,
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
      'filename_prefix': prefix,
    },
  },
};

Map<String, Object?> fluxWorkflow(
  int seed,
  String prompt,
  int steps, {
  int width = 1024,
  int height = 1024,
  String prefix = 'chemomat',
}) => {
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
    'inputs': {'width': width, 'height': height, 'batch_size': 1},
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
      'filename_prefix': prefix,
    },
  },
};

Future<Map<String, Object?>> comfyCall(HttpClient c, String url, Object? body) async {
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
