import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';
import 'product_variant_options_page.dart';

class ProductVariantPage extends StatefulWidget {
  final Product product;

  const ProductVariantPage({super.key, required this.product});

  @override
  State<ProductVariantPage> createState() => _ProductVariantPageState();
}

class _ProductVariantPageState extends State<ProductVariantPage> {
  List<MasterVariant> masterVariants = [];
  Set<int> selectedVariantGroupIds = {};

  @override
  void initState() {
    super.initState();
    loadAllData();
  }

  Future<void> loadAllData() async {
    final db = await DbHelper.instance.database;

    final rows = await db.query("master_variants", orderBy: "id DESC");
    masterVariants = rows.map((e) => MasterVariant.fromMap(e)).toList();

    final pivotRows = await db.query(
      "product_variants",
      where: "product_id = ?",
      whereArgs: [widget.product.id],
    );

    selectedVariantGroupIds = pivotRows
        .map<int>((e) => e["master_variant_id"] as int)
        .toSet();

    setState(() {});
  }

  Future<void> insertVariant({required int masterVariantId}) async {
    final db = await DbHelper.instance.database;
    await db.insert("product_variants", {
      "product_id": widget.product.id,
      "master_variant_id": masterVariantId,
    });
    setState(() {
      selectedVariantGroupIds.add(masterVariantId);
    });
  }

  Future<void> deleteVariant({required int masterVariantId}) async {
    final db = await DbHelper.instance.database;
    await db.delete(
      "product_variants",
      where: "product_id = ? AND master_variant_id = ?",
      whereArgs: [widget.product.id, masterVariantId],
    );
    setState(() {
      selectedVariantGroupIds.remove(masterVariantId);
    });
  }

  Future<void> save() async {
    final db = await DbHelper.instance.database;

    await db.delete(
      "product_variants",
      where: "product_id = ?",
      whereArgs: [widget.product.id],
    );

    for (final variantId in selectedVariantGroupIds) {
      await db.insert("product_variants", {
        "product_id": widget.product.id,
        "master_variant_id": variantId,
      });
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Scaffold(
      appBar: AppBar(title: Text("Variant ${product.name}")),

      // floatingActionButton: FloatingActionButton.extended(
      //   onPressed: save,
      //   backgroundColor: Colors.teal,
      //   icon: const Icon(Icons.check, color: Colors.white),
      //   label: const Text("Simpan", style: TextStyle(color: Colors.white)),
      // ),
      body: masterVariants.isEmpty
          ? const Center(child: Text("Belum ada master variant"))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: masterVariants.length,
              itemBuilder: (_, i) {
                final mv = masterVariants[i];
                final isChecked = selectedVariantGroupIds.contains(mv.id);

                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            value: isChecked,
                            title: Text(
                              mv.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text(
                              "Kelompok Variant",
                              style: TextStyle(fontSize: 13),
                            ),
                            onChanged: (v) async {
                              if (v == true) {
                                // selectedVariantGroupIds.add(mv.id!);
                                await insertVariant(masterVariantId: mv.id!);
                              } else {
                                // selectedVariantGroupIds.remove(mv.id);
                                await deleteVariant(masterVariantId: mv.id!);
                              }
                            },
                          ),
                        ),

                        // Tombol atur opsi variant
                        IconButton(
                          icon: const Icon(Icons.tune),
                          color: Colors.teal,
                          onPressed: isChecked
                              ? () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductVariantOptionsPage(
                                        product: product,
                                        masterVariant: mv,
                                      ),
                                    ),
                                  );
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

      // bottomNavigationBar: selectedVariantGroupIds.isEmpty
      //     ? null
      //     : Container(
      //         padding: const EdgeInsets.all(14),
      //         decoration: BoxDecoration(
      //           color: Colors.teal.withOpacity(0.05),
      //           border: Border(
      //             top: BorderSide(color: Colors.teal.withOpacity(0.3)),
      //           ),
      //         ),
      //         child: ElevatedButton.icon(
      //           icon: const Icon(Icons.tune),
      //           label: const Text(
      //             "Atur Semua Opsi Variant Produk",
      //             style: TextStyle(fontWeight: FontWeight.bold),
      //           ),
      //           onPressed: () async {
      //             await Navigator.push(
      //               context,
      //               MaterialPageRoute(
      //                 builder: (_) =>
      //                     ProductVariantOptionsPage(product: product),
      //               ),
      //             );
      //           },
      //         ),
      //       ),
    );
  }
}
