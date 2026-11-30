import 'package:chem_content/chem_content.dart';
import 'package:chem_core/chem_core.dart' hide Material;
import 'package:flutter/material.dart' hide Card;

import '../l10n/app_localizations.dart';
import '../lab/lab_controller.dart';
import '../lab/widgets/bits.dart';
import '../lab/widgets/painters.dart';
import '../parental_gate.dart';
import '../factory/factory_view.dart' show machineIcon;
import 'equation_view.dart';
import 'molecule_view.dart';
import 'notation.dart';

const _bg = Color(0xFF263238);
const _tile = Color(0xFF3D5A80);
const _accent = Color(0xFFFFE066);

/// Card groups shown as tabs; `element` is the periodic table (§7.4).
const lexikonTabs = ['spell', 'substance', 'equipment', 'machine', 'process', 'element'];

/// The Lexikon of spells (§7): a grid per card type, silhouettes for locked
/// cards, collection percentages, and the periodic table.
class LexikonScreen extends StatefulWidget {
  const LexikonScreen({super.key, required this.controller, required this.onTry});
  final LabController controller;

  /// "Vyzkoušej": go to the LAB with the table ready for this card.
  final ValueChanged<String> onTry;

  @override
  State<LexikonScreen> createState() => _LexikonScreenState();
}

class _LexikonScreenState extends State<LexikonScreen> {
  String _tab = 'spell';
  late final Set<String> _reach = widget.controller.game.cards;

  LabController get c => widget.controller;

  List<Card> _cards(String tab) => [
    for (final k in c.content.cards.values)
      if (_reach.contains(k.id) &&
          (k.type == tab || (tab == 'process' && (k.type == 'warning' || k.type == 'concept'))))
        k,
  ];

  bool _open(Card k) => cardUnlocked(c.content, c.progress.cards, c.progress.seen, k);

  String _count(String tab) {
    if (tab == 'element') {
      final n = c.content.elements.keys
          .where((s) => elementState(c.content, c.progress.seen, s) != ElementState.none)
          .length;
      return '$n/${c.content.elements.length}';
    }
    final list = _cards(tab);
    return '${list.where(_open).length}/${list.length}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 32),
                  tooltip: l.close,
                ),
                Text(
                  l.lexikon,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final t in lexikonTabs)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              selected: _tab == t,
                              onSelected: (_) => setState(() => _tab = t),
                              label: Text('${tabLabel(l, t)}  ${_count(t)}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: _tab == 'element'
                  ? PeriodicTable(controller: c, onTry: widget.onTry)
                  : GridView.extent(
                      maxCrossAxisExtent: 200,
                      padding: const EdgeInsets.all(12),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.15,
                      children: [
                        for (final k in _cards(_tab))
                          _CardTile(
                            controller: c,
                            card: k,
                            open: _open(k),
                            onTap: () => openCard(context, c, k, widget.onTry),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

String tabLabel(AppLocalizations l, String t) => switch (t) {
  'spell' => l.typeSpell,
  'substance' => l.typeSubstance,
  'equipment' => l.typeEquipment,
  'process' => l.typeProcess,
  'machine' => l.typeMachine,
  _ => l.typeElement,
};

/// Opens a card, or shows its hint when it is still a silhouette (§7.3).
void openCard(BuildContext context, LabController c, Card k, ValueChanged<String> onTry) {
  if (!cardUnlocked(c.content, c.progress.cards, c.progress.seen, k)) {
    final hint = k.hint;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hint == null ? AppLocalizations.of(context).locked : tr(context, hint)),
      ),
    );
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CardPage(controller: c, card: k, onTry: onTry),
    ),
  );
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.controller,
    required this.card,
    required this.open,
    required this.onTap,
  });
  final LabController controller;
  final Card card;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: open ? _tile : const Color(0xFF37474F),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Opacity(
                opacity: open ? 1 : 0.25,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: _CardPicture(controller: controller, card: card, dark: !open),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                open ? tr(context, card.kidName) : '?',
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The picture of a card: what you see for spells, a swatch for
/// substances, an icon for equipment. Locked cards are drawn as a silhouette.
class _CardPicture extends StatelessWidget {
  const _CardPicture({required this.controller, required this.card, this.dark = false});
  final LabController controller;
  final Card card;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final content = controller.content;
    final Widget w = switch (card.type) {
      'substance' => Center(child: MatterDot(content, card.subject!, size: 48)),
      'equipment' => Icon(equipmentIcon(card.subject!), size: 54, color: Colors.white),
      'warning' => const Icon(Icons.warning_amber_rounded, size: 58, color: Color(0xFFFF8A65)),
      'machine' => Icon(machineIcon(card.subject!), size: 54, color: const Color(0xFFB0BEC5)),
      'concept' => const Icon(Icons.lightbulb, size: 54, color: Color(0xFFFFE066)),
      _ => CustomPaint(painter: FxIconPainter(seePictures(controller, card).first)),
    };
    if (!dark) return w;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
      child: w,
    );
  }
}

