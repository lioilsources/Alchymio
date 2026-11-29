import 'dart:io';

import 'package:chem_content/chem_content.dart';
import 'package:factory_core/factory_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'factory/factory_controller.dart';
import 'lab/lab_controller.dart';
import 'lab/progress.dart';

/// All content, read from the chem_content package assets (no network, U7).
final contentProvider = FutureProvider<ChemContent>((ref) async {
  final files = <String, String>{};
  for (final name in contentFiles) {
    files[name] = await rootBundle.loadString('packages/chem_content/data/$name');
  }
  return ChemContent.fromStrings(files);
});

/// Progress saved on the device: one versioned JSON, written via a temp
/// file and rename, with one backup (§9).
class SaveFile {
  SaveFile(this.dir);
  final Directory dir;

  File get _main => File('${dir.path}/progress.json');
  File get _backup => File('${dir.path}/progress.bak.json');

  ProgressStore load() {
    for (final f in [_main, _backup]) {
      try {
        if (f.existsSync()) return ProgressStore.fromJson(f.readAsStringSync());
      } catch (_) {
        // Fall through to the backup.
      }
    }
    return ProgressStore();
  }

  void save(ProgressStore p) {
    final tmp = File('${dir.path}/progress.tmp.json')..writeAsStringSync(p.toJson(), flush: true);
    if (_main.existsSync()) _main.copySync(_backup.path);
    tmp.renameSync(_main.path);
  }
}

final saveFileProvider = FutureProvider<SaveFile>((ref) async {
  return SaveFile(await getApplicationSupportDirectory());
});

final labControllerProvider = FutureProvider<LabController>((ref) async {
  final content = await ref.watch(contentProvider.future);
  final save = await ref.watch(saveFileProvider.future);
  return LabController(content, progress: save.load());
});

/// The Factory, restored from the saved progress (one JSON, §9).
final factoryControllerProvider = FutureProvider<FactoryController>((ref) async {
  final lab = await ref.watch(labControllerProvider.future);
  final f = FactoryController(lab.content);
  final saved = lab.progress.factory;
  if (saved != null) {
    try {
      f.state = FactoryState.fromJson(f.catalog, saved);
    } catch (_) {
      // A broken map starts again; the LAB, Lexikon and journal stay.
    }
  }
  return f;
});

/// Puts the Factory into the progress before saving.
void storeFactory(LabController lab, FactoryController f, DateTime now) {
  lab.progress.factory = f.state.toJson();
  lab.progress.factorySavedAt = now;
}

/// What the steady flows made since the last save (at most two hours).
Map<String, double> catchUpFactory(LabController lab, FactoryController f, DateTime now) {
  final at = lab.progress.factorySavedAt;
  if (at == null) return {};
  final added = f.state.catchUp(now.difference(at).inSeconds);
  lab.progress.factorySavedAt = now;
  return added;
}
