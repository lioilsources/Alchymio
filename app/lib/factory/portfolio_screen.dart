import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../lexikon/equation_view.dart';
import '../lexikon/notation.dart';
import 'factory_controller.dart';

/// Portfolio (§5.8): every product with its medals for 10 / 100 / 1000
/// packets, a clean line and no waste.
class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key, required this.controller, required this.notation});
  final FactoryController controller;
  final int notation;

  static const _medals = ['bronze', 'silver', 'gold', 'clean', 'nowaste'];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = controller.state;
    final content = controller.content;
    final lang = Localizations.localeOf(context).languageCode;
    final products = s.delivered.entries.where((e) => e.value >= 1).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      appBar: AppBar(title: Text(l.portfolio), backgroundColor: const Color(0xFF1C262B)),
      body: products.isEmpty
          ? Center(
              child: Text(
                l.portfolioEmpty,
                style: const TextStyle(color: Colors.white70, fontSize: 18),
              ),
            )
          : GridView.extent(
              maxCrossAxisExtent: 260,
              padding: const EdgeInsets.all(12),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
              children: [
                for (final e in products)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF37474F),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            MatterDot(content, e.key, size: 26),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                notation >= 2
                                    ? formulaFor(content, e.key, lang)
                                    : wordFor(content, e.key, lang),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          l.portfolioMade(e.value.floor()),
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const Spacer(),
                        Wrap(
                          spacing: 4,
                          children: [
                            for (final m in _medals)
                              _Medal(kind: m, won: s.medals[e.key]?.contains(m) ?? false),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Medal extends StatelessWidget {
  const _Medal({required this.kind, required this.won});
  final String kind;
  final bool won;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (icon, color, label) = switch (kind) {
      'bronze' => (Icons.military_tech, const Color(0xFFCD7F32), l.medalBronze),
      'silver' => (Icons.military_tech, const Color(0xFFC0C0C0), l.medalSilver),
      'gold' => (Icons.military_tech, const Color(0xFFFFD54F), l.medalGold),
      'clean' => (Icons.eco, const Color(0xFF81C784), l.medalClean),
      _ => (Icons.recycling, const Color(0xFF4FC3F7), l.medalNoWaste),
    };
    return Tooltip(
      message: label,
      child: Icon(icon, size: 34, color: won ? color : Colors.white12),
    );
  }
}
