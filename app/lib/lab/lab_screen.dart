import 'dart:math' as math;

import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart' hide Material;
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Card;

import '../art.dart';

import '../l10n/app_localizations.dart';
import '../lexikon/equation_view.dart';
import '../lexikon/lexikon_screen.dart' show equipmentIcon;
import '../store/free_tier.dart';
import '../store/shop_screen.dart' show packTitle;
import 'lab_controller.dart';
import 'scene/lab_game.dart';
import 'widgets/bits.dart';
import 'widgets/painters.dart';

/// The LAB: shelf on top, the table (Flame) in the middle, the drawer below.
class LabScreen extends StatefulWidget {
  const LabScreen({
    super.key,
    required this.controller,
    this.onProgress,
    this.audio = true,
    this.onLexikon,
    this.onJournal,
    this.onSettings,
    this.onFactory,
    this.onFullGame,
  });
  final LabController controller;
  final VoidCallback? onFactory;

  /// Opens the full-game page (behind the parental gate, §13).
  final VoidCallback? onFullGame;
  final VoidCallback? onLexikon;
  final VoidCallback? onJournal;
  final VoidCallback? onSettings;

  /// Called when progress changed and should be saved.
  final VoidCallback? onProgress;
  final bool audio;

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> with SingleTickerProviderStateMixin {
  late final LabGame game = LabGame(widget.controller, audio: widget.audio);
  final GlobalKey _tableKey = GlobalKey();
  Shelf _shelf = Shelf.kitchen;
  bool _catalog = false;
  ExperimentResult? _seenResult;

  LabController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (c.result != null && c.result != _seenResult) {
      _seenResult = c.result;
      widget.onProgress?.call();
      if (!c.result!.alarm) game.sound('ding');
    }
  }

