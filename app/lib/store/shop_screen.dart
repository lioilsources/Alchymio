import 'package:flutter/material.dart' hide Card;
import 'package:ol1n_liveops/ol1n_liveops.dart';

import '../l10n/app_localizations.dart';
import '../lab/lab_controller.dart';
import '../parental_gate.dart';
import 'free_tier.dart';
import 'shop.dart';

/// The parental gate, then the shop page (§13, Kids Category 1.3:
/// purchases only in a designated area behind the gate).
Future<void> openShop(BuildContext context, Shop shop, LabController lab) async {
  if (!await parentalGate(context)) return;
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ShopScreen(shop: shop, lab: lab),
    ),
  );
}

String packTitle(AppLocalizations l, Pack p) => switch (p) {
  Pack.metals => l.packMetals,
  Pack.colors => l.packColors,
  Pack.lab => l.packLab,
  Pack.factory => l.packFactory,
  Pack.styles => l.packStyles,
};

/// The packs on sale and the full game, prices from the store, Buy and Restore.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.shop, required this.lab, this.onBought, this.onLeft});
  final Shop shop;
  final LabController lab;

  /// A purchase made on this screen went through: the parent zone's happy
  /// moment (kids app: the only place the review prompt may come from).
  final void Function(String product)? onBought;

  /// The parent zone was left: cancels a review prompt still waiting, so it
  /// can never pop up in front of the child.
  final VoidCallback? onLeft;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  static const _text = TextStyle(color: Colors.white, fontSize: 20);
  static const _accent = Color(0xFF4FC3A1);

  List<Pack> get _packs => [
    for (final p in Pack.values)
      if (p.onSale) p,
  ];

  String get _full => FreeTier.fullFor(widget.lab.packsOwned);

  bool get _fullOwned => widget.lab.progress.fullGame || _packs.every(widget.lab.owns);

  String? _asked;
  bool _bought = false;

  void _onLab() {
    final p = _asked;
    if (p == null || _bought) return;
    final pack = Pack.ofProduct(p);
    final done = pack == null ? widget.lab.progress.fullGame || _fullOwned : widget.lab.owns(pack);
    if (!done) return;
    _bought = true;
    (widget.onBought ?? _happy)(p);
  }

  static void _happy(String _) => Ol1nLiveOps.review.happyMoment('pack_bought', parentZone: true);

  @override
  void dispose() {
    widget.lab.removeListener(_onLab);
    (widget.onLeft ?? Ol1nLiveOps.paywallClosed)();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.lab.addListener(_onLab);
    if (!_fullOwned) {
      // Every tier: buying a pack here moves the full game to the next one.
      widget.shop.load({
        for (var n = 0; n <= 4; n++) FreeTier.fullFor(n),
        for (final p in _packs)
          if (!widget.lab.owns(p)) p.product,
      });
    }
  }

  String _what(AppLocalizations l, Pack p) {
    final c = widget.lab.content;
    if (p == Pack.styles) return l.packStylesWhat;
    if (p == Pack.factory) {
      final contracts = c.factory.contracts.where((k) => k.chapter > FreeTier.chapters).length;
      return '${l.fullGameChapters(c.releasedChapters, contracts)}. ${l.fullGameMars}';
    }
    return l.packExperiments(FreeTier.experiments.values.where((x) => x == p).length);
  }

  Widget _buy(AppLocalizations l, String product, {required bool owned, Key? key}) {
    final s = widget.shop;
    if (owned) {
      return Text(
        l.packOwned,
        style: _text.copyWith(color: const Color(0xFFFFE066), fontWeight: FontWeight.w800),
      );
    }
    final price = s.prices[product];
    return FilledButton(
      key: key,
      onPressed: s.status == ShopStatus.ready && price != null
          ? () {
              _asked = product;
              s.buy(product);
            }
          : null,
      child: Text(price == null ? '…' : l.fullGameBuy(price)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      appBar: AppBar(title: Text(l.shop), backgroundColor: const Color(0xFF263238)),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.shop, widget.lab]),
        builder: (context, _) {
          final s = widget.shop;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(l.shopIntro, style: _text),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.lock_open, color: _accent, size: 32),
                title: Text(l.fullGame, style: _text.copyWith(fontWeight: FontWeight.w800)),
                subtitle: Text(l.fullGameAll, style: const TextStyle(color: Colors.white70)),
                trailing: _buy(l, _full, owned: _fullOwned, key: const Key('fullGameBuy')),
              ),
              const Divider(color: Colors.white24),
              for (final p in _packs)
                ListTile(
                  key: Key('pack.${p.name}'),
                  leading: Icon(
                    switch (p) {
                      Pack.factory => Icons.factory,
                      Pack.styles => Icons.palette,
                      _ => Icons.science,
                    },
                    color: _accent,
                    size: 32,
                  ),
                  title: Text(packTitle(l, p), style: _text),
                  subtitle: Text(_what(l, p), style: const TextStyle(color: Colors.white70)),
                  trailing: _buy(l, p.product, owned: widget.lab.owns(p)),
                ),
              const SizedBox(height: 20),
              if (_fullOwned)
                Text(
                  l.fullGameOwned,
                  style: _text.copyWith(
                    color: const Color(0xFFFFE066),
                    fontWeight: FontWeight.w800,
                  ),
                )
              else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    key: const Key('fullGameRestore'),
                    onPressed: s.status == ShopStatus.busy || s.status == ShopStatus.loading
                        ? null
                        : s.restore,
                    child: Text(l.fullGameRestore),
                  ),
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