IconData equipmentIcon(String id) => switch (id) {
  'eq.goggles' => Icons.visibility,
  'eq.beaker' => Icons.local_drink,
  'eq.flask' => Icons.change_history,
  'eq.test_tube' || 'eq.rack' => Icons.science_outlined,
  'eq.spoon' => Icons.restaurant,
  'eq.dropper' => Icons.water_drop,
  'eq.rod' => Icons.edit,
  'eq.burner' => Icons.local_fire_department,
  'eq.splint' => Icons.whatshot,
  'eq.tripod' => Icons.table_bar,
  'eq.dish' => Icons.soup_kitchen,
  'eq.tongs' => Icons.content_cut,
  'eq.crucible' => Icons.coffee,
  'eq.balloon' => Icons.bubble_chart,
  'eq.hourglass' => Icons.hourglass_bottom,
  'eq.thermometer' => Icons.thermostat,
  'eq.ph_paper' => Icons.receipt_long,
  'eq.funnel' => Icons.filter_alt,
  'eq.burette' => Icons.colorize,
  'eq.distillation' => Icons.device_thermostat,
  'eq.hofmann' => Icons.electric_bolt,
  _ => Icons.handyman,
};

/// "Co uvidíš" pictures for a spell (§7.2): the experiment's right answer,
/// otherwise what the reaction's products and effects show.
List<String> seePictures(LabController c, Card card) {
  final x = c.experimentFor(card.id);
  if (x != null) {
    final p = x.steps.whereType<PredictStep>().firstOrNull;
    if (p != null) return [p.options[p.answer]];
  }
  final out = <String>{};
  final content = c.content;
  for (final id in card.rx) {
    final r = content.reactions[id];
    if (r == null) continue;
    for (final f in r.fx) {
      if (f.type == 'flame') out.add(f.params['color'] == '#FFFFFF' ? 'fx.light' : 'fx.flame');
      if (f.type == 'bang') out.add('fx.bang');
    }
    for (final t in r.equation.right) {
      final s = content.substances[t.id];
      if (s == null) continue;
      if (s.state == MatterState.g) out.add('fx.bubbles');
      if (s.isSolid && s.soluble == Solubility.no && r.conditions.medium == Medium.aq) {
        out.add('fx.precipitate');
      }
    }
  }
  if (out.isEmpty) out.add('fx.color');
  return out.toList();
}

// ------------------------------------------------------------------ card page

