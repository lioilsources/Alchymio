import 'package:flutter/material.dart' hide Card;

import 'l10n/app_localizations.dart';
import 'lab/lab_controller.dart';
import 'lexikon/equation_view.dart';

/// Settings: the notation level (§3), with a live sample equation.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onSave,
    this.onFullGame,
    this.onCorrections,
    this.onRate,
  });
  final LabController controller;
  final VoidCallback onSave;

  /// Parental gate, then the full-game page (§13).
  final VoidCallback? onFullGame;

  /// The content changelog (DECISIONS §2.4).
  final VoidCallback? onCorrections;

  /// Parental gate, then the store page ("Rate the app").
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sample = controller.content.reactions['rx.h2_o2'];
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      appBar: AppBar(title: Text(l.settings), backgroundColor: const Color(0xFF263238)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              l.notationTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            SegmentedButton<int>(
              segments: [
                for (var i = 0; i < 4; i++)
                  ButtonSegment(value: i, label: Text(notationName(l, i))),
              ],
              selected: {controller.progress.notation},
              onSelectionChanged: (s) {
                controller.setNotation(s.first);
                onSave();
              },
            ),
            const SizedBox(height: 18),
            if (sample != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3D5A80),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: EquationView(
                  content: controller.content,
                  reaction: sample,
                  level: controller.progress.notation,
                ),
              ),
            const SizedBox(height: 24),
            if (onFullGame != null)
              ListTile(
                leading: Icon(
                  controller.progress.fullGame ? Icons.verified : Icons.lock,
                  color: Colors.white70,
                ),
                title: Text(l.shop, style: const TextStyle(color: Colors.white, fontSize: 20)),
                subtitle: Text(l.fullGameParents, style: const TextStyle(color: Colors.white54)),
                onTap: onFullGame,
              ),
            if (onCorrections != null)
              ListTile(
                leading: const Icon(Icons.fact_check, color: Colors.white70),
                title: Text(
                  l.corrections,
                  style: const TextStyle(color: Colors.white, fontSize: 20),
                ),
                subtitle: Text(
                  l.contentVersion(controller.content.contentVersion),
                  style: const TextStyle(color: Colors.white54),
                ),
                onTap: onCorrections,
              ),
            if (onRate != null)
              ListTile(
                key: const Key('rateApp'),
                leading: const Icon(Icons.star_rate, color: Colors.white70),
                title: Text(l.rateApp, style: const TextStyle(color: Colors.white, fontSize: 20)),
                subtitle: Text(l.fullGameParents, style: const TextStyle(color: Colors.white54)),
                onTap: onRate,
              ),
          ],
        ),
      ),
    );
  }
}

String notationName(AppLocalizations l, int level) => switch (level) {
  0 => l.notation0,
  1 => l.notation1,
  2 => l.notation2,
  _ => l.notation3,
};
