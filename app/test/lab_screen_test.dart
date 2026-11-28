import 'package:chem_content/io.dart';
import 'package:chemomat/l10n/app_localizations.dart';
import 'package:chemomat/main.dart' show chemoTheme;
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/lab_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

final content = loadContentDir('../packages/chem_content/data');

/// Screenshots for curating the look (§14 M1 STOP), not a regression check:
/// `flutter test test/lab_screen_test.dart --update-goldens --dart-define=SHOTS=true`
/// writes test/goldens/*.png (ignored by git; pixels differ per platform).
const shots = bool.fromEnvironment('SHOTS');

Future<void> shot(String name) async {
  if (!shots) return;
  await expectLater(find.byType(LabScreen), matchesGoldenFile('goldens/$name.png'));
}

Widget app(LabController c, {Locale locale = const Locale('cs')}) => MaterialApp(
  locale: locale,
  theme: chemoTheme(),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: LabScreen(controller: c, audio: false),
);

Future<void> frames(WidgetTester t, double seconds) async {
  for (var i = 0; i < seconds * 30; i++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

void main() {
  testWidgets('volcano renders and foams', (t) async {
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    final c = LabController(content);
    await t.pumpWidget(app(c));
    await frames(t, 0.5);
    await shot('lab_start');
    c.wearGoggles();
    c.startExperiment('exp.sopka');
    final v = c.vessels.single;
    c.tapBottle('bottle.soda');
    c.tapVessel(v.id);
    c.tapVessel(v.id);
    c.tapBottle('bottle.saponat');
    c.tapVessel(v.id);
    await frames(t, 0.5);
    await shot('lab_predict');
    c.predict(1);
    c.tapBottle('bottle.ocet');
    c.tapVessel(v.id);
    c.tapVessel(v.id);
    await frames(t, 1.2);
    await shot('lab_foam');
    await frames(t, 5);
    expect(c.result, isNotNull);
    await shot('lab_result');
  });

  testWidgets('catalog and cabbage rainbow', (t) async {
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    final c = LabController(content)..wearGoggles();
    await t.pumpWidget(app(c, locale: const Locale('en')));
    await t.tap(find.text('Experiments'));
    await frames(t, 0.3);
    await shot('lab_catalog');
    await t.tap(find.text('Red cabbage rainbow'));
    await frames(t, 0.3);
    final tubes = c.vessels;
    for (final (i, b) in [
      'bottle.ocet',
      'bottle.voda',
      'bottle.soda',
      'bottle.mydlova_voda',
    ].indexed) {
      c.tapBottle(b);
      c.tapVessel(tubes[i].id);
    }
    c.predict(1);
    c.selectTool(LabTool.dropper);
    c.tapBottle('bottle.zeli');
    for (final tube in tubes) {
      c.tapVessel(tube.id);
    }
    await frames(t, 1.5);
    c.result = null;
    await frames(t, 0.1);
    await shot('lab_rainbow');
  });
}
