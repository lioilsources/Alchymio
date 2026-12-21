import 'package:factory_core/factory_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Card;

import '../art.dart';
import '../l10n/app_localizations.dart';
import '../lab/scene/glass.dart';
import '../lab/widgets/bits.dart';
import '../lexikon/equation_view.dart';
import '../lexikon/notation.dart';
import 'factory_controller.dart';
import 'factory_view.dart';
import 'portfolio_screen.dart';

/// Below this zoom the map is only for looking, not building (§5.12).
const minBuildZoom = 0.6;

/// The Factory: the map in the middle, coins and energy on top, the
/// toolbar below, contracts on the right, the inspector on the left.
class FactoryScreen extends StatefulWidget {
  const FactoryScreen({
    super.key,
    required this.controller,
    required this.notation,
    this.onLab,
    this.onFullGame,
    this.style,
  });
  final FactoryController controller;

  /// The picture style (sprites, portraits); flat when not given.
  final ArtStyle Function()? style;

  /// Opens the full-game page (behind the parental gate, §13).
  final VoidCallback? onFullGame;

  /// Notation level for recipe equations (§3).
  final int Function() notation;
  final VoidCallback? onLab;

  @override
  State<FactoryScreen> createState() => _FactoryScreenState();
}

class _FactoryScreenState extends State<FactoryScreen> {
  late final FactoryGame game = FactoryGame(widget.controller, style: widget.style);
  bool _drawing = false;
  Offset _startPan = Offset.zero;
  double _startZoom = 1;
  Offset _startFocal = Offset.zero;
  Size _view = Size.zero;

  FactoryController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_news);
  }

  @override
  void dispose() {
    c.removeListener(_news);
    super.dispose();
  }

  /// Bonus coins, blueprints and new LAB bottles, one message each.
  void _news() {
    if (c.news.isEmpty || !mounted) return;
    final l = AppLocalizations.of(context);
    for (final n in c.drainNews()) {
      final text = switch (n.kind) {
        'bonus' => l.ecoBonus(n.coins),
        'blueprint' => l.newBlueprint,
        'missed' => l.endlessMissed,
        'map' => l.mapOpened(tr(context, c.content.factory.maps[n.id]!.names)),
        _ => l.newBottle(tr(context, c.content.reagents[n.id]!.names)),
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
    }
  }

  void _scaleStart(ScaleStartDetails d) {
    final line = c.tool == FactoryTool.build && c.isLine(c.selected);
    _drawing = d.pointerCount == 1 && line && game.zoom >= minBuildZoom;
    if (_drawing) {
      c.lineStart(game.cellAt(d.localFocalPoint));
      return;
    }
    _startPan = game.pan;
    _startZoom = game.zoom;
    _startFocal = d.localFocalPoint;
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    if (_drawing) {
      c.lineTo(game.cellAt(d.localFocalPoint));
      return;
    }
    final world = _startFocal / _startZoom + _startPan;
    game.zoom = (_startZoom * d.scale).clamp(0.35, 2.0);
    game.pan = world - d.localFocalPoint / game.zoom;
    game.clampView(_view);
  }

  void _scaleEnd(ScaleEndDetails d) {
    if (_drawing) c.lineEnd();
    _drawing = false;
  }

  void _tap(TapUpDetails d) {
    if (c.tool != FactoryTool.inspect && game.zoom < minBuildZoom) return;
    final r = c.tap(game.cellAt(d.localPosition));
    if (r != null && r != BuildCheck.ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(buildCheckText(AppLocalizations.of(context), r)),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Column(
            children: [
              _TopBar(
                style: game.style,
                controller: c,
                onLab: widget.onLab,
                onPortfolio: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => PortfolioScreen(controller: c, notation: widget.notation()),
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    LayoutBuilder(
                      builder: (context, box) {
                        _view = Size(box.maxWidth, box.maxHeight);
                        game.fitOnce(_view);
                        return GestureDetector(
                          onScaleStart: _scaleStart,
                          onScaleUpdate: _scaleUpdate,
                          onScaleEnd: _scaleEnd,
                          onTapUp: _tap,
                          child: ClipRect(child: GameWidget(game: game)),
                        );
                      },
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: _Contracts(
                        controller: c,
                        style: game.style,
                        onFullGame: widget.onFullGame,
                      ),
                    ),
                    if (c.inspectedEntity != null)
                      Positioned(
                        left: 8,
                        top: 8,
                        bottom: 8,
                        child: _Inspector(controller: c, notation: widget.notation()),
                      ),
                  ],
                ),
              ),
              _Toolbar(controller: c),
            ],
          ),
        ),
      ),
    );
  }
}