/// One Lexikon card (§7.2).
class CardPage extends StatefulWidget {
  const CardPage({super.key, required this.controller, required this.card, required this.onTry});
  final LabController controller;
  final Card card;
  final ValueChanged<String> onTry;

  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends State<CardPage> {
  late String _depth = switch (widget.controller.progress.notation) {
    <= 1 => 'wizard',
    2 => 'apprentice',
    _ => 'master',
  };

  LabController get c => widget.controller;
  ChemContent get content => c.content;
  Card get k => widget.card;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final level = c.progress.notation;
    final x = c.experimentFor(k.id);
    final home = x == null ? null : content.homeGuides[x.home];
    final rxs = [for (final id in k.rx) content.reactions[id]].whereType<Reaction>().toList();
    final canTry =
        k.type != 'warning' &&
        (x != null || (k.type == 'spell' && k.rx.any((r) => c.reach.reactions.contains(r))));
    // "Vyrob ve velkém" (§7.2): the machine that runs one of the card's reactions.
    final makeIn = k.type == 'spell' || k.type == 'process' ? c.machineFor(k) : null;
    // Only cards of the released chapters; later ones would stay silhouettes.
    final related = k.related.where(c.game.cards.contains).toList();
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 24, 24),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 32),
                  tooltip: l.close,
                ),
                SizedBox(
                  width: 72,
                  height: 72,
                  child: _CardPicture(controller: c, card: k),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context, k.kidName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        tr(context, k.name),
                        style: const TextStyle(color: Colors.white70, fontSize: 17),
                      ),
                    ],
                  ),
                ),
                if (canTry)
                  FilledButton.icon(
                    onPressed: () => widget.onTry(k.id),
                    icon: const Icon(Icons.science),
                    label: Text(l.tryIt),
                  ),
                if (makeIn != null && c.onMakeBig != null) ...[
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => c.onMakeBig!(makeIn),
                    icon: const Icon(Icons.factory),
                    label: Text(l.makeBig),
                  ),
                ],
              ],
            ),
            if (k.type == 'substance') ..._substance(context, l, level),
            for (final r in rxs) ...[
              _Section(l.sectionEquation),
              EquationView(content: content, reaction: r, level: level),
            ],
            if (k.type == 'spell' || k.type == 'process') ...[
              _Section(l.sectionSee),
              Row(
                children: [
                  for (final p in seePictures(c, k))
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Column(
                        children: [
                          CustomPaint(size: const Size(72, 72), painter: FxIconPainter(p)),
                          Text(fxLabel(l, p), style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            if (k.why.isNotEmpty) ...[
              _Section(l.sectionWhy),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'wizard', label: Text(l.depthWizard)),
                  ButtonSegment(value: 'apprentice', label: Text(l.depthApprentice)),
                  ButtonSegment(value: 'master', label: Text(l.depthMaster)),
                ],
                selected: {_depth},
                onSelectionChanged: (s) => setState(() => _depth = s.first),
              ),
              const SizedBox(height: 8),
              if (k.why[_depth] != null) _Body(tr(context, k.why[_depth]!)),
            ],
            if (k.about != null) ...[_Section(l.sectionAbout), _Body(tr(context, k.about!))],
            if (k.simplification != null) ...[
              _Section(l.sectionSimplification),
              _Body(tr(context, k.simplification!)),
            ],
            if (k.where != null) ...[_Section(l.sectionWhere), _Body(tr(context, k.where!))],
            if (rxs.isNotEmpty) ..._safety(context, l, rxs),
            if (x != null) ..._needs(context, l, x),
            if (related.isNotEmpty) ...[
              _Section(l.sectionRelated),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final id in related)
                    if (content.cards[id] case final r?)
                      ActionChip(
                        label: Text(
                          cardUnlocked(content, c.progress.cards, c.progress.seen, r)
                              ? tr(context, r.kidName)
                              : '?',
                        ),
                        onPressed: () => openCard(context, c, r, widget.onTry),
                      ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              children: [
                if (home != null && x!.homeReviewed)
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => HomeGuidePage(guide: home)),
                    ),
                    icon: const Icon(Icons.home),
                    label: Text(l.tryHome),
                  ),
                TextButton.icon(
                  onPressed: () => reportMistake(
                    context,
                    itemId: k.id,
                    contentVersion: content.contentVersion,
                    notation: level,
                  ),
                  icon: const Icon(Icons.flag_outlined, color: Colors.white70),
                  label: Text(l.reportMistake, style: const TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _substance(BuildContext context, AppLocalizations l, int level) {
    final s = content.substances[k.subject];
    if (s == null) return const [];
    final symbols = s.formula.composition.keys.toList();
    final mol = content.molecules[s.id];
    return [
      if (mol != null) ...[
        _Section(l.sectionMolecule),
        MoleculeView(content: content, molecule: mol, symbols: level >= 1),
      ],
      if (level >= 2) ...[
        _Section(l.sectionFormula),
        Text(
          s.formula.pretty,
          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
        ),
        if (level >= 3)
          Text(
            '${s.formula.molarMass.toStringAsFixed(2)} g/mol',
            style: const TextStyle(color: Colors.white70),
          ),
      ],
      _Section(l.typeElement),
      Wrap(
        spacing: 8,
        children: [
          for (final sym in symbols)
            if (content.elements[sym] case final e?)
              ActionChip(
                label: Text('${e.symbol}  ${tr(context, e.names)}'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ElementPage(controller: c, element: e, onTry: widget.onTry),
                  ),
                ),
              ),
        ],
      ),
      if (s.hazards.isNotEmpty) ...[
        _Section(l.sectionSafety),
        Row(
          children: [
            for (final h in s.hazards)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: CustomPaint(size: const Size(44, 44), painter: GhsPainter(h)),
              ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _safety(BuildContext context, AppLocalizations l, List<Reaction> rxs) {
    final hazards = <String>{
      for (final r in rxs)
        for (final t in r.equation.left) ...?content.substances[t.id]?.hazards,
    }.toList()..sort();
    final label = rxs.map((r) => r.safety).reduce((a, b) => a.index >= b.index ? a : b);
    return [
      _Section(l.sectionSafety),
      Row(
        children: [
          for (final h in hazards)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CustomPaint(size: const Size(40, 40), painter: GhsPainter(h)),
            ),
          Chip(
            avatar: Icon(switch (label) {
              Safety.home_ok => Icons.home,
              Safety.school => Icons.school,
              _ => Icons.videogame_asset,
            }),
            label: Text(switch (label) {
              Safety.home_ok => l.safetyHome,
              Safety.school => l.safetySchool,
              _ => l.safetyGame,
            }),
          ),
        ],
      ),
    ];
  }

  List<Widget> _needs(BuildContext context, AppLocalizations l, Experiment x) {
    final have = c.shelf(Shelf.kitchen).followedBy(c.shelf(Shelf.school)).map((b) => b.id).toSet();
    return [
      _Section(l.sectionNeeds),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final b in x.bottles)
            Chip(
              avatar: Icon(
                have.contains(b) ? Icons.check_circle : Icons.lock,
                color: have.contains(b) ? Colors.green : Colors.grey,
              ),
              label: Text(tr(context, content.reagents[b]!.names)),
            ),
          for (final e in x.equipment)
            Chip(
              avatar: Icon(equipmentIcon(e)),
              label: Text(tr(context, content.equipment[e]!.names)),
            ),
        ],
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(color: _accent, fontSize: 18, fontWeight: FontWeight.w800),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.35));
}

// ------------------------------------------------------------------ home guide

/// "Zkus doma s dospělým": a separate text, shown only when reviewed.
class HomeGuidePage extends StatelessWidget {
  const HomeGuidePage({super.key, required this.guide});
  final HomeGuide guide;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    List<String> pick(Map<String, List<String>> m) => m[lang] ?? m['en'] ?? const [];
    Widget list(List<String> lines, {bool numbered = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++)
          _Body(numbered ? '${i + 1}. ${lines[i]}' : '• ${lines[i]}'),
      ],
    );
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(title: Text(l.tryHome), backgroundColor: _bg),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _Section(l.homeSafety),
          list(pick(guide.safety)),
          _Section(l.homeItems),
          list(pick(guide.items)),
          _Section(l.homeSteps),
          list(pick(guide.steps), numbered: true),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ elements

/// The element collection as a periodic table (§7.4): half lit when met in
/// a compound, fully lit when met pure.
class PeriodicTable extends StatelessWidget {
  const PeriodicTable({super.key, required this.controller, required this.onTry});
  final LabController controller;
  final ValueChanged<String> onTry;

  @override
  Widget build(BuildContext context) {
    final content = controller.content;
    return LayoutBuilder(
      builder: (context, box) {
        final cell = ((box.maxWidth - 24) / 18).clamp(12.0, 64.0);
        final h = ((box.maxHeight - 24) / 10.4).clamp(12.0, 64.0);
        return Center(
          child: SizedBox(
            width: cell * 18,
            height: h * 10.4,
            child: Stack(
              children: [
                for (final e in content.elements.values)
                  () {
                    final (row, colIndex) = tablePosition(e.z);
                    final state = elementState(content, controller.progress.seen, e.symbol);
                    return Positioned(
                      left: colIndex * cell,
                      top: (row >= 8 ? row + 0.4 : row) * h,
                      width: cell - 2,
                      height: h - 2,
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ElementPage(controller: controller, element: e, onTry: onTry),
                          ),
                        ),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: switch (state) {
                              ElementState.pure => _accent,
                              ElementState.compound => const Color(0xFF8FA9C9),
                              ElementState.none => const Color(0xFF37474F),
                            },
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: FittedBox(
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Text(
                                e.symbol,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: state == ElementState.none
                                      ? Colors.white38
                                      : const Color(0xFF263238),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }(),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// An element card: names, state, and the substances where it was met.
class ElementPage extends StatelessWidget {
  const ElementPage({
    super.key,
    required this.controller,
    required this.element,
    required this.onTry,
  });
  final LabController controller;
  final ElementInfo element;
  final ValueChanged<String> onTry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final content = controller.content;
    final seen = controller.progress.seen;
    final state = elementState(content, seen, element.symbol);
    final met = substancesWith(content, seen, element.symbol);
    final mass = elements[element.symbol]?.mass;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(backgroundColor: _bg, title: Text(tr(context, element.names))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: state == ElementState.pure ? _accent : const Color(0xFF8FA9C9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  element.symbol,
                  style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Body('Z = ${element.z}'),
                  if (mass != null && controller.progress.notation >= 3)
                    _Body('${mass.toStringAsFixed(2)} g/mol'),
                  _Body(switch (state) {
                    ElementState.pure => l.elementPure,
                    ElementState.compound => l.elementCompound,
                    ElementState.none => l.elementNone,
                  }),
                ],
              ),
            ],
          ),
          if (met.isNotEmpty) ...[
            _Section(l.elementMet),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in met)
                  ActionChip(
                    avatar: MatterDot(content, id, size: 18),
                    label: Text(
                      controller.progress.notation >= 2
                          ? formulaFor(content, id)
                          : wordFor(content, id, Localizations.localeOf(context).languageCode),
                    ),
                    onPressed: () {
                      final card = content.cards.values
                          .where((k) => k.type == 'substance' && k.subject == id)
                          .firstOrNull;
                      if (card != null) openCard(context, controller, card, onTry);
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
