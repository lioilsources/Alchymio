// Gameplay videos (YouTube, Shorts, TikTok): one take through the LAB, the
// Lexikon and the Factory, played with real taps on a simulator. A finger
// marker shows every touch. `bin/record_video.sh` runs this, records the
// simulator screen and cuts the clips; see docs/video.md.
//
// Lines the host script reads from the log:
//   VIDEO_START            start recording now
//   MARK <name>            a clip starts or ends here
//   CAPTION <text>         a subtitle from here until the next one
//   VIDEO_END              stop recording
import 'dart:math' as math;

import 'package:chemomat/app_state.dart';
import 'package:chemomat/factory/factory_controller.dart';
import 'package:chemomat/factory/factory_screen.dart';
import 'package:chemomat/factory/factory_view.dart' show FactoryGame, cellPx;
import 'package:chemomat/l10n/app_localizations.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/lab_screen.dart';
import 'package:chemomat/lab/scene/lab_game.dart';
import 'package:chemomat/main.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Where the finger marker is, and a counter that restarts its tap ripple.
final _finger = ValueNotifier<(Offset, int)?>(null);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('gameplay video tour', (t) async {
    final container = ProviderContainer();
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              ChemoMatApp(),
              Positioned.fill(child: IgnorePointer(child: _FingerLayer())),
            ],
          ),
        ),
      ),
    );

    // Real time only: the engine draws frames on its own (fully live). An
    // extra pump would add frames and make the LAB run fast.
    Future<void> run(double seconds) =>
        t.binding.delayed(Duration(milliseconds: (seconds * 1000).round()));

    final lab = await container.read(labControllerProvider.future);
    final factory = await container.read(factoryControllerProvider.future);
    await run(2);

    // Every bottle the warehouse can send, as after a while in the Factory.
    final c = lab;
    c.progress.samples.addAll({
      for (final b in c.content.reagents.values)
        if (b.storage != null) b.storage!,
      for (final q in c.content.equipment.values)
        if (q.storage != null) q.storage!,
    });
    c.refreshShelf();
    await run(0.5);

    final l = AppLocalizations.of(t.element(find.byType(LabScreen)));
    final lang = Localizations.localeOf(t.element(find.byType(LabScreen))).languageCode;
    String name(Map<String, String> names) => names[lang] ?? names.values.first;
    Finder title(String experiment) => find.text(name(c.content.experiments[experiment]!.title));

    // ------------------------------------------------------------ touches

    Future<void> moveFinger(Offset to, {double seconds = 0.45}) async {
      final from = _finger.value?.$1;
      if (from == null) {
        _finger.value = (to, 0);
        await run(0.25);
        return;
      }
      final steps = math.max(1, (seconds / 0.016).round());
      for (var i = 1; i <= steps; i++) {
        final k = Curves.easeInOut.transform(i / steps);
        _finger.value = (Offset.lerp(from, to, k)!, _finger.value!.$2);
        await run(0.016);
      }
    }

    void ripple() => _finger.value = (_finger.value!.$1, _finger.value!.$2 + 1);

    Future<void> tapAt(Offset p, {double after = 0.6}) async {
      await moveFinger(p);
      ripple();
      await t.tapAt(p);
      await run(after);
    }

    Future<void> tap(Finder f, {double after = 0.6}) async {
      await t.ensureVisible(f.first);
      await run(0.2);
      await tapAt(t.getCenter(f.first), after: after);
    }

    void caption(String s) => debugPrint('CAPTION $s');
    void mark(String s) => debugPrint('MARK $s');

    // ------------------------------------------------------------ LAB helpers

    Finder gameOf<T>() => find.byWidgetPredicate((w) => w is GameWidget && w.game is T);

    /// Table coordinates → screen, the same fit as LabGame.onGameResize.
    Offset onTable(double x, double y) {
      final r = t.getRect(gameOf<LabGame>());
      final zoom = math.min(r.width / LabLayout.width, r.height / LabLayout.height);
      final bx = -(r.width / zoom - LabLayout.width) / 2;
      final by = -(r.height / zoom - LabLayout.height) / 2;
      return r.topLeft + Offset((x - bx) * zoom, (y - by) * zoom);
    }

    Offset vesselAt(TableVessel v) => onTable(v.x, LabLayout.tableY - v.lift - 55);
    Offset burner() => onTable(c.burnerX!, LabLayout.tableY + 50);
    // The shelf labels (the steps panel names the bottles too).
    Finder bottle(String id) => find.byWidgetPredicate(
      (w) => w is Text && w.data == name(c.content.reagents[id]!.names) && w.style?.fontSize == 11,
    );
    Finder predictOption(int i) => find
        .byWidgetPredicate((w) => w is InkWell && w.borderRadius == BorderRadius.circular(24))
        .at(i);

    /// Scrolls a lazily built strip (the shelf by default) until [f] shows.
    Future<void> reach(Finder f, [Finder? strip]) async {
      if (f.hitTestable().evaluate().isNotEmpty) return;
      final shelf = t.state<ScrollableState>(strip ?? find.byType(Scrollable).first).position;
      for (final target in [0.0, shelf.maxScrollExtent * 0.5, shelf.maxScrollExtent]) {
        await shelf.animateTo(
          target,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
        await run(0.2);
        if (f.hitTestable().evaluate().isNotEmpty) return;
      }
    }

    Future<void> pour(String bottleId, TableVessel v, int times) async {
      await reach(bottle(bottleId));
      await tap(bottle(bottleId), after: 0.4);
      for (var i = 0; i < times; i++) {
        await tapAt(vesselAt(v), after: 0.7);
      }
    }

    /// Drags a vessel along the table to [x] (with the finger on it).
    Future<void> slide(TableVessel v, double x) async {
      await moveFinger(vesselAt(v));
      final from = v.x;
      const steps = 40;
      for (var i = 1; i <= steps; i++) {
        c.moveVessel(v.id, from + (x - from) * Curves.easeInOut.transform(i / steps));
        _finger.value = (vesselAt(v), _finger.value!.$2);
        await run(0.016);
      }
      c.dropVessel(v.id);
      await run(0.2);
    }

    Future<void> openCatalog() => tap(find.text(l.catalog));

    // ============================================================ take
    debugPrint('VIDEO_START');
    await run(1.5);

    // 1. Volcano.
    mark('lab_start');
    caption('Nejdřív bezpečnost: brýle!');
    await tap(find.text(l.wearGoggles), after: 0.8);
    caption('Vyber si pokus');
    await openCatalog();
    await run(0.8);
    await tap(title('exp.sopka'), after: 1);
    caption('Jedlá soda do kádinky');
    final beaker = c.vessels.first;
    await pour('bottle.soda', beaker, 2);
    caption('Kapka saponátu');
    await pour('bottle.saponat', beaker, 1);
    caption('Co se stane, když přidám ocet?');
    await run(1.2);
    await tap(predictOption(1), after: 0.8);
    caption('Ocet… a teď!');
    await pour('bottle.ocet', beaker, 2);
    caption('Bublá! Soda + ocet = oxid uhličitý');
    await run(3.5);
    // A right prediction opens the Big Show: the same volcano, huge.
    caption('Správná předpověď odemkne Velkou show');
    await tap(find.text(l.nextExperiment), after: 1);
    await tap(
      find.descendant(
        of: find.ancestor(of: title('exp.sopka'), matching: find.byType(Material)).first,
        matching: find.text(l.bigShow),
      ),
      after: 1.2,
    );
    final big = c.vessels.first;
    caption('Velká show: obří sopka!');
    await pour('bottle.soda', big, 2);
    await pour('bottle.saponat', big, 1);
    await run(0.6);
    await tap(predictOption(1), after: 0.6);
    await pour('bottle.ocet', big, 2);
    caption('Soda + ocet = oxid uhličitý');
    _finger.value = null;
    await run(8);
    mark('volcano_end');

    // 2. Flame colours.
    caption('Barvy plamene');
    if (c.result != null) await tap(find.text(l.nextExperiment), after: 1);
    if (find.byType(GridView).evaluate().isEmpty) await openCatalog();
    await run(0.6);
    await t.scrollUntilVisible(
      title('exp.plamenove_zkousky'),
      300,
      scrollable: find.descendant(of: find.byType(GridView), matching: find.byType(Scrollable)),
    );
    await run(0.8);
    await tap(title('exp.plamenove_zkousky'), after: 1);
    final tongs = c.vessels.where((v) => v.equipment.id == 'eq.tongs').toList();
    caption('Sůl, skořápka a modrá skalice');
    await pour('bottle.sul', tongs[0], 1);
    await pour('bottle.skorapka', tongs[1], 1);
    await tap(find.byTooltip(l.schoolShelf));
    await pour('bottle.skalice', tongs[2], 1);
    caption('Jakou barvu bude mít plamen?');
    await run(1);
    await tap(predictOption(1), after: 0.6);
    caption('Zapal kahan');
    for (var i = 0; i < 3; i++) {
      await tapAt(burner(), after: 0.35);
    }
    for (final (i, v) in tongs.indexed) {
      caption(['Sodík svítí žlutě', 'Vápník cihlově červeně', 'Měď zeleně'][i]);
      final home = v.x;
      await slide(v, c.burnerX!);
      await run(2.2);
      await slide(v, home);
    }
    _finger.value = null;
    caption('Každý kov má svou barvu plamene');
    await run(3);
    mark('lab_end');

    // 3. Lexikon.
    mark('lexikon_start');
    if (c.result != null) {
      c.result = null;
      c.freeTable();
    }
    caption('Každý pokus přidá kartu do Lexikonu kouzel');
    await run(0.5);
    await tap(find.text(l.lexikon), after: 1.2);
    final flameCard = find.text(name(c.content.cards['spell.plamenove_zkousky']!.kidName));
    await t.scrollUntilVisible(
      flameCard,
      200,
      scrollable: find.descendant(of: find.byType(GridView), matching: find.byType(Scrollable)),
    );
    await run(0.8);
    await tap(flameCard, after: 2.5);
    caption('Vysvětlení pro začátečníky i pro mistry');
    _finger.value = null;
    await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await run(2);
    await tap(find.text(l.depthMaster), after: 2.5);
    caption('A periodická tabulka');
    _finger.value = null;
    await t.drag(find.byType(Scrollable).last, const Offset(0, 600));
    await run(0.8);
    await tap(find.byIcon(Icons.arrow_back), after: 0.8);
    await tap(find.textContaining(l.typeElement), after: 1.5);
    await tap(find.text('Cu'), after: 2.5);
    _finger.value = null;
    mark('lexikon_end');
    Navigator.of(t.element(find.byType(Scaffold).last)).popUntil((r) => r.isFirst);
    await run(1);

    // 4. Factory.
    mark('factory_start');
    caption('Ve Fabrice stavíš chemii ve velkém');
    await tap(find.text(l.factory), after: 1.5);
    final f = factory;
    FactoryGame game() => t.widget<GameWidget>(gameOf<FactoryGame>()).game! as FactoryGame;
    Offset cell(int x, int y) {
      final g = game();
      final r = t.getRect(gameOf<FactoryGame>());
      final p = (Offset((x + 0.5) * cellPx, (y + 0.5) * cellPx) - g.pan) * g.zoom;
      return r.topLeft + p;
    }

    Finder tool(String def) {
      final label = defName(t.element(find.byType(FactoryScreen)), f, def);
      return find.byWidgetPredicate((w) => w is Text && w.data == label && w.style?.fontSize == 11);
    }

    Future<void> pick(String def) async {
      if (f.selected == def) return;
      await reach(
        tool(def),
        find
            .byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right)
            .last,
      );
      await tap(tool(def), after: 0.3);
    }

    caption('Solární panel, čerpadlo mořské vody, odparka');
    for (final g in FactoryController.guide) {
      if (f.state.at((g.x, g.y))?.def == g.def) continue;
      await pick(g.def);
      await moveFinger(cell(g.x, g.y), seconds: 0.25);
      ripple();
      if (f.isLine(g.def)) {
        f.state.build(g.def, g.x, g.y, dir: g.dir);
        await run(0.12);
      } else {
        f.state.build(g.def, g.x, g.y, dir: g.dir);
        await run(0.6);
      }
      if (g.def == 'p.belt' && g.y == 10 && g.x == 9) caption('Pás odveze sůl do skladu');
    }
    f.pick(f.selected!);
    _finger.value = null;
    caption('Z mořské vody je sůl');
    await run(4);
    caption('…a za chvíli je jí dost na zakázku');
    for (var i = 0; i < 40; i++) {
      for (var k = 0; k < 40; k++) {
        f.state.step();
      }
      await run(0.05);
    }
    await run(1);
    final deliver = find.text(l.deliver);
    if (deliver.evaluate().isNotEmpty) {
      caption('Odevzdej a odemkni další stroj');
      await tap(deliver, after: 3);
    }
    _finger.value = null;
    caption('ChemoMat: skutečná chemie hrou');
    await run(3);
    mark('factory_end');
    debugPrint('VIDEO_END');
    await run(1);
  });
}

/// A soft round finger mark with a ripple on every tap.
class _FingerLayer extends StatelessWidget {
  const _FingerLayer();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _finger,
    builder: (context, v, _) {
      if (v == null) return const SizedBox.shrink();
      final (p, taps) = v;
      return Stack(
        children: [
          Positioned(
            left: p.dx - 40,
            top: p.dy - 40,
            width: 80,
            height: 80,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(taps),
              tween: Tween(begin: taps == 0 ? 1 : 0, end: 1),
              duration: const Duration(milliseconds: 450),
              builder: (context, k, _) => CustomPaint(painter: _FingerPainter(k)),
            ),
          ),
        ],
      );
    },
  );
}

class _FingerPainter extends CustomPainter {
  _FingerPainter(this.k);
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (k < 1) {
      canvas.drawCircle(
        c,
        18 + 22 * k,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Colors.white.withValues(alpha: 1 - k),
      );
    }
    final press = k < 1 ? 0.85 + 0.15 * k : 1.0;
    canvas.drawCircle(c, 18 * press, Paint()..color = Colors.white.withValues(alpha: 0.55));
    canvas.drawCircle(
      c,
      18 * press,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.black.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_FingerPainter old) => old.k != k;
}
