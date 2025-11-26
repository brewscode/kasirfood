import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._internal();
  DbHelper._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    // await migrateOldDbIfExists();
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    // final docsDir = await getApplicationDocumentsDirectory();
    // final pathold = join(docsDir.path, "izikasir.db");
    // print(">>> DB path lama: $pathold");
    // print(">>> DB path lama masih ada? : ${await File(pathold).exists()}");

    final dbDir = await getDatabasesPath();
    final path = join(dbDir, "izikasir.db");

    // print(">>> DB path digunakan: $path");

    return await openDatabase(
      path,
      version: 1, // IMPORTANT: update version
      onCreate: _onCreate,
    );
  }

  Future<void> migrateOldDbIfExists() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final oldPath = join(docsDir.path, "izikasir.db");

    final newDir = await getDatabasesPath();
    final newPath = join(newDir, "izikasir.db");

    final oldFile = File(oldPath);
    final newFile = File(newPath);

    if (await oldFile.exists() && !await newFile.exists()) {
      await oldFile.copy(newPath);
      // print("Database lama berhasil dipindahkan ke lokasi baru!");

      // DELETE OLD DB
      await oldFile.delete();
      // print("Database lama dihapus agar tidak bentrok");
    }
  }

  // ============================================================
  // CREATE DATABASE STRUCTURE
  // ============================================================
  Future<void> _onCreate(Database db, int version) async {
    // SHOP SETTINGS
    await db.execute('''
      CREATE TABLE shop_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        address TEXT,
        phone TEXT,
        footer TEXT
      );
    ''');

    // PRODUCTS
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        base_price REAL,
        has_variants INTEGER NOT NULL DEFAULT 0
      );
    ''');

    // MASTER VARIANT GROUP (global)
    await db.execute('''
      CREATE TABLE master_variants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      );
    ''');

    // MASTER VARIANT OPTIONS (global)
    await db.execute('''
      CREATE TABLE master_variant_options (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        master_variant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (master_variant_id) REFERENCES master_variants(id)
      );
    ''');

    // PRODUCT VARIANT GROUPS (product → master_variants)
    await db.execute('''
      CREATE TABLE product_variants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        master_variant_id INTEGER NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products(id),
        FOREIGN KEY (master_variant_id) REFERENCES master_variants(id)
      );
    ''');

    // PRODUCT VARIANT OPTIONS (product → master_variant_options)
    await db.execute('''
      CREATE TABLE product_variant_options (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_variant_id INTEGER NOT NULL,
        option_id INTEGER NOT NULL,
        FOREIGN KEY (product_variant_id) REFERENCES product_variants(id),
        FOREIGN KEY (option_id) REFERENCES master_variant_options(id)
      );
    ''');

    // EXTRAS (global)
    await db.execute('''
      CREATE TABLE extras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');

    // EXTRAS PER PRODUK (pivot)
    await db.execute('''
      CREATE TABLE product_extra_options (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        extra_id INTEGER NOT NULL
      );
    ''');

    // ORDERS
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at TEXT NOT NULL,
        total REAL NOT NULL,
        paid REAL NOT NULL,
        change REAL NOT NULL,
        customer_name TEXT DEFAULT ''
      );
    ''');

    // ORDER ITEMS
    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        qty INTEGER NOT NULL,
        base_price REAL NOT NULL,
        extras_total REAL NOT NULL,
        variant_total REAL NOT NULL,
        line_total REAL NOT NULL
      );
    ''');

    // ORDER ITEM VARIANTs
    await db.execute('''
      CREATE TABLE IF NOT EXISTS order_item_variants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_item_id INTEGER NOT NULL,
        group_id INTEGER NOT NULL,
        option_id INTEGER NOT NULL,
        price REAL NOT NULL,
        FOREIGN KEY (order_item_id) REFERENCES order_items(id)
      );
    ''');

    // ORDER ITEM EXTRAS
    await db.execute('''
      CREATE TABLE order_item_extras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_item_id INTEGER NOT NULL,
        extra_id INTEGER NOT NULL,
        price REAL NOT NULL
      );
    ''');

    // SEED initial data
    await _seedInitialData(db);
  }

  // ============================================================
  // SEED DATA AWAL
  // ============================================================
  Future<void> _seedInitialData(Database db) async {
    // Sample product
    await db.insert("shop_settings", {
      "name": "Mie HuhHah",
      "address": "Jl. Ahmad Akuan No.82 Gg Pirel, Rejosari, Kotabumi",
      "phone": "081369429486",
      "footer": "Terima kasih telah berbelanja :)",
    });

    // Sample product
    // final mieId = await db.insert("products", {
    //   "name": "Mie HuhHah Biasa",
    //   "base_price": 15000,
    //   "has_variants": 1,
    // });

    // final kopiId = await db.insert("products", {
    //   "name": "Kopi Susu",
    //   "base_price": 18000,
    //   "has_variants": 1,
    // });

    // MASTER VARIANTS
    // final levelId = await db.insert("master_variants", {"name": "Level Pedas"});
    // final sizeId = await db.insert("master_variants", {"name": "Size"});

    // OPTIONS for Level Pedas
    // final lv1 = await db.insert("master_variant_options", {
    //   "master_variant_id": levelId,
    //   "name": "Level 1",
    //   "price": 0,
    // });
    // final lv2 = await db.insert("master_variant_options", {
    //   "master_variant_id": levelId,
    //   "name": "Level 2",
    //   "price": 0,
    // });
    // final lv3 = await db.insert("master_variant_options", {
    //   "master_variant_id": levelId,
    //   "name": "Level 3",
    //   "price": 1000,
    // });

    // OPTIONS for Size
    // final small = await db.insert("master_variant_options", {
    //   "master_variant_id": sizeId,
    //   "name": "Small",
    //   "price": 0,
    // });
    // final large = await db.insert("master_variant_options", {
    //   "master_variant_id": sizeId,
    //   "name": "Large",
    //   "price": 3000,
    // });

    // // PRODUCT VARIANT group assignment
    // final mieLevelGroup = await db.insert("product_variants", {
    //   "product_id": mieId,
    //   "master_variant_id": levelId,
    // });

    // final mieSizeGroup = await db.insert("product_variants", {
    //   "product_id": mieId,
    //   "master_variant_id": sizeId,
    // });

    // final kopiSizeGroup = await db.insert("product_variants", {
    //   "product_id": kopiId,
    //   "master_variant_id": sizeId,
    // });

    // PRODUCT VARIANT OPTIONS assignment
    // await db.insert("product_variant_options", {
    //   "product_variant_id": mieLevelGroup,
    //   "option_id": lv1,
    // });
    // await db.insert("product_variant_options", {
    //   "product_variant_id": mieLevelGroup,
    //   "option_id": lv2,
    // });
    // await db.insert("product_variant_options", {
    //   "product_variant_id": mieLevelGroup,
    //   "option_id": lv3,
    // });

    // await db.insert("product_variant_options", {
    //   "product_variant_id": mieSizeGroup,
    //   "option_id": small,
    // });
    // await db.insert("product_variant_options", {
    //   "product_variant_id": mieSizeGroup,
    //   "option_id": large,
    // });

    // await db.insert("product_variant_options", {
    //   "product_variant_id": kopiSizeGroup,
    //   "option_id": small,
    // });
    // await db.insert("product_variant_options", {
    //   "product_variant_id": kopiSizeGroup,
    //   "option_id": large,
    // });

    // GLOBAL EXTRAS
    // await db.insert("extras", {"name": "Extra Pedas", "price": 2000});
    // await db.insert("extras", {"name": "Keju", "price": 3000});
  }

  Future<List<Map<String, dynamic>>> getProductVariantData(
    int productId,
  ) async {
    final db = await database;

    // Step 1: Ambil product_variants (kelompok variant)
    final productVariants = await db.query(
      "product_variants",
      where: "product_id = ?",
      whereArgs: [productId],
    );

    List<Map<String, dynamic>> result = [];

    for (final pv in productVariants) {
      final masterVariantId = pv['master_variant_id'] as int;
      final productVariantId = pv['id'] as int;

      // Step 2: Ambil detail master_variant
      final mv = await db.query(
        "master_variants",
        where: "id = ?",
        whereArgs: [masterVariantId],
        limit: 1,
      );

      // Step 3: Ambil semua option
      final options = await db.query(
        "master_variant_options",
        where:
            "master_variant_id = ? and id in (select option_id from product_variant_options where product_variant_id = ?)",
        whereArgs: [masterVariantId, productVariantId],
      );

      result.add({
        "product_variant_id": productVariantId,
        "group": mv.first,
        "options": options,
      });
    }

    return result;
  }
}
