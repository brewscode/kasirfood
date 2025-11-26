import '../db/db_helper.dart';
import '../models/models.dart';

class OrderRepository {
  Future<Map<String, dynamic>> saveOrder({
    required List<CartItem> cartItems,
    required double paid,
    required String customerName,
  }) async {
    final db = await DbHelper.instance.database;

    // HITUNG TOTAL
    final total = cartItems.fold<double>(
      0,
      (prev, item) => prev + item.lineTotal,
    );

    final change = paid - total;

    // =============================
    // 1. SIMPAN ORDER
    // =============================
    final orderDate = DateTime.now().toIso8601String();
    final orderId = await db.insert("orders", {
      "created_at": orderDate,
      "total": total,
      "paid": paid,
      "change": change,
      "customer_name": customerName,
    });

    // =============================
    // 2. SIMPAN ORDER ITEMS
    // =============================
    for (final item in cartItems) {
      final itemId = await db.insert("order_items", {
        "order_id": orderId,
        "product_id": item.product.id,
        "qty": item.qty,
        "base_price": item.basePrice,
        "extras_total": item.extrasTotal,
        "variant_total": item.variantTotal,
        "line_total": item.lineTotal,
      });

      // ---------------------------
      // 3. SIMPAN EXTRAS
      // ---------------------------
      for (final ex in item.extras) {
        await db.insert("order_item_extras", {
          "order_item_id": itemId,
          "extra_id": ex.id,
          "price": ex.price,
        });
      }

      // ---------------------------
      // 4. SIMPAN VARIANTS
      // ---------------------------
      for (final entry in item.selectedVariants.entries) {
        final groupId = entry.key;
        final optionId = entry.value;

        final optRows = await db.query(
          "master_variant_options",
          where: "id = ?",
          whereArgs: [optionId],
          limit: 1,
        );

        final optionPrice = optRows.isNotEmpty
            ? (optRows.first["price"] as num).toDouble()
            : 0;

        await db.insert("order_item_variants", {
          "order_item_id": itemId,
          "group_id": groupId,
          "option_id": optionId,
          "price": optionPrice,
        });
      }
    }

    return {"orderId": orderId, "orderDate": orderDate};
  }

  Future<List<Map<String, dynamic>>> getDailySales() async {
    final db = await DbHelper.instance.database;

    final rows = await db.rawQuery('''
    SELECT 
      DATE(created_at) as date,
      COUNT(id) as total_orders,
      SUM(total) as total_sales
    FROM orders
    GROUP BY DATE(created_at)
    ORDER BY DATE(created_at) DESC
  ''');

    return rows;
  }

  Future<List<Map<String, dynamic>>> getMonthlySales() async {
    final db = await DbHelper.instance.database;

    final rows = await db.rawQuery('''
    SELECT 
      strftime('%Y-%m', created_at) AS month,
      COUNT(id) AS total_orders,
      SUM(total) AS total_sales
    FROM orders
    GROUP BY strftime('%Y-%m', created_at)
    ORDER BY month DESC
  ''');

    return rows;
  }

  Future<List<Order>> getOrdersByDate(String date) async {
    final db = await DbHelper.instance.database;

    final rows = await db.query(
      'orders',
      where: "DATE(created_at) = ?",
      whereArgs: [date],
      orderBy: "created_at DESC",
    );

    return rows.map((e) => Order.fromMap(e)).toList();
  }

  Future<List<Map<String, dynamic>>> getOrderItems(int orderId) async {
    final db = await DbHelper.instance.database;

    final rows = await db.rawQuery(
      """
    SELECT 
      oi.id,
      p.name AS product_name,
      oi.qty,
      oi.base_price,
      oi.extras_total,
      oi.line_total
    FROM order_items oi
    JOIN products p ON p.id = oi.product_id
    WHERE oi.order_id = ?
  """,
      [orderId],
    );

    return rows;
  }

  Future<List<Map<String, dynamic>>> getOrderItemVariants(
    int orderItemId,
  ) async {
    final db = await DbHelper.instance.database;

    return await db.rawQuery(
      """
    SELECT 
      ov.group_id,
      mv.name AS group_name,
      ov.option_id,
      mo.name AS option_name,
      mo.price AS price
    FROM order_item_variants ov
    JOIN master_variants mv ON mv.id = ov.group_id
    JOIN master_variant_options mo ON mo.id = ov.option_id
    WHERE ov.order_item_id = ?
  """,
      [orderItemId],
    );
  }

  Future<List<Map<String, dynamic>>> getOrderItemExtras(int orderItemId) async {
    final db = await DbHelper.instance.database;

    return await db.rawQuery(
      """
    SELECT 
      ex.name,
      ex.price
    FROM order_item_extras ox
    JOIN extras ex ON ex.id = ox.extra_id
    WHERE ox.order_item_id = ?
  """,
      [orderItemId],
    );
  }

  Future<List<CartItem>> mapOrderItems(List<Map<String, dynamic>> rows) async {
    final db = await DbHelper.instance.database;

    List<CartItem> items = [];

    for (final r in rows) {
      // --------------------------------------------
      // 1. Ambil data produk
      // --------------------------------------------
      final productRow = await db.query(
        "products",
        where: "id = ?",
        whereArgs: [r["product_id"]],
        limit: 1,
      );

      if (productRow.isEmpty) continue;

      final product = Product.fromMap(productRow.first);

      // --------------------------------------------
      // 2. Ambil variant dari order_item_variants
      // --------------------------------------------
      final variantRows = await db.query(
        "order_item_variants",
        where: "order_item_id = ?",
        whereArgs: [r["id"]],
      );

      Map<int, int> selectedVariants = {}; // group -> option

      for (var vr in variantRows) {
        selectedVariants[vr["group_id"] as int] = vr["option_id"] as int;
      }

      // --------------------------------------------
      // 3. Ambil extras dari order_item_extras
      // --------------------------------------------
      final extraRows = await db.query(
        "order_item_extras",
        where: "order_item_id = ?",
        whereArgs: [r["id"]],
      );

      List<Extra> extras = [];

      if (extraRows.isNotEmpty) {
        final extraIds = extraRows.map((e) => e["extra_id"] as int).toList();

        final exRows = await db.query(
          "extras",
          where: "id IN (${List.filled(extraIds.length, '?').join(',')})",
          whereArgs: extraIds,
        );

        extras = exRows.map((e) => Extra.fromMap(e)).toList();
      }

      // --------------------------------------------
      // 4. Buat CartItem final
      // --------------------------------------------
      items.add(
        CartItem(
          product: product,
          qty: r["qty"],
          selectedVariants: selectedVariants,
          variantTotal: r["variant_total"] != null
              ? (r["variant_total"] as num).toDouble()
              : 0,
          extras: extras,
          basePrice: product.basePrice ?? 0,
        ),
      );
    }

    return items;
  }
}
