import 'dart:math' as math;

import 'package:chem_content/chem_content.dart';

import 'state.dart';

/// Coins per packet of an endless contract, before it grows.
const endlessCoinsPerPacket = 12;

/// Extra share for green and speed contracts.
const endlessHardBonus = 0.5;

/// Harmful packets a green contract may vent meanwhile.
const endlessVentLimit = 5.0;

/// A speed contract gives this many ticks per packet, plus a minute.
const endlessTicksPerPacket = 40;

/// The endless contract number [index] of [s] (§5.10): generated on the
/// device from a seed, so the same factory always gets the same series.
///
/// It asks for products the factory has already made (a warehouse sample
/// of a recipe output), in growing amounts. Kinds: `amount` (one product),
/// `combo` (two at once), `green` (vent at most [endlessVentLimit] harmful
/// packets meanwhile) and `speed` (within a time limit).
Contract? makeEndless(FactoryState s, int index) {
  final pool = endlessProducts(s);
  if (pool.isEmpty) return null;
  final rng = math.Random(_seed(s.mapId, s.generation, index));
  final roll = rng.nextInt(10);
  final kind = switch (roll) {
    < 5 => 'amount',
    < 7 => pool.length >= 2 ? 'combo' : 'amount',
    < 9 => 'green',
    _ => 'speed',
  };
  int round5(double x) => math.max(5, (x / 5).round() * 5);
  final n = math.min(500.0, 20.0 + 10.0 * index);
  final wants = <String, int>{};
  final first = pool[rng.nextInt(pool.length)];
  if (kind == 'combo') {
    final rest = [...pool]..remove(first);
    wants[first] = round5(n * 0.6);
    wants[rest[rng.nextInt(rest.length)]] = round5(n * 0.6);
  } else {
    wants[first] = round5(n);
  }
  final total = wants.values.fold(0, (a, b) => a + b);
  var coins = total * endlessCoinsPerPacket * (1 + 0.05 * index);
  if (kind == 'green' || kind == 'speed') coins *= 1 + endlessHardBonus;
  final givers = s.data.givers.keys.toList()..sort();
  return Contract(
    id: 'gen.${s.mapId}.${s.generation}.$index',
    giver: givers.isEmpty ? 'npc' : givers[rng.nextInt(givers.length)],
    chapter: 99,
    map: s.mapId,
    kind: kind,
    wants: wants,
    coins: (coins / 10).round() * 10,
    unlock: const [],
    ventLimit: kind == 'green' ? endlessVentLimit : null,
    ticks: kind == 'speed' ? total * endlessTicksPerPacket + 600 : null,
  );
}

/// Products an endless contract may ask for: outputs of recipes this
/// factory has run, of which the warehouse has held a sample; not air or
/// water (those may be vented freely). Sorted, so the seed decides alone.
List<String> endlessProducts(FactoryState s) {
  final out = <String>{};
  for (final d in s.catalog.machines.values) {
    for (final r in d.recipes) {
      if (!s.recipesRun.contains(r.key)) continue;
      for (final a in r.outputs) {
        if (s.samples.contains(a.id) && !s.data.harmlessVent.contains(a.id)) out.add(a.id);
      }
    }
  }
  return out.toList()..sort();
}

/// FNV-1a over the map id, mixed with the generation and the index.
int _seed(String map, int generation, int index) {
  var h = 0x811c9dc5;
  for (final c in map.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return (h + generation * 100003 + index * 7919) & 0x7fffffff;
}