String buildCheckText(AppLocalizations l, BuildCheck r) => switch (r) {
  BuildCheck.locked => l.buildLocked,
  BuildCheck.noCoins => l.buildNoCoins,
  BuildCheck.outOfPlot => l.buildOutOfPlot,
  BuildCheck.blocked => l.buildBlocked,
  BuildCheck.needsWater => l.buildNeedsWater,
  BuildCheck.needsDeposit => l.buildNeedsDeposit,
  BuildCheck.needsSoil => l.buildNeedsSoil,
  BuildCheck.unique => l.buildUnique,
  BuildCheck.ok => '',
};

String defName(BuildContext context, FactoryController c, String def) {
  final names = c.content.machines[def]?.names ?? c.content.factory.parts[def]?.names;
  return names == null ? def : tr(context, names);
}

// ------------------------------------------------------------------ top bar

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller, required this.style, this.onLab, this.onPortfolio});
  final ArtStyle Function() style;
  final VoidCallback? onPortfolio;
  final FactoryController controller;
  final VoidCallback? onLab;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = controller.state;
    final short = s.energyFactor < 0.999;
    Widget chip(IconData icon, String text, Color color, {String? tip}) => Tooltip(
      message: tip ?? text,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF37474F),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 6),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
    Widget button(IconData icon, String tip, VoidCallback onTap, {bool on = false}) => Tooltip(
      message: tip,
      child: Material(
        color: on ? const Color(0xFFFFE066) : const Color(0xFF37474F),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: on ? const Color(0xFF37474F) : Colors.white, size: 28),
          ),
        ),
      ),
    );
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      color: const Color(0xFF1C262B),
      child: Row(
        children: [
          if (onLab != null) button(Icons.science, l.lab, onLab!),
          const SizedBox(width: 8),
          chip(Icons.monetization_on, '${s.coins}', const Color(0xFFFFD54F), tip: l.coins),
          chip(
            Icons.bolt,
            '${s.energyMade.round()} / ${s.energyWanted.round()}',
            short ? const Color(0xFFEF5350) : const Color(0xFF66BB6A),
            tip: l.energy,
          ),
          chip(Icons.eco, '${s.ecoScore}', const Color(0xFF81C784), tip: l.eco),
          const Spacer(),
          if (controller.world.openMaps.length > 1)
            button(
              Icons.public,
              l.mapsTitle,
              () => _pickMap(context, controller, style()),
              on: controller.state.map.look == 'mars',
            ),
          if (controller.world.canRestart(controller.state.mapId)) ...[
            const SizedBox(width: 6),
            button(Icons.restart_alt, l.newFactory, () => _confirmNewFactory(context, controller)),
          ],
          const SizedBox(width: 6),
          if (onPortfolio != null) button(Icons.emoji_events, l.portfolio, onPortfolio!),
          const SizedBox(width: 6),
          button(Icons.timeline, l.flows, controller.toggleFlows, on: controller.flows),
          const SizedBox(width: 6),
          button(Icons.rotate_right, l.rotate, controller.rotateSelection),
          const SizedBox(width: 6),
          button(
            Icons.delete_outline,
            l.demolish,
            controller.demolishMode,
            on: controller.tool == FactoryTool.demolish,
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ toolbar

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller});
  final FactoryController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final guide = c.nextGuide;
    return Container(
      height: 96,
      color: const Color(0xFF37474F),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        children: [
          for (final def in c.palette)
            _ToolTile(
              controller: c,
              def: def,
              pointed: guide != null && guide.def == def && c.selected != def,
            ),
        ],
      ),
    );
  }
}

