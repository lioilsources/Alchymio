import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:ol1n_liveops/ol1n_liveops.dart';

import '../config.dart';
import '../parental_gate.dart';

/// App id in StoreMetrics `apps.yaml` (`kids: true`).
const kLiveOpsApp = 'chemomat';

/// Numeric App Store id (the store page for "Rate the app").
const kAppStoreId = '6841283054';

/// The success moment counted towards the review rules.
const kCoreAction = 'experiment_done';

/// Review state in one small JSON file next to the progress (never leaves
/// the device).
class FileLiveOpsStore implements LiveOpsStore {
  FileLiveOpsStore(Directory dir) : _file = File('${dir.path}/liveops.json');
  final File _file;
  Map<String, String>? _cache;

  Map<String, String> _values() {
    if (_cache != null) return _cache!;
    try {
      if (_file.existsSync()) {
        final m = jsonDecode(_file.readAsStringSync()) as Map<String, dynamic>;
        return _cache = {for (final e in m.entries) e.key: '${e.value}'};
      }
    } catch (_) {
      // A broken file starts fresh.
    }
    return _cache = {};
  }

  void _flush() => _file.writeAsStringSync(jsonEncode(_values()), flush: true);

  @override
  Future<String?> read(String key) async => _values()[key];

  @override
  Future<void> write(String key, String value) async {
    _values()[key] = value;
    _flush();
  }

  @override
  Future<void> remove(String key) async {
    _values().remove(key);
    _flush();
  }
}

/// Kids app: no automatic dialog for the child, nothing measured; the review
/// prompt only from the parent zone (after a purchase in the shop).
Future<void> initRating(Directory dir) => Ol1nLiveOps.init(
  LiveOpsConfig(
    app: kLiveOpsApp,
    appVersion: AppConfig.appVersion,
    appStoreId: kAppStoreId,
    store: FileLiveOpsStore(dir),
    kids: true,
  ),
);

/// The "Rate the app" row: parental gate, then the store page (never the
/// native dialog).
Future<void> rateApp(BuildContext context) async {
  if (!await parentalGate(context)) return;
  await Ol1nLiveOps.review.openStorePage();
}
