// Validates ChemoMat content (§11). Runs in CI and before every build.
//   dart run chem_content:validate [data-dir]
import 'dart:io';

import 'package:chem_content/chem_content.dart';
import 'package:chem_content/io.dart';

void main(List<String> args) {
  final dir = args.isNotEmpty ? args.first : defaultDataDir();
  final content = loadContentDir(dir);
  final report = validate(content);
  for (final e in report.errors) {
    stderr.writeln('ERROR $e');
  }
  stdout.writeln(
    'content_version ${content.contentVersion}: '
    '${content.substances.length} substances, ${content.materials.length} materials, '
    '${content.reagents.length} bottles, ${report.reactionCount} reactions '
    '(+${report.familyCount} from rule families), '
    '${report.processCount} processes, ${content.cards.length} cards, '
    '${content.machines.length} machines, ${report.reachableCards} cards reachable',
  );
  for (final n in report.notes) {
    stdout.writeln('  note: $n');
  }
  report.reviewed.forEach((type, v) {
    stdout.writeln('  reviewed $type: ${v.$1} yes, ${v.$2} no');
  });
  stdout.writeln(report.ok ? '0 errors' : '${report.errors.length} error(s)');
  exitCode = report.ok ? 0 : 1;
}