class _ToolTile extends StatefulWidget {
  const _ToolTile({required this.controller, required this.def, required this.pointed});
  final FactoryController controller;
  final String def;
  final bool pointed;

  @override
  State<_ToolTile> createState() => _ToolTileState();
}

class _ToolTileState extends State<_ToolTile> with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final open = c.unlocked(widget.def);
    final on = c.selected == widget.def && c.tool == FactoryTool.build;
    final cost = c.catalog.cost(widget.def);
    return GestureDetector(
      onTap: () => c.pick(widget.def),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 84,
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
            decoration: BoxDecoration(
              color: on
                  ? const Color(0xFFFFE066)
                  : (open ? const Color(0xFF546E7A) : const Color(0xFF2E3B40)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Opacity(
              opacity: open ? 1 : 0.4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    open ? machineIcon(widget.def) : Icons.lock,
                    size: 32,
                    color: on ? const Color(0xFF37474F) : Colors.white,
                  ),
                  Text(
                    defName(context, c, widget.def),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: on ? const Color(0xFF37474F) : Colors.white,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.monetization_on, size: 12, color: Color(0xFFFFD54F)),
                      Text(
                        '$cost',
                        style: TextStyle(
                          fontSize: 12,
                          color: on ? const Color(0xFF37474F) : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (widget.pointed)
            AnimatedBuilder(
              animation: _bounce,
              builder: (_, _) => Positioned(
                left: 36,
                top: -20 - _bounce.value * 10,
                child: const Icon(Icons.touch_app, size: 40, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

/// The open maps (biomes); a tap goes there.
void _pickMap(BuildContext context, FactoryController c, ArtStyle style) {
  final l = AppLocalizations.of(context);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF263238),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              l.mapsTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          for (final m in c.world.openMaps)
            ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  Art.map(style, m.id),
                  width: 96,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    m.look == 'mars' ? Icons.rocket_launch : Icons.factory,
                    color: m.look == 'mars' ? const Color(0xFFFF8A65) : const Color(0xFF81C784),
                    size: 36,
                  ),
                ),
              ),
              title: Text(
                tr(context, m.names),
                style: const TextStyle(color: Colors.white, fontSize: 20),
              ),
              trailing: m.id == c.state.mapId
                  ? const Icon(Icons.check_circle, color: Color(0xFFFFE066))
                  : null,
              onTap: () {
                Navigator.pop(ctx);
                c.enterMap(m.id);
              },
            ),
        ],
      ),
    ),
  );
}

/// A New factory starts the map again: say what stays and what is gained.
Future<void> _confirmNewFactory(BuildContext context, FactoryController c) async {
  final l = AppLocalizations.of(context);
  final bonus = ((c.state.generation + 1) * restartBonus * 100).round();
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.newFactory),
      content: Text(l.newFactoryInfo(bonus)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.newFactoryGo)),
      ],
    ),
  );
  if (yes ?? false) c.newFactory();
}

// ------------------------------------------------------------------ contracts

