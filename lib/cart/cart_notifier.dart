import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'cart_state.dart';

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    return const CartState([]);
  }

  /// Tambah item ke keranjang
  void add(
    Product product, {
    required Map<int, int> selectedVariants,
    required double variantTotal,
    List<Extra> extras = const [],
  }) {
    final items = [...state.items];

    final extrasTotal = extras.fold<double>(0, (t, e) => t + e.price);

    // 👉 cek apakah item identik sudah ada
    final index = items.indexWhere(
      (item) =>
          item.product.id == product.id &&
          _sameExtras(item.extras, extras) &&
          _sameVariants(item.selectedVariants, selectedVariants),
    );

    if (index >= 0) {
      // 👉 jika sama → tambah qty saja
      items[index].qty += 1;
    } else {
      // 👉 jika beda → item baru
      items.add(
        CartItem(
          product: product,
          qty: 1,
          basePrice: product.basePrice ?? 0,
          extras: extras,
          extrasTotal: extrasTotal,
          selectedVariants: selectedVariants,
          variantTotal: variantTotal,
        ),
      );
    }

    state = CartState(items);
  }

  /// Update jumlah
  void updateQty(int index, int qty) {
    final items = [...state.items];

    if (qty <= 0) {
      items.removeAt(index);
    } else {
      items[index].qty = qty;
    }

    state = CartState(items);
  }

  /// Hapus semua item
  void clear() {
    state = const CartState([]);
  }

  /// Bandingkan extras
  bool _sameExtras(List<Extra> a, List<Extra> b) {
    if (a.length != b.length) return false;

    final idsA = a.map((e) => e.id).toSet();
    final idsB = b.map((e) => e.id).toSet();

    return idsA.containsAll(idsB) && idsB.containsAll(idsA);
  }

  /// Bandingkan variant (group + option)
  bool _sameVariants(Map<int, int> a, Map<int, int> b) {
    if (a.length != b.length) return false;

    for (final e in a.entries) {
      if (!b.containsKey(e.key)) return false;
      if (b[e.key] != e.value) return false;
    }

    return true;
  }
}
