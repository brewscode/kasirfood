import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class ProductExtrasPage extends StatefulWidget {
  final Product product;

  const ProductExtrasPage({super.key, required this.product});

  @override
  State<ProductExtrasPage> createState() => _ProductExtrasPageState();
}

class _ProductExtrasPageState extends State<ProductExtrasPage> {
  List<Extra> extras = [];
  Set<int> selectedExtras = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final db = await DbHelper.instance.database;

    final extraRows = await db.query(
      "extras",
      where: "is_active = 1",
      orderBy: "id DESC",
    );
    extras = extraRows.map((e) => Extra.fromMap(e)).toList();

    final pivotRows = await db.query(
      "product_extra_options",
      where: "product_id = ?",
      whereArgs: [widget.product.id],
    );

    selectedExtras = pivotRows.map<int>((e) => e["extra_id"] as int).toSet();

    setState(() {});
  }

  Future<void> save() async {
    final db = await DbHelper.instance.database;

    await db.delete(
      "product_extra_options",
      where: "product_id = ?",
      whereArgs: [widget.product.id],
    );

    for (final exId in selectedExtras) {
      await db.insert("product_extra_options", {
        "product_id": widget.product.id,
        "extra_id": exId,
      });
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> insertExtra({required int extraId}) async {
    final db = await DbHelper.instance.database;

    await db.insert("product_extra_options", {
      "product_id": widget.product.id,
      "extra_id": extraId,
    });

    setState(() {
      selectedExtras.add(extraId);
    });
  }

  Future<void> deleteExtra({required int extraId}) async {
    final db = await DbHelper.instance.database;

    await db.delete(
      "product_extra_options",
      where: "product_id = ? AND extra_id = ?",
      whereArgs: [widget.product.id, extraId],
    );

    setState(() {
      selectedExtras.remove(extraId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Extras untuk ${widget.product.name}")),

      // floatingActionButton: FloatingActionButton.extended(
      //   onPressed: save,
      //   backgroundColor: Colors.teal,
      //   icon: const Icon(Icons.check, color: Colors.white),
      //   label: const Text("Simpan", style: TextStyle(color: Colors.white)),
      // ),
      body: extras.isEmpty
          ? const Center(
              child: Text(
                "Belum ada extras aktif",
                style: TextStyle(fontSize: 16),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: extras.length,
              itemBuilder: (_, i) {
                final ex = extras[i];
                final selected = selectedExtras.contains(ex.id);

                return GestureDetector(
                  onTap: () async {
                    if (selected) {
                      // selectedExtras.remove(ex.id);
                      await deleteExtra(extraId: ex.id!);
                    } else {
                      // selectedExtras.add(ex.id!);
                      await insertExtra(extraId: ex.id!);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.teal.withOpacity(0.15)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? Colors.teal : Colors.grey.shade300,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                          color: Colors.black.withOpacity(0.05),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: selected ? Colors.teal : Colors.grey,
                          size: 26,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Rp ${ex.price.toInt()}",
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
