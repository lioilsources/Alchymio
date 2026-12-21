import 'package:flutter/material.dart' hide Card;

import 'art.dart';
import 'l10n/app_localizations.dart';
import 'lab/lab_controller.dart';
import 'lexikon/equation_view.dart';
import 'store/free_tier.dart';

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
            Text(
              l.styleTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final s in ArtStyle.values)
                  _StyleTile(
                    controller: controller,
                    style: s,
                    onSave: onSave,
                    onLocked: onFullGame,
                  ),
              ],
            ),
            if (!controller.owns(Pack.styles)) ...[
              const SizedBox(height: 6),
              Text(l.stylesLocked, style: const TextStyle(color: Colors.white54)),
            ],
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

String styleName(AppLocalizations l, ArtStyle s) => switch (s) {
  ArtStyle.flat => l.styleFlat,
  ArtStyle.clay => l.styleClay,
  ArtStyle.storybook => l.styleStorybook,
  ArtStyle.cartoon => l.styleCartoon,
};

/// One style: Bublík waving in it. A locked one opens the shop (behind the
/// parental gate) instead.
class _StyleTile extends StatelessWidget {
  const _StyleTile({
    required this.controller,
    required this.style,
    required this.onSave,
    this.onLocked,
  });
  final LabController controller;
  final ArtStyle style;
  final VoidCallback onSave;
  final VoidCallback? onLocked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locked = !style.free && !controller.owns(Pack.styles);
    final chosen = controller.artStyle == style;
    return InkWell(
      key: Key('style.${style.dir}'),
      borderRadius: BorderRadius.circular(16),
      onTap: locked
          ? onLocked
          : () {
              controller.setStyle(style);
              onSave();
            },
      child: Container(
        width: 108,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: chosen ? const Color(0xFFFFE066) : Colors.white24,
            width: chosen ? 4 : 2,
          ),
        ),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Opacity(
                    opacity: locked ? 0.5 : 1,
                    child: Image.asset(
                      Art.mascot(style, Mood.wave),
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(width: 92, height: 92),
                    ),
                  ),
                ),
                if (locked) const Icon(Icons.lock, color: Colors.white, size: 36),
              ],
            ),
            const SizedBox(height: 4),
            Text(styleName(l, style), style: const TextStyle(color: Colors.white, fontSize: 16)),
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