  void _drop(String equipmentId, Offset global) {
    final box = _tableKey.currentContext!.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(global + const Offset(32, 32));
    final p = game.toTable(local);
    c.placeVessel(equipmentId, p.x);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E3B55),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Stack(
            children: [
              Column(
                children: [
                  _ShelfBar(
                    controller: c,
                    shelf: _shelf,
                    onShelf: (s) => setState(() => _shelf = s),
                  ),
                  Expanded(
                    child: DragTarget<String>(
                      onAcceptWithDetails: (d) => _drop(d.data, d.offset),
                      builder: (context, _, _) => GameWidget(key: _tableKey, game: game),
                    ),
                  ),
                  _DrawerBar(
                    controller: c,
                    onLexikon: widget.onLexikon,
                    onJournal: widget.onJournal,
                    onSettings: widget.onSettings,
                    onFactory: widget.onFactory,
                    onCatalog: () => setState(() => _catalog = true),
                    onFree: () {
                      c.freeTable();
                      setState(() => _catalog = false);
                    },
                  ),
                ],
              ),
              Positioned(
                left: 8,
                bottom: 104,
                child: _Mascot(line: c.line, style: c.artStyle),
              ),
              if (c.tracker != null)
                Positioned(right: 8, top: 132, child: _StepsPanel(controller: c)),
              if (c.tracker?.wantsPrediction ?? false) _Prediction(controller: c),
              if (c.unknown != null)
                Positioned(right: 8, top: 132, bottom: 104, child: _UnknownPanel(controller: c)),
              if (_catalog)
                _Catalog(
                  controller: c,
                  onFullGame: widget.onFullGame,
                  onPick: (id) {
                    c.startExperiment(id);
                    setState(() => _catalog = false);
                  },
                  onShow: (id) {
                    c.startExperiment(id, show: true);
                    setState(() => _catalog = false);
                  },
                  onClose: () => setState(() => _catalog = false),
                ),
              if (c.blueprintShown != null)
                _BlueprintFlight(
                  key: ValueKey(c.blueprintShown),
                  onDone: () => setState(() => c.blueprintShown = null),
                ),
              if (c.result != null)
                _Result(
                  controller: c,
                  onAgain: () =>
                      c.startExperiment(c.result!.experiment ?? c.content.experiments.keys.first),
                  onNext: () {
                    c.result = null;
                    c.freeTable();
                    setState(() => _catalog = true);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ shelf

class _ShelfBar extends StatelessWidget {
  const _ShelfBar({required this.controller, required this.shelf, required this.onShelf});
  final LabController controller;
  final Shelf shelf;
  final ValueChanged<Shelf> onShelf;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottles = controller.shelf(shelf);
    return Container(
      height: 124,
      color: const Color(0xFF6D4C41),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TabButton(
                icon: Icons.kitchen,
                label: l.kitchenShelf,
                on: shelf == Shelf.kitchen,
                onTap: () => onShelf(Shelf.kitchen),
              ),
              const SizedBox(height: 6),
              _TabButton(
                icon: Icons.science,
                label: l.schoolShelf,
                on: shelf == Shelf.school,
                onTap: () => onShelf(Shelf.school),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [for (final b in bottles) _BottleTile(controller: controller, bottle: b)],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.icon,
    required this.label,
    required this.on,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: on ? const Color(0xFFFFE066) : const Color(0xFF8D6E63),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 30, color: Colors.brown.shade900),
        ),
      ),
    ),
  );
}

class _BottleTile extends StatelessWidget {
  const _BottleTile({required this.controller, required this.bottle});
  final LabController controller;
  final Reagent bottle;

  @override
  Widget build(BuildContext context) {
    final content = controller.content;
    final selected = controller.heldBottle == bottle.id;
    final hinted = controller.suggested.contains(bottle.id);
    final hazards = bottleHazards(content, bottle);
    return GestureDetector(
      onTap: () => controller.tapBottle(bottle.id),
      child: Container(
        width: 76,
        decoration: hinted
            ? BoxDecoration(color: const Color(0x55FFE066), borderRadius: BorderRadius.circular(14))
            : null,
        child: Column(
          children: [
            const SizedBox(height: 4),
            SizedBox(
              width: 56,
              height: 78,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: BottlePainter(
                        bottleColor(content, bottle),
                        selected: selected,
                        solid: bottleIsSolid(content, bottle),
                      ),
                    ),
                  ),
                  for (var i = 0; i < hazards.length && i < 2; i++)
                    Positioned(
                      right: -2 + i * 20,
                      top: 18,
                      width: 20,
                      height: 20,
                      child: CustomPaint(painter: GhsPainter(hazards[i])),
                    ),
                ],
              ),
            ),
            Text(
              tr(context, bottle.names),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11, height: 1.05),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ drawer

class _DrawerBar extends StatelessWidget {
  const _DrawerBar({
    required this.controller,
    required this.onCatalog,
    required this.onFree,
    this.onLexikon,
    this.onJournal,
    this.onSettings,
    this.onFactory,
  });
  final LabController controller;
  final VoidCallback? onFactory;
  final VoidCallback onCatalog;
  final VoidCallback onFree;
  final VoidCallback? onLexikon;
  final VoidCallback? onJournal;
  final VoidCallback? onSettings;

  /// Things dragged from the drawer onto the table.
  static const placeable = [
    'eq.beaker',
    'eq.flask',
    'eq.test_tube',
    'eq.dish',
    'eq.crucible',
    'eq.tongs',
    'eq.burner',
    'eq.tripod',
    'eq.hofmann',
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = controller;
    Widget draggable(String id) {
      final name = tr(context, c.content.equipment[id]!.names);
      final tile = _ToolTile(icon: equipmentIcon(id), label: name);
      return Draggable<String>(
        data: id,
        feedback: Material(
          color: Colors.transparent,
          child: Opacity(opacity: 0.8, child: tile),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: tile),
        child: tile,
      );
    }

    Widget toggle(LabTool t, String eq) => GestureDetector(
      onTap: () => c.selectTool(t),
      child: _ToolTile(
        icon: equipmentIcon(eq),
        label: tr(context, c.content.equipment[eq]!.names),
        on: c.tool == t,
        lit: t == LabTool.splint && c.splintLit,
      ),
    );

    Widget nav(IconData icon, String label, VoidCallback? onTap) => GestureDetector(
      onTap: onTap,
      child: _ToolTile(icon: icon, label: label),
    );

    return Container(
      height: 96,
      color: const Color(0xFF5D4037),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: c.goggles ? null : c.wearGoggles,
            child: _ToolTile(
              icon: Icons.visibility,
              label: l.wearGoggles,
              on: c.goggles,
              pulse: !c.goggles,
            ),
          ),
          const VerticalDivider(color: Colors.white24),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final id in placeable)
                  if (c.inDrawer(id)) draggable(id),
                const VerticalDivider(color: Colors.white24),
                toggle(LabTool.dropper, 'eq.dropper'),
                toggle(LabTool.rod, 'eq.rod'),
                toggle(LabTool.splint, 'eq.splint'),
                toggle(LabTool.balloon, 'eq.balloon'),
                toggle(LabTool.thermometer, 'eq.thermometer'),
                toggle(LabTool.paper, 'eq.ph_paper'),
                toggle(LabTool.funnel, 'eq.funnel'),
                if (c.inDrawer('eq.burette')) toggle(LabTool.burette, 'eq.burette'),
                if (c.inDrawer('eq.distillation')) toggle(LabTool.distillation, 'eq.distillation'),
                GestureDetector(
                  onTap: c.toggleHourglass,
                  child: _ToolTile(
                    icon: equipmentIcon('eq.hourglass'),
                    label: tr(context, c.content.equipment['eq.hourglass']!.names),
                    on: c.fastTime,
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(color: Colors.white24),
          if (onFactory != null) nav(Icons.factory, l.factory, onFactory),
          nav(Icons.menu_book, l.catalog, onCatalog),
          nav(Icons.table_restaurant, l.freeTable, onFree),
          nav(Icons.search, l.unknownTitle, () => c.startUnknown(DateTime.now())),
          nav(Icons.auto_awesome, l.lexikon, onLexikon),
          nav(Icons.edit_note, l.journal, onJournal),
          nav(Icons.settings, l.settings, onSettings),
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.label,
    this.on = false,
    this.lit = false,
    this.pulse = false,
  });
  final IconData icon;
  final String label;
  final bool on;
  final bool lit;
  final bool pulse;

  @override
  Widget build(BuildContext context) => Container(
    width: 80,
    margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
    decoration: BoxDecoration(
      color: on
          ? const Color(0xFFFFE066)
          : (pulse ? const Color(0xFFFF8A65) : const Color(0xFF795548)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 34, color: lit ? Colors.deepOrange : Colors.brown.shade900),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: on ? Colors.brown.shade900 : Colors.white),
        ),
      ],
    ),
  );
}

// ------------------------------------------------------------------ mascot

/// Bublík's face for a line: waving hello, cheering a win, worried at a
/// warning, thinking while explaining why.
Mood mascotMood(MascotLine? line) => switch (line) {
  null => Mood.wave,
  SimpleLine(key: 'welcome') => Mood.wave,
  SimpleLine(key: 'success') => Mood.cheer,
  SimpleLine(key: 'alarm' || 'goggles' || 'hood') => Mood.worried,
  WhyLine() => Mood.thinking,
  _ => Mood.happy,
};

class _Mascot extends StatefulWidget {
  const _Mascot({required this.line, required this.style});
  final MascotLine? line;
  final ArtStyle style;

