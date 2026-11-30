import 'package:chem_content/chem_content.dart';
import 'package:flutter/material.dart' hide Card;

import '../l10n/app_localizations.dart';
import '../parental_gate.dart';
import 'free_tier.dart';
import 'shop.dart';

/// The parental gate, then the full-game page (§13, Kids Category 1.3:
/// purchases only in a designated area behind the gate).
Future<void> openFullGame(BuildContext context, Shop shop, ChemContent content) async {
  if (!await parentalGate(context)) return;
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => FullGameScreen(shop: shop, content: content),
    ),
  );
}

/// What the full game adds, the price from the store, Buy and Restore.
class FullGameScreen extends StatefulWidget {
  const FullGameScreen({super.key, required this.shop, required this.content});
  final Shop shop;
  final ChemContent content;

  @override
  State<FullGameScreen> createState() => _FullGameScreenState();
}

class _FullGameScreenState extends State<FullGameScreen> {
  @override
  void initState() {
    super.initState();
    if (!widget.shop.owned) widget.shop.load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = widget.content;
    final paidContracts = c.factory.contracts.where((k) => k.chapter > FreeTier.chapters).length;
    final paidExperiments = c.experiments.values.where((x) => !FreeTier.experimentFree(x)).length;
    const text = TextStyle(color: Colors.white, fontSize: 20);
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      appBar: AppBar(title: Text(l.fullGame), backgroundColor: const Color(0xFF263238)),
      body: ListenableBuilder(
        listenable: widget.shop,
        builder: (context, _) {
          final s = widget.shop;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(l.fullGameIntro, style: text),
              const SizedBox(height: 16),
              for (final (icon, line) in [
                (Icons.factory, l.fullGameChapters(c.releasedChapters, paidContracts)),
                (Icons.science, l.fullGameExperiments(paidExperiments)),
                (Icons.public, l.fullGameMars),
              ])
                ListTile(
                  leading: Icon(icon, color: const Color(0xFF4FC3A1), size: 32),
                  title: Text(line, style: text),
                ),
              const SizedBox(height: 20),
              if (s.owned)
                Text(
                  l.fullGameOwned,
                  style: text.copyWith(color: const Color(0xFFFFE066), fontWeight: FontWeight.w800),
                )
              else ...[
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      key: const Key('fullGameBuy'),
                      onPressed: s.status == ShopStatus.ready && s.price != null ? s.buy : null,
                      icon: const Icon(Icons.lock_open),
                      label: Text(
                        s.price == null ? l.fullGame : l.fullGameBuy(s.price!),
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                    OutlinedButton(
                      key: const Key('fullGameRestore'),
                      onPressed: s.status == ShopStatus.busy || s.status == ShopStatus.loading
                          ? null
                          : s.restore,
                      child: Text(l.fullGameRestore),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (switch (s.status) {
                      ShopStatus.loading || ShopStatus.busy => l.fullGameWaiting,
                      ShopStatus.unavailable => l.fullGameUnavailable,
                      ShopStatus.failed => l.fullGameFailed,
                      _ => null,
                    }
                    case final String msg)
                  Text(msg, style: const TextStyle(color: Colors.white70, fontSize: 16)),
              ],
            ],
          );
        },
      ),
    );
  }
}
