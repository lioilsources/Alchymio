import 'dart:math' as math;

import 'equation.dart';
import 'events.dart';
import 'models.dart';
import 'tuning.dart';
import 'vessel.dart';

/// What surrounds a vessel during a step. LAB tools set the first four;
/// the industrial flags exist so the same reaction records also run in
/// tests and in Factory machines.
class LabEnv {
  const LabEnv({
    this.burnerLevel = 0,
    this.inFlame = false,
    this.ignite = false,
    this.inHood = false,
    this.current = false,
    this.pressure = false,
    this.furnace = false,
    this.melt = false,
  });

  /// 0 = off, 1–3 burner levels under the vessel.
  final int burnerLevel;

  /// The substance is held directly in the flame (tongs, crucible).
  final bool inFlame;

  /// A burning splint or spark at the mouth of the vessel.
  final bool ignite;
  final bool inHood;
  final bool current;
  final bool pressure;
  final bool furnace;
  final bool melt;
}

/// Decides what happens in a vessel (§6.4). Hand-written reactions only;
/// rule families plug in later as extra reaction sources.
class ReactionEngine {
  ReactionEngine(this.data, {Set<String>? discovered, List<Reaction>? reactions})
    : discovered = discovered ?? <String>{},
      _reactions = _sorted(reactions ?? data.reactions);

  final ChemData data;

  /// Reactions this player has already seen (persisted by the app).
  final Set<String> discovered;
  final List<Reaction> _reactions;

  static List<Reaction> _sorted(List<Reaction> rx) {
    final indexed = rx.indexed.toList()
      ..sort((a, b) {
        final p = b.$2.priority.compareTo(a.$2.priority);
        return p != 0 ? p : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed) e.$2];
  }

  /// Advances the vessel by [dt] seconds and returns what happened.
  List<FxEvent> step(Vessel v, double dt, [LabEnv env = const LabEnv()]) {
    final events = <FxEvent>[];
    _heat(v, dt, env);
    _dissolveHydrates(v);
    for (final r in _reactions) {
      final forward = _matching(r, r.allConditions, v, env, r.equation.left, r.id, events);
      if (forward != null) {
        _run(
          r,
          v,
          dt,
          env,
          forward,
          r.equation.left,
          r.equation.right,
          r.rate,
          r.heat,
          false,
          events,
        );
        continue;
      }
      final rev = r.reverse;
      final forwardPossible = r.allConditions.any(
        (c) => _conditionsMet(c, v, env, r.equation.left, r.id),
      );
      if (r.reversible && rev != null && !forwardPossible) {
        final back = _matching(
          r,
          [rev.conditions],
          v,
          env,
          r.equation.right,
          '${r.id}#rev',
          events,
        );
        if (back != null) {
          _run(
            r,
            v,
            dt,
            env,
            back,
            r.equation.right,
            r.equation.left,
            rev.rate,
            rev.heat,
            true,
            events,
          );
        }
      }
    }
    _boil(v, dt, events);
    _escape(v, events);
    return events;
  }

  /// Whether the salt of [hydrate] is in solution rather than crystals:
  /// all water (free + crystal) ≥ (crystal water + ratio) × all salt. One
  /// rule decides both dissolving and re-forming, so they never fight.
  bool _dissolved(Vessel v, Substance hydrate) {
    final n = hydrate.hydrateWater;
    final h = v.amount(hydrate.id);
    final a = v.amount(hydrate.hydrateOf!);
    final water = v.amount('h2o') + n * h;
    return water >= (n + Tuning.hydrateDissolveRatio) * (h + a);
  }

  /// A soluble crystal hydrate in enough water gives up its crystal water:
  /// in solution CuSO4.5H2O and CuSO4 are the same ions (atoms conserved).
  void _dissolveHydrates(Vessel v) {
    for (final id in v.contents.keys.toList()) {
      final s = data.substances[id];
      if (s == null || s.hydrateOf == null || s.soluble != Solubility.yes) continue;
      if (!_dissolved(v, s)) continue;
      final n = v.amount(id);
      v.remove(id, n);
      v.add(s.hydrateOf!, n);
      v.add('h2o', n * s.hydrateWater);
    }
  }

  void _heat(Vessel v, double dt, LabEnv env) {
    v.temperature += (Tuning.ambientC - v.temperature) * (1 - math.exp(-dt / Tuning.coolingTauS));
    final rate = Tuning.burnerRate[env.burnerLevel.clamp(0, 3)];
    if (rate > 0) {
      final cap = v.hasWater() ? Tuning.waterBoilC : Tuning.labMaxC;
      v.temperature = math.min(v.temperature + rate * dt, math.max(v.temperature, cap));
    }
  }

  /// Returns the first condition set that is met, or null.
  Conditions? _matching(
    Reaction r,
    List<Conditions> sets,
    Vessel v,
    LabEnv env,
    List<Term> reactants,
    String runKey,
    List<FxEvent> events,
  ) {
    final airO2 = v.isOpen;
    for (final c in sets) {
      final usesAir = airO2 && (c.ignite || c.temp == TempLevel.flame);
      if (!_hasReactants(v, reactants, usesAir)) continue;
      if (!_conditionsMet(c, v, env, reactants, runKey)) continue;
      if (c.hood && !env.inHood) {
        events.add(HoodRequired(r.id));
        continue;
      }
      return c;
    }
    v.running.remove(runKey);
    return null;
  }

