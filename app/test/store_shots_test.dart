// Store screenshots (M7) in the sizes App Store and Google Play ask for,
// Czech and English. Only with pictures switched on:
//
//   flutter test test/store_shots_test.dart --dart-define=SHOTS=true
//
// The files land in test/goldens/store/<size>/<lang>/ (not in git).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:chemomat/factory/factory_controller.dart';
import 'package:chemomat/factory/factory_screen.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/lab_screen.dart';
import 'package:chemomat/lexikon/lexikon_screen.dart';
import 'package:chemomat/store/free_tier.dart';
import 'package:chemomat/store/shop.dart';
import 'package:chemomat/store/shop_screen.dart';
import 'package:flutter/material.dart' hide Card;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content, play, withSamples;
import 'lab_screen_test.dart' show frames, shots;
import 'screens_test.dart' show wrap;

/// Pixel size and pixel ratio (landscape).
const sizes = {
  'ipad_13': (Size(2752, 2064), 2.0),
  'iphone_69': (Size(2868, 1320), 3.0),
  'play_tablet': (Size(2560, 1600), 2.0),
  'play_phone': (Size(1920, 1080), 2.0),
};

final _key = GlobalKey();

/// Icons and the system font as on a device (tests draw boxes without them);
/// from the Flutter SDK, only for these pictures.
Future<void> _realFonts() async {
  final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (file.existsSync()) {
        loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
      }
    }
    await loader.load();
  }

  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
}

void main() {
  setUpAll(() async {
    if (shots) await _realFonts();
  });
  for (final MapEntry(key: name, value: (px, ratio)) in sizes.entries) {
    for (final lang in ['cs', 'en']) {
      testWidgets('store shots $name $lang', (t) async {
        if (!shots) return;
        t.view.physicalSize = px;
        t.view.devicePixelRatio = ratio;
        addTearDown(t.view.reset);
        final locale = Locale(lang);
        var n = 0;
        Future<void> pic(String what) async {
          n++;
          // Pictures (WebP assets, Flame sprites) decode in real time.
          for (var i = 0; i < 3; i++) {
            await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
            await t.pump(const Duration(milliseconds: 50));
          }
          final box = t.renderObject<RenderRepaintBoundary>(find.byKey(_key));
          await t.runAsync(() async {
            final image = await box.toImage(pixelRatio: ratio);
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('test/goldens/store/$name/$lang/${n}_$what.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        }

        Widget page(Widget w) => RepaintBoundary(
          key: _key,
          child: wrap(w, locale: locale),
        );

        // 1. The Big Show: the volcano over the whole table.
        final s = LabController(content, progress: withSamples())..wearGoggles();
        s.progress.stars['exp.sopka'] = 2;
        await t.pumpWidget(
          page(LabScreen(key: const ValueKey('show'), controller: s, audio: false)),
        );
        s.startExperiment('exp.sopka', show: true);
        final big = s.vessels.first;
        for (final b in ['bottle.soda', 'bottle.saponat', 'bottle.ocet']) {
          if (b == 'bottle.ocet') s.predict(1);
          s.tapBottle(b);
          s.addBottle(big, b);
          s.addBottle(big, b);
        }
        await frames(t, 1.5);
        await pic('lab_show');

        // 2. The Factory: salt works running.
        final f = FactoryController(content);
        await t.pumpWidget(
          page(FactoryScreen(key: const ValueKey('f'), controller: f, notation: () => 1)),
        );
        for (final g in FactoryController.guide) {
          f.state.build(g.def, g.x, g.y, dir: g.dir);
        }
        for (var i = 0; i < 1500; i++) {
          f.state.step();
        }
        await frames(t, 0.3);
        await pic('factory');

        // 3. A spell card of the Lexikon.
        final c = play('exp.oslnivy_horcik')..result = null;
        final spell =
            content.cards['spell.oslnivy_horcik'] ??
            content.cards.values.firstWhere((k) => k.type == 'spell');
        await t.pumpWidget(
          page(CardPage(key: const ValueKey('card'), controller: c, card: spell, onTry: (_) {})),
        );
        await frames(t, 0.3);
        await pic('lexikon_card');

        // 4. A molecule.
        final m = LabController(content)..progress.cards.add('sub.c6h12o6');
        await t.pumpWidget(
          page(
            CardPage(
              key: const ValueKey('mol'),
              controller: m,
              card: content.cards['sub.c6h12o6']!,
              onTry: (_) {},
            ),
          ),
        );
        await frames(t, 0.3);
        await t.scrollUntilVisible(find.byType(CustomPaint).last, 300);
        await frames(t, 0.2);
        await pic('molecule');

        // 5. Mars.
        final mars = FactoryController(content);
        mars.state
          ..contractsDone.addAll(content.factory.contractsOf('map.k1').map((k) => k.id))
          ..unlocks.add('map.mars');
        await t.pumpWidget(
          page(FactoryScreen(key: const ValueKey('mars'), controller: mars, notation: () => 1)),
        );
        mars.enterMap('map.mars');
        await frames(t, 0.3);
        await pic('mars');

        // 6. The shop page, for the in-app purchase review (not a store screenshot).
        final buyer = LabController(content);
        final shop = Shop(_UsdStore(), owned: {}, onOwned: buyer.own);
        await t.pumpWidget(const SizedBox()); // drops the Mars snack bar
        await t.pumpWidget(page(ShopScreen(key: const ValueKey('shop'), shop: shop, lab: buyer)));
        await frames(t, 0.3);
        await pic('shop');
      });
    }
  }
}

/// US prices as the stores show them, for the shop picture.
class _UsdStore implements ShopBackend {
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Map<String, String>> prices(Set<String> products) async => {
    for (final p in products) p: p == FreeTier.full ? r'$4.99' : r'$0.99',
  };

  @override
  Future<void> buy(String product) async {}

  @override
  Future<void> restore() async {}

  @override
  Stream<(String, ShopEvent)> events() => const Stream.empty();
}
