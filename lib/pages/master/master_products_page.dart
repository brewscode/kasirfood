import 'package:flutter/material.dart';
import 'package:kasirfood/pages/master/master_variant_page.dart';
import 'package:kasirfood/pages/master/product_extras_page.dart';
import 'package:kasirfood/pages/master/product_variant_page.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';
import 'master_product_form.dart';

class MasterProductsPage extends StatefulWidget {
  const MasterProductsPage({super.key});

  @override
  State<MasterProductsPage> createState() => _MasterProductsPageState();
}

class _MasterProductsPageState extends State<MasterProductsPage> {
  List<Product> products = [];

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  Future<void> loadProducts() async {
    final db = await DbHelper.instance.database;
    final rows = await db.query("products", orderBy: "id DESC");
    setState(() {
      products = rows.map((e) => Product.fromMap(e)).toList();
    });
  }

  Future<void> deleteProduct(int id) async {
    final db = await DbHelper.instance.database;
    await db.delete("products", where: "id = ?", whereArgs: [id]);
    loadProducts();
  }

  Future<void> openForm({Product? product}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MasterProductForm(product: product)),
    );
    loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Master Produk")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        label: const Text(
          "Tambah Produk",
          style: TextStyle(color: Colors.white),
        ),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: Colors.teal,
      ),

      body: products.isEmpty
          ? const Center(child: Text("Belum ada produk"))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: products.length,
              itemBuilder: (_, i) {
                final p = products[i];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ========================
                      // PRODUCT NAME & INFO
                      // ========================
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        p.hasVariants
                            ? "Punya Variant"
                            : "Harga: Rp ${p.basePrice?.toInt() ?? 0}",
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13.5,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ========================
                      // ACTION BUTTONS (NO OVERFLOW)
                      // ========================
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _actionButton(
                            icon: Icons.layers,
                            color: Colors.orange,
                            label: "Variant",
                            onTap: () {
                              if (!p.hasVariants) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Produk ini belum mengaktifkan variant. Silakan update!",
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProductVariantPage(product: p),
                                ),
                              );
                            },
                          ),

                          _actionButton(
                            icon: Icons.add_circle_outline,
                            color: Colors.purple,
                            label: "Extras",
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProductExtrasPage(product: p),
                                ),
                              );
                            },
                          ),

                          _actionButton(
                            icon: Icons.edit,
                            color: Colors.blue,
                            label: "Edit",
                            onTap: () => openForm(product: p),
                          ),

                          _actionButton(
                            icon: Icons.delete,
                            color: Colors.redAccent,
                            label: "Hapus",
                            onTap: () => deleteProduct(p.id!),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

Widget _actionButton({
  required IconData icon,
  required Color color,
  required String label,
  required VoidCallback onTap,
}) {
  return Column(
    children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: color.withOpacity(0.12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
    ],
  );
}