  bool _hasReactants(Vessel v, List<Term> reactants, bool airO2) =>
      reactants.every((t) => (airO2 && t.id == 'o2') || v.amount(t.id) > Tuning.epsilon);

  bool _conditionsMet(Conditions c, Vessel v, LabEnv env, List<Term> reactants, String runKey) {
    final t = v.temperature;
    final tempOk = switch (c.temp) {
      TempLevel.room => true,
      TempLevel.warm => t >= Tuning.warmC || env.inFlame || env.furnace,
      TempLevel.hot => t >= Tuning.hotC || env.inFlame || env.furnace,
      TempLevel.flame => env.inFlame,
      TempLevel.furnace => env.furnace,
    };
    if (!tempOk) return false;
    switch (c.medium) {
      case Medium.aq when !v.hasWater():
        return false;
      case Medium.dry when v.hasWater() && !v.running.contains(runKey):
        return false;
      default:
    }
    if (c.catalysts.isNotEmpty && !c.catalysts.any((k) => v.amount(k) > Tuning.epsilon)) {
      return false;
    }
    if (c.ignite && !(env.ignite || env.inFlame)) return false;
    if (c.current && !env.current) return false;
    if (c.pressure && !env.pressure) return false;
    if (c.melt && !env.melt) return false;
    if (c.scarceWater) {
      for (final t in reactants) {
        for (final h in data.substances.values) {
          if (h.hydrateOf == t.id && _dissolved(v, h)) return false;
        }
      }
    }
    return true;
  }

  void _run(
    Reaction r,
    Vessel v,
    double dt,
    LabEnv env,
    Conditions c,
    List<Term> reactants,
    List<Term> products,
    Rate rate,
    double heat,
    bool reverse,
    List<FxEvent> events,
  ) {
    final runKey = reverse ? '${r.id}#rev' : r.id;
    final usesAir = v.isOpen && (c.ignite || c.temp == TempLevel.flame);
    var extent = double.infinity;
    for (final t in reactants) {
      if (usesAir && t.id == 'o2') continue;
      extent = math.min(extent, v.amount(t.id) / t.coef);
    }
    if (extent == double.infinity) extent = 1; // only air reactants: never happens in data
    final spu = Tuning.secondsPerUnit(rate);
    final step = spu == 0 ? extent : math.min(extent, dt / spu);
    if (step <= Tuning.epsilon) {
      v.running.remove(runKey);
      return;
    }
    v.running.add(runKey);
    final water = v.hasWater();

    for (final t in reactants) {
      final need = t.coef * step;
      if (usesAir && t.id == 'o2') {
        final fromVessel = v.remove('o2', need);
        final fromAir = need - fromVessel;
        if (fromAir > 0) v.exchange['o2'] = (v.exchange['o2'] ?? 0) - fromAir;
      } else {
        v.remove(t.id, need);
        if (data.substances[t.id]?.isSolid ?? false) {
          events.add(SolidConsumed(t.id, need));
        }
      }
    }
    for (final t in products) {
      final made = t.coef * step;
      v.add(t.id, made);
      final s = data.substances[t.id];
      if (s == null) continue;
      if (s.isGas) {
        events.add(GasEvolved(t.id, made, inLiquid: water));
      } else if (s.isSolid && s.soluble == Solubility.no && water) {
        events.add(PrecipitateFormed(t.id, made));
      }
    }

    final dT = heat * step;
    if (dT != 0) {
      v.temperature += dT;
      if (v.hasWater() && v.temperature > Tuning.waterBoilC) {
        v.temperature = Tuning.waterBoilC;
      }
      events.add(HeatChanged(r.id, dT));
    }
    events.add(ReactionProgressed(r.id, step, reverse: reverse));
    if (!reverse) {
      for (final f in r.fx) {
        events.add(ManualFx(r.id, f));
      }
    }
    if (r.safety == Safety.alarm) events.add(Alarm(r.id));
    if (discovered.add(r.id)) events.add(Discovered(r.id));
  }

  void _boil(Vessel v, double dt, List<FxEvent> events) {
    if (!v.isOpen || !v.hasWater()) return;
    if (v.temperature < Tuning.waterBoilC - 1e-9) return;
    events.add(const Boiling());
    v.release('h2o', Tuning.evaporationPerS * dt);
    if (!v.hasWater()) events.add(const EvaporatedDry());
  }

  void _escape(Vessel v, List<FxEvent> events) {
    if (!v.isOpen) return;
    final water = v.hasWater();
    for (final id in v.contents.keys.toList()) {
      final s = data.substances[id];
      if (s == null || !s.isGas) continue;
      if (water && s.soluble == Solubility.yes) continue;
      final n = v.amount(id);
      v.release(id, n);
      events.add(GasEscaped(id, n));
    }
  }

  /// Explanation for a known non-reaction among the vessel contents (U3).
  NonReaction? explainNothing(Vessel v) {
    for (final n in data.nonReactions) {
      if (n.needs.every((id) => v.amount(id) > Tuning.epsilon)) return n;
    }
    return null;
  }
}
