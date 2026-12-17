import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// What the store said about a product.
enum ShopEvent { owned, pending, failed, canceled }

/// The store behind the pack and full-game purchases; a fake one in tests.
abstract class ShopBackend {
  Future<bool> isAvailable();

  /// Localised prices of the [products] the store knows.
  Future<Map<String, String>> prices(Set<String> products);
  Future<void> buy(String product);
  Future<void> restore();

  /// Every purchase update as (product id, event).
  Stream<(String, ShopEvent)> events();
}

/// App Store / Google Play through `in_app_purchase`. The store is asked
/// only when a parent opens the shop page or taps Restore (U7).
class StoreBackend implements ShopBackend {
  InAppPurchase get _iap => InAppPurchase.instance;
  final _products = <String, ProductDetails>{};

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<Map<String, String>> prices(Set<String> products) async {
    final r = await _iap.queryProductDetails(products);
    for (final p in r.productDetails) {
      _products[p.id] = p;
    }
    return {for (final p in r.productDetails) p.id: p.price};
  }

  @override
  Future<void> buy(String product) async {
    if (!_products.containsKey(product)) await prices({product});
    final p = _products[product];
    if (p == null) throw StateError('product $product not found');
    await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Stream<(String, ShopEvent)> events() => _iap.purchaseStream.expand((list) sync* {
    for (final d in list) {
      if (d.pendingCompletePurchase) _iap.completePurchase(d);
      yield (
        d.productID,
        switch (d.status) {
          PurchaseStatus.purchased || PurchaseStatus.restored => ShopEvent.owned,
          PurchaseStatus.pending => ShopEvent.pending,
          PurchaseStatus.canceled => ShopEvent.canceled,
          PurchaseStatus.error => ShopEvent.failed,
        },
      );
    }
  });
}

enum ShopStatus { idle, loading, ready, unavailable, busy, failed }

/// The packs and the full game (§13): non-consumable purchases, prices from
/// the store, owned products reported to the game once each.
class Shop extends ChangeNotifier {
  Shop(this.backend, {required Set<String> owned, required this.onOwned}) : owned = {...owned};

  final ShopBackend backend;
  final void Function(String product) onOwned;

  /// Products this player has (pack ids and the full game).
  final Set<String> owned;
  final Map<String, String> prices = {};
  ShopStatus status = ShopStatus.idle;
  StreamSubscription<(String, ShopEvent)>? _sub;

  /// Listens for purchases the store finishes later (also after a restart).
  void listen() {
    _sub ??= backend.events().listen(_on, onError: (_) => _set(ShopStatus.failed));
  }

  void _on((String, ShopEvent) e) {
    final (product, event) = e;
    switch (event) {
      case ShopEvent.owned:
        if (owned.add(product)) onOwned(product);
        _set(ShopStatus.ready);
      case ShopEvent.pending:
        _set(ShopStatus.busy);
      case ShopEvent.failed:
        _set(ShopStatus.failed);
      case ShopEvent.canceled:
        _set(ShopStatus.ready);
    }
  }

  void _set(ShopStatus s) {
    status = s;
    notifyListeners();
  }

  /// Asks the store for the prices (the shop page was opened).
  Future<void> load(Set<String> products) async {
    listen();
    _set(ShopStatus.loading);
    try {
      if (!await backend.isAvailable()) return _set(ShopStatus.unavailable);
      prices.addAll(await backend.prices(products));
      _set(prices.isEmpty ? ShopStatus.unavailable : ShopStatus.ready);
    } catch (_) {
      _set(ShopStatus.unavailable);
    }
  }

  Future<void> buy(String product) async {
    listen();
    _set(ShopStatus.busy);
    try {
      await backend.buy(product);
    } catch (_) {
      _set(ShopStatus.failed);
    }
  }

  Future<void> restore() async {
    listen();
    _set(ShopStatus.busy);
    try {
      await backend.restore();
      // Nothing to restore leaves the page as it was.
      if (status == ShopStatus.busy) _set(ShopStatus.ready);
    } catch (_) {
      _set(ShopStatus.failed);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
