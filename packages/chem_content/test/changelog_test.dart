import 'dart:io';

import 'package:chem_content/chem_content.dart';
import 'package:test/test.dart';

void main() {
  test('every content version has a changelog row, newest first (DECISIONS §2.4)', () {
    final rows = parseChangelog(File('CONTENT_CHANGELOG.md').readAsStringSync());
    final meta = File('data/meta.json').readAsStringSync();
    final version = int.parse(RegExp(r'"content_version":\s*(\d+)').firstMatch(meta)!.group(1)!);
    expect(rows.first.version, version);
    expect(rows.map((r) => r.version), [for (var v = version; v >= 1; v--) v]);
    expect(rows.every((r) => r.what.isNotEmpty && !r.what.contains('`')), isTrue);
  });
}
