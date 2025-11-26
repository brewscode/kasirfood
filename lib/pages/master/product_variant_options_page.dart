import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class ProductVariantOptionsPage extends StatefulWidget {
  final Product product;
  final MasterVariant masterVariant;

  const ProductVariantOptionsPage({
    super.key,
    required this.product,
    required this.masterVariant,
  });

  @override
  State<ProductVariantOptionsPage> createState() =>
      _ProductVariantOptionsPageState();
}

class _ProductVariantOptionsPageState extends State<ProductVariantOptionsPage> {
  List<MasterVariant> variantGroups = [];
  Map<int, List<MasterVariantOption>> groupOptions = {};
  Map<int, Set<int>> selectedOptions = {};
  Map<int, int> productVariantGroupId = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final db = await DbHelper.instance.database;

    final pvRows = await db.query(
      "product_variants",
      where: "product_id = ? AND master_variant_id = ?",
      whereArgs: [widget.product.id, widget.masterVariant.id],
    );

    productVariantGroupId = {
      for (var row in pvRows) row["master_variant_id"] as int: row["id"] as int,
    };

    final masterVariantIds = productVariantGroupId.keys.toList();

    if (masterVariantIds.isEmpty) {
      setState(() {});
      return;
    }

    final mvRows = await db.query(
      "master_variants",
      where: "id IN (${masterVariantIds.join(',')})",
    );
    variantGroups = mvRows.map((e) => MasterVariant.fromMap(e)).toList();

    for (final group in variantGroups) {
      final opts = await db.query(
        "master_variant_options",
        where: "master_variant_id = ?",
        whereArgs: [group.id],
      );
      groupOptions[group.id!] = opts
          .map((e) => MasterVariantOption.fromMap(e))
          .toList();
    }

    for (final entry in productVariantGroupId.entries) {
      final groupId = entry.key;
      final pvId = entry.value;

      final optRows = await db.query(
        "product_variant_options",
        where: "product_variant_id = ?",
        whereArgs: [pvId],
      );

      selectedOptions[groupId] = optRows
          .map<int>((e) => e["option_id"] as int)
          .toSet();
    }

    setState(() {});
  }

  Future<void> insertOptionVariant({
    required int groupId,
    required int optionId,
  }) async {
    final db = await DbHelper.instance.database;

    final pvId = productVariantGroupId[groupId]!;
    await db.insert("product_variant_options", {
      "product_variant_id": pvId,
      "option_id": optionId,
    });

    setState(() {
      selectedOptions[groupId]!.add(optionId);
    });
  }

  Future<void> deleteOptionVariant({
    required int groupId,
    required int optionId,
  }) async {
    final db = await DbHelper.instance.database;

    final pvId = productVariantGroupId[groupId]!;
    await db.delete(
      "product_variant_options",
      where: "product_variant_id = ? AND option_id = ?",
      whereArgs: [pvId, optionId],
    );
    setState(() {
      selectedOptions[groupId]!.remove(optionId);
    });
  }

  Future<void> save() async {
    final db = await DbHelper.instance.database;

    for (final group in variantGroups) {
      final groupId = group.id!;
      final pvId = productVariantGroupId[groupId]!;

      await db.delete(
        "product_variant_options",
        where: "product_variant_id = ?",
        whereArgs: [pvId],
      );

      for (final optId in selectedOptions[groupId]!) {
        await db.insert("product_variant_options", {
          "product_variant_id": pvId,
          "option_id": optId,
        });
      }
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Opsi Variant")),

      // floatingActionButton: FloatingActionButton.extended(
      //   onPressed: save,
      //   backgroundColor: Colors.teal,
      //   icon: Icon(Icons.check, color: Colors.white),
      //   label: Text("Simpan", style: TextStyle(color: Colors.white)),
      // ),
      body: variantGroups.isEmpty
          ? const Center(child: Text("Produk ini belum punya variant"))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: variantGroups.length,
              itemBuilder: (_, i) {
                final group = variantGroups[i];
                final options = groupOptions[group.id] ?? [];

                return Card(
                  elevation: 2,
                  shadowColor: Colors.teal.withOpacity(0.2),
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ---- GROUP NAME ----
                        Text(
                          group.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // ---- OPTIONS ----
                        ...options.map((o) {
                          final selected =
                              selectedOptions[group.id]?.contains(o.id) ??
                              false;

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? Colors.teal
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: CheckboxListTile(
                              value: selected,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(
                                o.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: o.price > 0
                                  ? Text(
                                      "+ Rp ${o.price.toInt()}",
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black54,
                                      ),
                                    )
                                  : null,
                              onChanged: (v) async {
                                if (v == true) {
                                  // selectedOptions[group.id]!.add(o.id!);
                                  await insertOptionVariant(
                                    groupId: group.id!,
                                    optionId: o.id!,
                                  );
                                } else {
                                  // selectedOptions[group.id]!.remove(o.id);
                                  await deleteOptionVariant(
                                    groupId: group.id!,
                                    optionId: o.id!,
                                  );
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
