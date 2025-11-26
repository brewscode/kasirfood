class Product {
  final int? id;
  final String name;
  final double? basePrice;
  final bool hasVariants;

  Product({
    this.id,
    required this.name,
    this.basePrice,
    this.hasVariants = false,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      basePrice: map['base_price'] != null
          ? (map['base_price'] as num).toDouble()
          : null,
      hasVariants: (map['has_variants'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'base_price': basePrice,
      'has_variants': hasVariants ? 1 : 0,
    };
  }
}

class ProductVariant {
  final int? id;
  final int productId;
  final String name;
  final double price;

  ProductVariant({
    this.id,
    required this.productId,
    required this.name,
    required this.price,
  });

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'product_id': productId, 'name': name, 'price': price};
  }
}

class Extra {
  final int? id;
  final String name;
  final double price;
  final bool isActive;

  Extra({
    this.id,
    required this.name,
    required this.price,
    this.isActive = true,
  });

  factory Extra.fromMap(Map<String, dynamic> map) {
    return Extra(
      id: map['id'] as int?,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
      isActive: (map['is_active'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'is_active': isActive ? 1 : 0,
    };
  }
}

class Order {
  final int? id;
  final DateTime createdAt;
  final double total;
  final double paid;
  final double change;
  final String customerName;

  Order({
    this.id,
    required this.createdAt,
    required this.total,
    required this.paid,
    required this.change,
    this.customerName = "",
  });

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] as int?,
      createdAt: DateTime.parse(map['created_at']),
      total: (map['total'] as num).toDouble(),
      paid: (map['paid'] as num).toDouble(),
      change: (map['change'] as num).toDouble(),
      customerName: map['customer_name'] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'created_at': createdAt.toIso8601String(),
      'total': total,
      'paid': paid,
      'change': change,
      'customer_name': customerName,
    };
  }
}

/// Item di cart (belum disimpan ke DB)
class CartItem {
  final Product product;
  int qty;
  double basePrice;

  List<Extra> extras; // <-- TAMBAHKAN INI
  double extrasTotal;

  double variantTotal;
  Map<int, int> selectedVariants; // groupID -> optionID

  CartItem({
    required this.product,
    required this.qty,
    required this.basePrice,
    this.extras = const [], // <-- tambah default
    this.extrasTotal = 0,
    this.variantTotal = 0,
    this.selectedVariants = const {},
  });

  double get lineTotal => (basePrice + extrasTotal + variantTotal) * qty;
}

class MasterVariant {
  final int? id;
  final String name;

  MasterVariant({this.id, required this.name});

  factory MasterVariant.fromMap(Map<String, dynamic> map) {
    return MasterVariant(id: map['id'] as int?, name: map['name'] as String);
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name};
  }
}

class MasterVariantOption {
  final int? id;
  final int masterVariantId;
  final String name;
  final double price;

  MasterVariantOption({
    this.id,
    required this.masterVariantId,
    required this.name,
    required this.price,
  });

  factory MasterVariantOption.fromMap(Map<String, dynamic> map) {
    return MasterVariantOption(
      id: map['id'] as int?,
      masterVariantId: map['master_variant_id'] as int,
      name: map['name'] as String,
      price: map['price'] is int
          ? (map['price'] as int).toDouble()
          : map['price'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'master_variant_id': masterVariantId,
      'name': name,
      'price': price,
    };
  }
}
