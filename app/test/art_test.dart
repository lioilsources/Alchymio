import 'dart:convert';
import 'dart:io';

import 'package:chemomat/art.dart';
import 'package:chemomat/lab/lab_controller.dart';
import 'package:chemomat/lab/lab_screen.dart' show mascotMood;
import 'package:chemomat/lab/progress.dart';
import 'package:chemomat/settings_screen.dart';
import 'package:chemomat/store/free_tier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lab_controller_test.dart' show content;
import 'store_test.dart' show wrap;

void main() {
  final picks =
      (jsonDecode(File('../tools/art/picks.json').readAsStringSync()) as Map)['picks'] as Map;

  test('every pick is packed, and every packed picture is a pick', () {
    final styles = ArtStyle.values.map((s) => s.dir).toList();
    final want = {
      for (final MapEntry(:key, :value) in picks.entries)
        for (var i = 0; i < styles.length; i++)
          if ((value as List)[i] != 0) 'assets/art/${styles[i]}/$key.webp',
    };
    final have = {
      for (final f in Directory('assets/art').listSync(recursive: true))
        if (f.path.endsWith('.webp')) f.path,
    };
    expect(have, want);
  });

  test('the flat style has every customer, machine, mood and map', () {
    bool has(String path) => File(path).existsSync();
    for (final g in content.factory.givers.keys) {
      expect(has(Art.giver(ArtStyle.flat, g)), isTrue, reason: g);
    }
    for (final m in content.machines.keys) {
      expect(has(Art.machine(ArtStyle.flat, m)), isTrue, reason: m);
    }
    for (final m in Mood.values) {
      expect(has(Art.mascot(ArtStyle.flat, m)), isTrue, reason: m.name);
    }
    for (final m in content.factory.maps.keys) {
      expect(has(Art.map(ArtStyle.flat, m)), isTrue, reason: m);
    }
  });

  test('pubspec lists every art folder', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final d in Directory('assets/art').listSync(recursive: true).whereType<Directory>()) {
      if (d.listSync().whereType<File>().isEmpty) continue;
      expect(pubspec, contains('- ${d.path}/'));
    }
  });

  test('a paid style shows only with the styles pack, and is saved', () {
    final lab = LabController(content, progress: ProgressStore())..setStyle(ArtStyle.clay);
    expect(lab.artStyle, ArtStyle.flat);
    lab.own(Pack.styles.product);
    expect(lab.artStyle, ArtStyle.clay);
    final again = ProgressStore.fromJson(lab.progress.toJson());
    expect(ArtStyle.parse(again.style), ArtStyle.clay);
    expect(ArtStyle.parse('nonsense'), ArtStyle.flat);
  });

  test('Bublík looks the part', () {
    expect(mascotMood(null), Mood.wave);
    expect(mascotMood(const SimpleLine('success')), Mood.cheer);
    expect(mascotMood(const SimpleLine('goggles')), Mood.worried);
    expect(mascotMood(const SimpleLine('pickBottle')), Mood.happy);
  });

  testWidgets('a locked style opens the shop, an owned one is chosen', (tester) async {
    final lab = LabController(content, progress: ProgressStore());
    var shop = 0, saved = 0;
    await tester.pumpWidget(
      wrap(SettingsScreen(controller: lab, onSave: () => saved++, onFullGame: () => shop++)),
    );
    await tester.ensureVisible(find.byKey(const Key('style.b-clay')));
    await tester.tap(find.byKey(const Key('style.b-clay')));
    await tester.pump();
    expect(shop, 1);
    expect(lab.artStyle, ArtStyle.flat);

    lab.own(Pack.styles.product);
    await tester.pump();
    await tester.tap(find.byKey(const Key('style.b-clay')));
    await tester.pump();
    expect(lab.artStyle, ArtStyle.clay);
    expect(saved, 1);
  });
}
