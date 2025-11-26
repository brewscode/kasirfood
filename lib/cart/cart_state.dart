import '../models/models.dart';

class CartState {
  final List<CartItem> items;

  const CartState(this.items);

  double get total => items.fold(0, (sum, i) => sum + i.lineTotal);
}
