/// One row of `CONTENT_CHANGELOG.md`: what a content version fixed or added
/// (DECISIONS §2.4, the Corrections screen).
class ChangelogEntry {
  const ChangelogEntry(this.version, this.date, this.items, this.what);
  final int version;
  final String date;
  final String items;
  final String what;
}

/// Reads the table of `CONTENT_CHANGELOG.md`, newest first.
List<ChangelogEntry> parseChangelog(String markdown) {
  final out = <ChangelogEntry>[];
  for (final line in markdown.split('\n')) {
    final t = line.trim();
    if (!t.startsWith('|') || !t.endsWith('|')) continue;
    final cells = t.substring(1, t.length - 1).split('|').map((c) => c.trim()).toList();
    if (cells.length < 4) continue;
    final v = int.tryParse(cells[0]);
    if (v == null) continue; // header and separator
    out.add(
      ChangelogEntry(
        v,
        cells[1],
        cells[2].replaceAll('`', ''),
        cells.sublist(3).join(' | ').replaceAll('`', ''),
      ),
    );
  }
  out.sort((a, b) => b.version.compareTo(a.version));
  return out;
}
