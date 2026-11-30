import 'package:chemomat/factory/factory_controller.dart';
import 'package:chemomat/factory/factory_screen.dart';
import 'package:chemomat/factory/portfolio_screen.dart';
import 'package:chemomat/journal/journal_screen.dart';
import 'package:chemomat/l10n/app_localizations.dart';
import 'package:chemomat/main.dart' show chemoTheme;
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/lab_screen.dart';
import 'package:chemomat/lexikon/lexikon_screen.dart';
import 'package:chemomat/settings_screen.dart';
import 'package:flutter/material.dart' hide Card;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:factory_core/factory_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content, play, withSamples;
import 'lab_screen_test.dart' show frames, shots;

final _shotKey = GlobalKey();

/// Same switch as lab_screen_test: pictures only with `--dart-define=SHOTS=true`.
Future<void> shot(String name) async {
  if (!shots) return;
  await expectLater(find.byKey(_shotKey), matchesGoldenFile('goldens/$name.png'));
}

Widget wrap(Widget home, {Locale locale = const Locale('cs')}) => RepaintBoundary(
  key: _shotKey,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    theme: chemoTheme(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

void setSize(WidgetTester t) {
  t.view.physicalSize = const Size(1600, 900);
  t.view.devicePixelRatio = 1;
}

void main() {
  testWidgets('Lexikon: grid, card, periodic table', (t) async {
    setSize(t);
    final c = play('exp.oslnivy_horcik');
    c.result = null;
    await t.pumpWidget(wrap(LexikonScreen(controller: c, onTry: (_) {})));
    await t.pump();
    await shot('lexikon_spells');
    await t.tap(find.text('Oslnivý hořčík'));
    await t.pumpAndSettle();
    expect(find.text('Proč se to děje'), findsOneWidget);
    await shot('lexikon_card');
    await t.tap(find.text('Mistr'));
    await t.pumpAndSettle();
    await shot('lexikon_card_master');
    await t.tap(find.byIcon(Icons.arrow_back));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Prvky'));
    await t.pumpAndSettle();
    await shot('lexikon_elements');
    await t.tap(find.text('Mg'));
    await t.pumpAndSettle();
    expect(find.text('Máš ho čistý.'), findsOneWidget);
    await shot('lexikon_element_mg');
  });

  testWidgets('English Lexikon and equipment tab', (t) async {
    setSize(t);
    final c = LabController(content);
    await t.pumpWidget(
      wrap(
        LexikonScreen(controller: c, onTry: (_) {}),
        locale: const Locale('en'),
      ),
    );
    await t.pump();
    await t.tap(find.textContaining('Equipment'));
    await t.pumpAndSettle();
    await shot('lexikon_equipment_en');
  });

  testWidgets('journal and settings', (t) async {
    setSize(t);
    final c = play('exp.balonek');
    play('exp.krystaly_soli');
    await t.pumpWidget(wrap(JournalScreen(controller: c, onSave: () {})));
    await t.pump();
    expect(find.text('Balónek z droždí'), findsOneWidget);
    await shot('journal');
    await t.pumpWidget(wrap(SettingsScreen(controller: c, onSave: () {})));
    for (final level in [0, 2, 3]) {
      c.setNotation(level);
      await t.pump();
      await shot('settings_notation_$level');
    }
  });

  testWidgets('M2 equipment on the table', (t) async {
    setSize(t);
    for (final id in ['exp.balonek', 'exp.modra_bila_modra', 'exp.oslnivy_horcik']) {
      final c = LabController(content)..wearGoggles();
      await t.pumpWidget(wrap(LabScreen(key: ValueKey(id), controller: c, audio: false)));
      c.startExperiment(id);
      await frames(t, 0.3);
      await shot('lab_${id.substring(4)}_start');
    }
  });

  testWidgets('Factory: guide, salt works, flows', (t) async {
    setSize(t);
    final c = FactoryController(content);
    await t.pumpWidget(wrap(FactoryScreen(controller: c, notation: () => 1)));
    await frames(t, 0.3);
    await shot('factory_start');
    for (final g in FactoryController.guide.take(10)) {
      c.state.build(g.def, g.x, g.y, dir: g.dir);
    }
    for (final g in FactoryController.guide.skip(10)) {
      c.state.build(g.def, g.x, g.y, dir: g.dir);
    }
    for (var i = 0; i < 1500; i++) {
      c.state.step();
    }
    await frames(t, 0.3);
    await shot('factory_salt');
    c.tap((7, 10));
    await frames(t, 0.2);
    expect(c.inspectedEntity, isA<MachineEntity>());
    await shot('factory_inspector');
    c.closeInspector();
    c.toggleFlows();
    await frames(t, 0.2);
    await shot('factory_flows');
  });

  testWidgets('M4: thermometer, paper, big show, catalogue', (t) async {
    setSize(t);
    final c = LabController(content, progress: withSamples())..wearGoggles();
    await t.pumpWidget(wrap(LabScreen(key: const ValueKey('m4'), controller: c, audio: false)));
    c.startExperiment('exp.tepla_neutralizace');
    final v = c.vessels.first;
    c.tapBottle('bottle.naoh');
    c.addBottle(v, 'bottle.naoh');
    c.selectTool(LabTool.paper);
    c.tapVessel(v.id);
    c.selectTool(LabTool.thermometer);
    c.tapVessel(v.id);
    c.predict(1);
    await frames(t, 0.5);
    await shot('lab_m4_paper_thermometer');

    final s = LabController(content, progress: withSamples())..wearGoggles();
    s.progress.stars['exp.sopka'] = 2;
    await t.pumpWidget(wrap(LabScreen(key: const ValueKey('show'), controller: s, audio: false)));
    s.startExperiment('exp.sopka', show: true);
    final big = s.vessels.first;
    for (final b in ['bottle.soda', 'bottle.saponat', 'bottle.ocet']) {
      if (b == 'bottle.ocet') s.predict(1);
      s.tapBottle(b);
      s.addBottle(big, b);
      s.addBottle(big, b);
    }
    await frames(t, 1.5);
    await shot('lab_big_show');
  });

  testWidgets('M4: factory inspector, portfolio, machine card', (t) async {
    setSize(t);
    final c = FactoryController(content);
    c.state
      ..coins = 5000
      ..unlocks.addAll(['m.furnace', 'm.catalytic_reactor', 'cat.v2o5', 'land.k1']);
    final furnace = c.state.build('m.furnace', 8, 6) as MachineEntity;
    final cat = c.state.build('m.catalytic_reactor', 14, 6) as MachineEntity;
    c.state.setRecipe(cat.id, 0);
    c.state.storage['nacl'] = 0;
    for (final (s, n) in [('nacl', 140.0), ('h2o', 1200.0), ('o2', 40.0)]) {
      c.state.storage[s] = n;
      c.state.delivered[s] = n;
      c.state.medals[s] = {
        for (final e in medalSteps.entries)
          if (n >= e.value) e.key,
        if (s != 'o2') 'clean',
      };
    }
    await t.pumpWidget(wrap(FactoryScreen(controller: c, notation: () => 1)));
    c.tap((furnace.x, furnace.y));
    await frames(t, 0.3);
    await shot('factory_locked_recipe');
    c.tap((cat.x, cat.y));
    await frames(t, 0.3);
    await shot('factory_catalyst');
    await t.pumpWidget(wrap(PortfolioScreen(controller: c, notation: 1)));
    await frames(t, 0.3);
    await shot('factory_portfolio');

    final lab = LabController(content)..progress.cards.add('mach.catalytic_reactor');
    await t.pumpWidget(
      wrap(
        CardPage(controller: lab, card: content.cards['mach.catalytic_reactor']!, onTry: (_) {}),
      ),
    );
    await frames(t, 0.3);
    await shot('lexikon_machine_card');
  });

  testWidgets('M5: unknown sample, filter, distillation, Hofmann, flame test', (t) async {
    setSize(t);
    final c = LabController(content, progress: withSamples())..wearGoggles();
    await t.pumpWidget(wrap(LabScreen(key: const ValueKey('u'), controller: c, audio: false)));
    c.startUnknown(DateTime(2027, 5, 4));
    for (final x in c.unknown!.tests.take(4)) {
      c.runUnknownTest(x);
    }
    await frames(t, 1.5);
    await shot('lab_unknown');
    for (final id in ['exp.filtrace', 'exp.destilace', 'exp.hofmann', 'exp.plamenove_zkousky']) {
      final p = play(id, progress: withSamples());
      await t.pumpWidget(wrap(LabScreen(key: ValueKey(id), controller: p, audio: false)));
      p.result = null;
      await frames(t, 0.5);
      await shot('lab_${id.substring(4)}');
    }
  });

  testWidgets('M6: Mars, endless contract, molecule viewer', (t) async {
    setSize(t);
    final c = FactoryController(content);
    c.state.contractsDone.addAll(content.factory.contractsOf('map.k1').map((k) => k.id));
    c.state
      ..unlocks.add('map.mars')
      ..recipesRun.add('rx.zmydelneni')
      ..samples.addAll(['c18h35nao2', 'c3h8o3'])
      ..storage['c18h35nao2'] = 12;
    await t.pumpWidget(wrap(FactoryScreen(controller: c, notation: () => 1)));
    await frames(t, 0.3);
    expect(c.state.openContracts().single.id, startsWith('gen.'));
    await shot('factory_endless');
    c.enterMap('map.mars');
    await frames(t, 0.3);
    await shot('factory_mars');

    final lab = LabController(content)..progress.cards.addAll(['sub.c6h12o6', 'sub.nacl']);
    for (final id in ['sub.c6h12o6', 'sub.nacl']) {
      await t.pumpWidget(
        wrap(CardPage(key: ValueKey(id), controller: lab, card: content.cards[id]!, onTry: (_) {})),
      );
      await frames(t, 0.3);
      expect(find.text('Molekula'), findsOneWidget);
      await shot('lexikon_molecule_${id.substring(4)}');
    }
  });
}
