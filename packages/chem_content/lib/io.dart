/// Loading content from disk (CLI, tests). The app loads from assets with
/// [ChemContent.fromStrings] instead.
library;

import 'dart:io';

import 'chem_content.dart';

/// Reads every content file from [dir].
ChemContent loadContentDir(String dir) {
  final files = <String, String>{};
  for (final name in contentFiles) {
    final f = File('$dir/$name');
    if (f.existsSync()) files[name] = f.readAsStringSync();
  }
  return ChemContent.fromStrings(files);
}

/// The package's own data directory, found from the working directory.
String defaultDataDir() {
  for (final candidate in ['data', 'packages/chem_content/data', '../chem_content/data']) {
    if (File('$candidate/reactions.json').existsSync()) return candidate;
  }
  throw StateError('chem_content data directory not found');
}