  @override
  State<_Mascot> createState() => _MascotState();
}

class _MascotState extends State<_Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final sad = line is SimpleLine && {'alarm', 'goggles', 'hood'}.contains(line.key);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ClipOval(
          child: Image.asset(
            Art.mascot(widget.style, mascotMood(line)),
            key: const Key('mascotArt'),
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            // Without the picture, the drawn Bublík.
            errorBuilder: (_, _, _) => AnimatedBuilder(
              animation: _a,
              builder: (_, _) => CustomPaint(
                size: const Size(84, 100),
                painter: MascotPainter(_a.value * 60, happy: !sad),
              ),
            ),
          ),
        ),
        if (line != null)
          Container(
            constraints: const BoxConstraints(maxWidth: 360),
            margin: const EdgeInsets.only(bottom: 56, left: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Text(
              lineText(context, line),
              style: const TextStyle(fontSize: 16, color: Color(0xFF263238)),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ steps

class _StepsPanel extends StatelessWidget {
  const _StepsPanel({required this.controller});
  final LabController controller;

  @override
  Widget build(BuildContext context) {
    final t = controller.tracker!;
    final content = controller.content;
    return Container(
      width: 220,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xDD263238),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(context, t.experiment.title),
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < t.steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    t.isDone(i) ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: t.isDone(i) ? Colors.lightGreenAccent : Colors.white54,
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  ..._stepIcons(context, content, t.steps[i]),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _stepIcons(BuildContext context, ChemContent content, ExperimentStep s) {
    Widget vesselIcon(String id) => Icon(equipmentIcon(id), color: Colors.white);
    return switch (s) {
      AddStep(:final what, :final to) => [
        SizedBox(
          width: 22,
          height: 30,
          child: CustomPaint(
            painter: BottlePainter(
              bottleColor(content, content.reagents[what]!),
              solid: bottleIsSolid(content, content.reagents[what]!),
            ),
          ),
        ),
        const Icon(Icons.arrow_forward, color: Colors.white70, size: 18),
        vesselIcon(to),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            tr(context, content.reagents[what]!.names),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
      ],
      StirStep(:final vessel) => [const Icon(Icons.edit, color: Colors.white), vesselIcon(vessel)],
      IgniteStep(:final vessel) => [
        const Icon(Icons.whatshot, color: Colors.orangeAccent),
        vesselIcon(vessel),
      ],
      PredictStep() => [const Icon(Icons.help, color: Color(0xFFFFE066))],
      PourStep(:final from, :final to) => [
        vesselIcon(from),
        const Icon(Icons.arrow_forward, color: Colors.white70, size: 18),
        vesselIcon(to),
      ],
      HeatStep(:final vessel) || DryStep(:final vessel) => [
        const Icon(Icons.local_fire_department, color: Colors.orangeAccent),
        vesselIcon(vessel),
        if (s is DryStep) const Icon(Icons.wb_sunny, color: Colors.white70, size: 18),
      ],
      FlameStep(:final vessel) => [
        vesselIcon(vessel),
        const Icon(Icons.arrow_forward, color: Colors.white70, size: 18),
        const Icon(Icons.local_fire_department, color: Colors.orangeAccent),
      ],
      BalloonStep(:final vessel) => [
        Icon(equipmentIcon('eq.balloon'), color: const Color(0xFFFF6F91)),
        vesselIcon(vessel),
      ],
      HourglassStep() => [Icon(equipmentIcon('eq.hourglass'), color: Colors.white)],
      MeasureStep(:final vessel) => [
        Icon(equipmentIcon('eq.thermometer'), color: Colors.white),
        vesselIcon(vessel),
      ],
      DipStep(:final vessel) => [
        Icon(equipmentIcon('eq.ph_paper'), color: const Color(0xFFF2D21B)),
        vesselIcon(vessel),
      ],
      FunnelStep(:final vessel) => [
        Icon(equipmentIcon('eq.funnel'), color: Colors.white),
        vesselIcon(vessel),
      ],
      DistilStep(:final vessel) => [
        Icon(equipmentIcon('eq.distillation'), color: Colors.white),
        vesselIcon(vessel),
      ],
      CurrentStep(:final vessel) => [
        const Icon(Icons.bolt, color: Color(0xFFFFE066)),
        vesselIcon(vessel),
      ],
      BuretteStep(:final what, :final to) => [
        Icon(equipmentIcon('eq.burette'), color: Colors.white),
        const Icon(Icons.arrow_forward, color: Colors.white70, size: 18),
        vesselIcon(to),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            tr(context, content.reagents[what]!.names),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
      ],
    };
  }
}

// ------------------------------------------------------------------ prediction

class _Prediction extends StatelessWidget {
  const _Prediction({required this.controller});
  final LabController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = controller.tracker!.steps[controller.tracker!.predictIndex] as PredictStep;
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.predictTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < p.options.length; i++)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Material(
                        color: const Color(0xFF3D5A80),
                        borderRadius: BorderRadius.circular(24),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => controller.predict(i),
                          child: SizedBox(
                            width: 170,
                            height: 190,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(120, 120),
                                  painter: FxIconPainter(p.options[i]),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  fxLabel(l, p.options[i]),
                                  style: const TextStyle(color: Colors.white, fontSize: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ catalog

class _Catalog extends StatelessWidget {
  const _Catalog({
    required this.controller,
    required this.onPick,
    required this.onShow,
    required this.onClose,
    this.onFullGame,
  });
  final LabController controller;
  final VoidCallback? onFullGame;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onShow;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final exps = controller.content.experiments.values.where(controller.experimentOpen).toList();
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xF0263238),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 16),
                Text(
                  l.catalog,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close, color: Colors.white, size: 36),
                  tooltip: l.close,
                ),
              ],
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 4,
                padding: const EdgeInsets.all(12),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  for (final x in exps)
                    Material(
                      color: _playable(x) && !controller.experimentPaid(x)
                          ? const Color(0xFF3D5A80)
                          : const Color(0xFF37474F),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: controller.experimentPaid(x)
                            ? onFullGame
                            : _playable(x)
                            ? () => onPick(x.id)
                            : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // The picture gives way on short tiles (phones).
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 80, maxHeight: 80),
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: CustomPaint(painter: FxIconPainter(_picture(x))),
                                ),
                              ),
                            ),
                            Text(
                              tr(context, x.title),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < x.rewardStars + 1; i++)
                                  Icon(
                                    Icons.star,
                                    size: 20,
                                    color: i < (controller.progress.stars[x.id] ?? 0)
                                        ? const Color(0xFFFFE066)
                                        : Colors.white24,
                                  ),
                              ],
                            ),
                            if (controller.experimentPaid(x))
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock, color: Colors.white54, size: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    l.packOnly(packTitle(l, FreeTier.packOf(x)!)),
                                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                                  ),
                                ],
                              )
                            else if (!_playable(x))
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.factory, color: Colors.white54, size: 18),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        l.catalogNeedsFactory,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (x.show)
                              Tooltip(
                                message: l.bigShowLocked,
                                child: TextButton.icon(
                                  onPressed:
                                      controller.progress.showUnlocked(x) &&
                                          _playable(x) &&
                                          !controller.experimentPaid(x)
                                      ? () => onShow(x.id)
                                      : null,
                                  icon: Icon(
                                    controller.progress.showUnlocked(x)
                                        ? Icons.celebration
                                        : Icons.lock,
                                    size: 18,
                                  ),
                                  label: Text(l.bigShow),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _picture(Experiment x) {
    final p = x.steps.whereType<PredictStep>().first;
    return p.options[p.answer];
  }

  /// Every bottle is on the shelf (some come from the warehouse, §5.8).
  bool _playable(Experiment x) =>
      x.bottles.every((b) => controller.onShelf(controller.content.reagents[b]!));
}

// ------------------------------------------------------------------ unknown sample

/// The daily unknown sample (§14 M5): run tests, then name the bottle.
class _UnknownPanel extends StatelessWidget {
  const _UnknownPanel({required this.controller});
  final LabController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = controller;
    final u = c.unknown!;
    final content = c.content;
    String testName(UnknownTest t) => switch (t.kind) {
      'paper' => l.testPaper,
      'flame' => l.testFlame,
      _ => l.testDrop(tr(context, content.reagents[t.bottle]!.names)),
    };
    IconData testIcon(UnknownTest t) => switch (t.kind) {
      'paper' => equipmentIcon('eq.ph_paper'),
      'flame' => Icons.local_fire_department,
      _ => equipmentIcon('eq.dropper'),
    };
    return Container(
      width: 300,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xE6263238),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView(
        children: [
          Text(
            l.unknownTitle,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            c.unknownSolvedToday ? l.unknownSolvedToday : l.unknownHint,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in u.tests)
                ActionChip(
                  avatar: Icon(testIcon(t), size: 18),
                  label: Text(testName(t)),
                  onPressed: c.unknownTestsRun.contains(t.id) ? null : () => c.runUnknownTest(t),
                ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.4,
            children: [
              for (final b in u.options)
                Material(
                  color: c.unknownRight == true && b == u.answer
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF3D5A80),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => c.answerUnknown(b),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 26,
                          height: 36,
                          child: CustomPaint(
                            painter: BottlePainter(
                              bottleColor(content, content.reagents[b]!),
                              solid: bottleIsSolid(content, content.reagents[b]!),
                            ),
                          ),
                        ),
                        Text(
                          tr(context, content.reagents[b]!.names),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ blueprint

/// "From the test tube to the factory" (§14 M4): a test tube flies to the
/// factory button and turns into a blueprint.
class _BlueprintFlight extends StatefulWidget {
  const _BlueprintFlight({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<_BlueprintFlight> createState() => _BlueprintFlightState();
}

class _BlueprintFlightState extends State<_BlueprintFlight> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _a,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_a.value);
            final size = MediaQuery.sizeOf(context);
            // From the middle of the table to the drawer, where the factory button is.
            final from = Offset(size.width * 0.45, size.height * 0.45);
            final to = Offset(size.width * 0.62, size.height - 60);
            final p = Offset.lerp(from, to, t)! + Offset(0, -math.sin(t * math.pi) * 140);
            final blueprint = t > 0.5;
            return Stack(
              children: [
                Positioned(
                  left: p.dx - 32,
                  top: p.dy - 32,
                  child: Transform.scale(
                    scale: 1.4 - t * 0.6,
                    child: Icon(
                      blueprint ? Icons.description : Icons.science,
                      size: 64,
                      color: blueprint ? const Color(0xFF64B5F6) : const Color(0xFFFFE066),
                    ),
                  ),
                ),
                Positioned(
                  left: to.dx - 36,
                  top: to.dy - 36,
                  child: Opacity(
                    opacity: t,
                    child: const Icon(Icons.factory, size: 72, color: Colors.white),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ result

class _Result extends StatelessWidget {
  const _Result({required this.controller, required this.onAgain, required this.onNext});
  final LabController controller;
  final VoidCallback onAgain;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = controller.result!;
    final cards = [for (final id in r.cards) controller.content.cards[id]].whereType<Card>();
    final x = r.experiment == null ? null : controller.content.experiments[r.experiment];
    final rx = x?.success.rx == null ? null : controller.content.reactions[x!.success.rx];
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Container(
            width: 480,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: r.alarm ? const Color(0xFFB71C1C) : const Color(0xFF2E7D32),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  r.alarm ? l.alarmTitle : l.resultTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (r.alarm)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l.alarmText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < r.stars; i++)
                        const Icon(Icons.star, color: Color(0xFFFFE066), size: 54),
                    ],
                  ),
                if (rx != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: EquationView(
                      content: controller.content,
                      reaction: rx,
                      reverse: x!.success.reverse,
                      level: controller.progress.notation,
                    ),
                  ),
                const SizedBox(height: 12),
                for (final k in cards)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, color: Color(0xFF8E44AD)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${l.resultNewCard}: ${tr(context, k.kidName)}',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!r.alarm) FilledButton.tonal(onPressed: onAgain, child: Text(l.again)),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: onNext,
                      child: Text(r.alarm ? l.close : l.nextExperiment),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
