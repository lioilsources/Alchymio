import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// What the store said about the product.
enum ShopEvent { owned, pending, failed, canceled }

/// The store behind the full-game purchase; a fake one in tests.
abstract class ShopBackend {
  Future<bool> isAvailable();

  /// The localised price, or null when the store does not know the product.
  Future<String?> price(String product);
  Future<void> buy(String product);
  Future<void> restore();
  Stream<ShopEvent> events(String product);
}

/// App Store / Google Play through `in_app_purchase`. The store is asked
/// only when a parent opens the full-game page or taps Restore (U7).
class StoreBackend implements ShopBackend {
  InAppPurchase get _iap => InAppPurchase.instance;
  ProductDetails? _product;

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<String?> price(String product) async {
    final r = await _iap.queryProductDetails({product});
    _product = r.productDetails.where((p) => p.id == product).firstOrNull;
    return _product?.price;
  }

  @override
  Future<void> buy(String product) async {
    final p = _product ?? (await price(product) == null ? null : _product);
    if (p == null) throw StateError('product $product not found');
    await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Stream<ShopEvent> events(String product) => _iap.purchaseStream.expand((list) sync* {
    for (final d in list) {
      if (d.productID != product) continue;
      if (d.pendingCompletePurchase) _iap.completePurchase(d);
      yield switch (d.status) {
        PurchaseStatus.purchased || PurchaseStatus.restored => ShopEvent.owned,
        PurchaseStatus.pending => ShopEvent.pending,
        PurchaseStatus.canceled => ShopEvent.canceled,
        PurchaseStatus.error => ShopEvent.failed,
      };
    }
  });
}

enum ShopStatus { idle, loading, ready, unavailable, busy, failed }

/// The one non-consumable purchase that opens the full game (§13).
class Shop extends ChangeNotifier {
  Shop(this.backend, this.product, {required this.owned, required this.onOwned});

  final ShopBackend backend;
  final String product;
  final VoidCallback onOwned;

  bool owned;
  String? price;
  ShopStatus status = ShopStatus.idle;
  StreamSubscription<ShopEvent>? _sub;

  /// Listens for purchases the store finishes later (also after a restart).
  void listen() {
    _sub ??= backend.events(product).listen(_on, onError: (_) => _set(ShopStatus.failed));
  }

  void _on(ShopEvent e) {
    switch (e) {
      case ShopEvent.owned:
        if (!owned) {
          owned = true;
          onOwned();
        }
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

  /// Asks the store for the price (the full-game page was opened).
  Future<void> load() async {
    listen();
    _set(ShopStatus.loading);
    try {
      if (!await backend.isAvailable()) return _set(ShopStatus.unavailable);
      price = await backend.price(product);
      _set(price == null ? ShopStatus.unavailable : ShopStatus.ready);
    } catch (_) {
      _set(ShopStatus.unavailable);
    }
  }

  Future<void> buy() async {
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