class _Contracts extends StatelessWidget {
  const _Contracts({required this.controller, required this.style, this.onFullGame});
  final FactoryController controller;
  final ArtStyle Function() style;
  final VoidCallback? onFullGame;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = controller.state;
    final content = controller.content;
    final open = s.openContracts();
    final guideDone = controller.nextGuide == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // The free story is over: no pressure, one quiet card (§13, U5).
        if (s.waitsForFullGame)
          Container(
            width: 250,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xEE37474F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock, color: Colors.white70),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.fullGameStory,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                if (onFullGame != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: onFullGame, child: Text(l.fullGameParents)),
                  ),
              ],
            ),
          ),
        for (final k in open)
          Container(
            width: 250,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xEE37474F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: hexColor(content.factory.givers[k.giver]!.color),
                      foregroundImage: AssetImage(Art.giver(style(), k.giver)),
                      onForegroundImageError: (_, _) {},
                      child: const Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(context, content.factory.givers[k.giver]!.names),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final w in k.wants.entries)
                  Row(
                    children: [
                      MatterDot(content, w.key, size: 20),
                      const SizedBox(width: 6),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: ((s.storage[w.key] ?? 0) / w.value).clamp(0.0, 1.0),
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${(s.storage[w.key] ?? 0).floor().clamp(0, w.value)}/${w.value}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                if (k.ventLimit != null)
                  _Condition(
                    icon: Icons.eco,
                    color: const Color(0xFF81C784),
                    text: l.contractGreen(
                      (k.ventLimit! - (s.harmfulVented - s.endlessVentAt))
                          .clamp(0, k.ventLimit!)
                          .floor(),
                    ),
                  ),
                if (k.ticks != null)
                  _Condition(
                    icon: Icons.timer,
                    color: const Color(0xFFFFB74D),
                    text: l.contractSpeed(
                      ((k.ticks! - (s.tick - s.endlessStart)) / ticksPerSecond).ceil().clamp(
                        0,
                        k.ticks! ~/ ticksPerSecond,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.monetization_on, color: Color(0xFFFFD54F), size: 20),
                    Text(' ${s.coinsFor(k)}', style: const TextStyle(color: Colors.white)),
                    const Spacer(),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        FilledButton(
                          onPressed: s.canDeliver(k) ? () => controller.deliver(k.id) : null,
                          child: Text(l.deliver),
                        ),
                        if (guideDone && s.canDeliver(k) && s.contractsDone.isEmpty)
                          const Positioned(
                            left: 20,
                            top: 30,
                            child: Icon(Icons.touch_app, size: 40, color: Colors.white),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A condition of an endless contract: vent limit or time left.
class _Condition extends StatelessWidget {
  const _Condition({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

// ------------------------------------------------------------------ inspector

class _Inspector extends StatelessWidget {
  const _Inspector({required this.controller, required this.notation});
  final FactoryController controller;
  final int notation;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = controller;
    final s = c.state;
    final e = c.inspectedEntity!;
    final content = c.content;
    Widget section(String t) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Text(
        t,
        style: const TextStyle(color: Color(0xFFFFE066), fontWeight: FontWeight.w800),
      ),
    );
    final children = <Widget>[
      Row(
        children: [
          Icon(machineIcon(e.def), color: Colors.white, size: 30),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              defName(context, c, e.def),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            onPressed: c.closeInspector,
            icon: const Icon(Icons.close, color: Colors.white),
            tooltip: l.close,
          ),
        ],
      ),
    ];
    switch (e) {
      case MachineEntity():
        final def = c.catalog.machines[e.def]!;
        children.add(Text(statusText(l, e.status), style: const TextStyle(color: Colors.white70)));
        if (def.recipes.isNotEmpty) {
          children.add(section(l.recipe));
          for (var i = 0; i < def.recipes.length; i++) {
            if (!c.recipeShown(e, i)) continue;
            final r = def.recipes[i];
            final locked = c.recipeLocked(e, i);
            List<EqTerm> terms(List<Amount> a) => [for (final x in a) EqTerm(x.id, x.n.round())];
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: e.recipe == i ? const Color(0xFF3D5A80) : const Color(0xFF455A64),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: locked ? null : () => c.setRecipe(i),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Opacity(
                        opacity: locked ? 0.45 : 1,
                        child: Row(
                          children: [
                            if (locked)
                              const Padding(
                                padding: EdgeInsets.only(right: 6),
                                child: Icon(Icons.lock, color: Colors.white70, size: 20),
                              ),
                            Expanded(
                              child: EquationView.sides(
                                content: content,
                                sides: (terms(r.inputs), terms(r.outputs)),
                                level: notation,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            if (locked) {
              children.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.science, color: Color(0xFFFFE066), size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.recipeLocked,
                          style: const TextStyle(color: Color(0xFFFFE066)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
          }
          final r = s.recipeOf(e);
          if (r != null && r.catalysts.isNotEmpty) {
            children.add(section(l.catalyst));
            for (final k in r.catalysts) {
              final have = s.unlocks.contains('cat.$k');
              children.add(
                ListTile(
                  dense: true,
                  selected: e.catalyst == k,
                  selectedTileColor: const Color(0xFF3D5A80),
                  leading: MatterDot(content, k, size: 22),
                  title: Text(
                    notation >= 2
                        ? formulaFor(content, k, Localizations.localeOf(context).languageCode)
                        : wordFor(content, k, Localizations.localeOf(context).languageCode),
                    style: TextStyle(color: have ? Colors.white : Colors.white38),
                  ),
                  subtitle: have
                      ? null
                      : Text(l.catalystMissing, style: const TextStyle(color: Colors.white54)),
                  trailing: Icon(
                    e.catalyst == k ? Icons.check_circle : Icons.add_circle_outline,
                    color: have ? Colors.white : Colors.white38,
                  ),
                  onTap: have ? () => c.setCatalyst(e.catalyst == k ? null : k) : null,
                ),
              );
            }
          }
        }
        children.add(
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: c.rotateInspected,
                icon: const Icon(Icons.rotate_right),
                tooltip: l.rotate,
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: c.demolishInspected,
                icon: const Icon(Icons.delete_outline),
                tooltip: l.demolish,
              ),
            ],
          ),
        );
      case Storage():
        children.add(section(l.storageTitle));
        final items = s.storage.entries.where((x) => x.value >= 0.5).toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        children.add(Text(l.dispense, style: const TextStyle(color: Colors.white70)));
        for (final it in items) {
          children.add(
            ListTile(
              dense: true,
              selected: e.dispense == it.key,
              selectedTileColor: const Color(0xFF3D5A80),
              leading: MatterDot(content, it.key, size: 22),
              title: Text(
                notation >= 2
                    ? formulaFor(content, it.key, Localizations.localeOf(context).languageCode)
                    : wordFor(content, it.key, Localizations.localeOf(context).languageCode),
                style: const TextStyle(color: Colors.white),
              ),
              trailing: Text('${it.value.floor()}', style: const TextStyle(color: Colors.white)),
              onTap: () => c.setDispense(e.dispense == it.key ? null : it.key),
            ),
          );
        }
      case Node(:final kind):
        if (kind == 'sorter') {
          children.add(section(l.filter));
          for (final sub in s.delivered.keys.toList()..sort()) {
            children.add(
              ListTile(
                dense: true,
                selected: e.filter == sub,
                selectedTileColor: const Color(0xFF3D5A80),
                leading: MatterDot(content, sub, size: 22),
                title: Text(
                  wordFor(content, sub, Localizations.localeOf(context).languageCode),
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () => c.setFilter(sub),
              ),
            );
          }
        }
        if (kind == 'bridge') {
          children.add(section(l.bridgeLength));
          children.add(
            SegmentedButton<int>(
              segments: [for (var n = 1; n <= 3; n++) ButtonSegment(value: n, label: Text('$n'))],
              selected: {e.length},
              onSelectionChanged: (v) => c.setBridgeLength(v.first),
            ),
          );
        }
        children.add(
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: c.rotateInspected,
                icon: const Icon(Icons.rotate_right),
                tooltip: l.rotate,
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: c.demolishInspected,
                icon: const Icon(Icons.delete_outline),
                tooltip: l.demolish,
              ),
            ],
          ),
        );
      case Belt() || Pipe():
        children.add(
          IconButton.filledTonal(
            onPressed: c.demolishInspected,
            icon: const Icon(Icons.delete_outline),
            tooltip: l.demolish,
          ),
        );
    }
    // A Material, not a decorated box: list tiles paint their highlight on it.
    return Material(
      color: const Color(0xF0263238),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 330,
        child: ListView(padding: const EdgeInsets.all(12), children: children),
      ),
    );
  }
}

String statusText(AppLocalizations l, MachineStatus s) => switch (s) {
  MachineStatus.running => l.statusRunning,
  MachineStatus.waiting => l.statusWaiting,
  MachineStatus.full => l.statusFull,
  MachineStatus.noPower => l.statusNoPower,
  MachineStatus.idle => l.statusIdle,
};
