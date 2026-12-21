// Packs the chosen pictures (tools/art/picks.json) into app/assets/art/ as WebP.
//
//   dart run chemomat_tools:pack_art [--from run/art/qwen/full]
//
// Needs ImageMagick (`magick`). Per group: portraits and the mascot are cut
// square and shrunk, chapter scenes are cut to 3:2. Picks of 0 are left out
// (the game draws the plain shape there).
import 'dart:convert';
import 'dart:io';

List<String> _ops(String group) => switch (group) {
  'givers' => ['-gravity', 'north', '-crop', '82%x82%+0+0', '+repage', '-resize', '192x192'],
  'mascot' => ['-gravity', 'center', '-crop', '88%x88%+0+0', '+repage', '-resize', '224x224'],
  'machines' => ['-resize', '256x256'],
  'chapters' => ['-gravity', 'center', '-crop', '100%x67%+0+0', '+repage', '-resize', '384x256'],
  _ => throw ArgumentError('unknown group $group'),
};

Future<void> main(List<String> args) async {
  final fi = args.indexOf('--from');
  final from = fi >= 0 ? args[fi + 1] : 'run/art/qwen/full';
  final spec = jsonDecode(File('tools/art/picks.json').readAsStringSync()) as Map<String, dynamic>;
  final styles = (spec['styles'] as List).cast<String>();
  final seeds = (spec['seeds'] as List).cast<int>();
  final picks = (spec['picks'] as Map).cast<String, dynamic>();
  var ok = 0, skipped = 0;
  for (final MapEntry(key: key, value: row) in picks.entries) {
    final [group, subject] = key.split('/');
    for (var i = 0; i < styles.length; i++) {
      final v = (row as List)[i] as int;
      final dst = File('app/assets/art/${styles[i]}/$group/$subject.webp');
      if (v == 0) {
        if (dst.existsSync()) dst.deleteSync();
        skipped++;
        continue;
      }
      final src = '$from/${styles[i]}/$group/$subject-${seeds[v - 1]}.png';
      if (!File(src).existsSync()) {
        stderr.writeln('missing $src');
        exitCode = 1;
        continue;
      }
      dst.parent.createSync(recursive: true);
      final r = await Process.run('magick', [
        src,
        ..._ops(group),
        '-strip',
        '-quality',
        '80',
        dst.path,
      ]);
      if (r.exitCode != 0) {
        stderr.writeln('magick failed for $src: ${r.stderr}');
        exitCode = 1;
        continue;
      }
      ok++;
    }
  }
  stdout.writeln('packed $ok, left out $skipped');
}
