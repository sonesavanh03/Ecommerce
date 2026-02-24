import 'package:flutter/foundation.dart';
import '../../models/product.dart';
import 'cart_item.dart';

class CartController extends ChangeNotifier {
  final Map<String, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;

  num get subtotal {
    num s = 0;
    for (final it in _items.values) {
      s += it.lineTotal;
    }
    return s;
  }

  int totalQty() {
    int q = 0;
    for (final it in _items.values) {
      q += it.qty;
    }
    return q;
  }

  void addProduct(Product p, {int qty = 1}) {
    if (p.stock <= 0) return;

    final existing = _items[p.id];
    if (existing == null) {
      _items[p.id] = CartItem(
        productId: p.id,
        name: p.safeName,
        price: p.price,
        imageUrl: p.imageUrl,
        maxStock: p.stock,
        qty: qty.clamp(1, p.stock),
      );
    } else {
      existing.qty = (existing.qty + qty).clamp(1, existing.maxStock);
    }
    notifyListeners();
  }

  void setQty(String productId, int qty) {
    final it = _items[productId];
    if (it == null) return;
    it.qty = qty.clamp(1, it.maxStock);
    notifyListeners();
  }

  void inc(String productId) {
    final it = _items[productId];
    if (it == null) return;
    it.qty = (it.qty + 1).clamp(1, it.maxStock);
    notifyListeners();
  }

  void dec(String productId) {
    final it = _items[productId];
    if (it == null) return;
    it.qty = (it.qty - 1).clamp(1, it.maxStock);
    notifyListeners();
  }

  void remove(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
