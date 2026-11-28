import 'dart:io';

import 'package:chem_content/chem_content.dart';
import 'package:chem_content/io.dart';

final dataDir = defaultDataDir();

ChemContent loadReal() => loadContentDir(dataDir);

/// Raw file texts, for tests that break the data on purpose.
Map<String, String> rawFiles() => {
  for (final name in contentFiles) name: File('$dataDir/$name').readAsStringSync(),
};
