/// The generated pictures (docs/art-direction.md): one set per style under
/// `assets/art/<style>/`. Glass, liquids and bottles stay procedural (§12).
enum ArtStyle {
  flat('a-flat'),
  clay('b-clay'),
  storybook('c-storybook'),
  cartoon('d-cartoon');

  const ArtStyle(this.dir);

  /// Folder under `assets/art/`, also the saved value.
  final String dir;

  /// The flat style is free; the others come with the styles pack.
  bool get free => this == flat;

  static ArtStyle parse(String? s) => values.where((v) => v.dir == s).firstOrNull ?? flat;
}

/// The mascot's moods that have a picture.
enum Mood { wave, happy, cheer, thinking, worried }

/// Asset paths for one style.
abstract final class Art {
  static String _p(ArtStyle s, String group, String name) =>
      'assets/art/${s.dir}/$group/$name.webp';

  /// `npc.kucharka` → the cook's portrait.
  static String giver(ArtStyle s, String giverId) =>
      _p(s, 'givers', giverId.startsWith('npc.') ? giverId.substring(4) : giverId);

  /// `m.furnace` → the furnace sprite.
  static String machine(ArtStyle s, String def) =>
      _p(s, 'machines', def.startsWith('m.') ? def.substring(2) : def);

  static String mascot(ArtStyle s, Mood m) => _p(s, 'mascot', m.name);

  /// The map's chapter scene for the map picker: `map.k1` → `k1`; Mars uses
  /// the energy-and-space scene `k10`.
  static String map(ArtStyle s, String mapId) =>
      _p(s, 'chapters', mapId == 'map.mars' ? 'k10' : mapId.replaceFirst('map.', ''));
}
