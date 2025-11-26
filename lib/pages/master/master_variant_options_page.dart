import 'package:flutter/material.dart';
import 'package:kasirfood/pages/master/master_variant_option_form.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class MasterVariantOptionsPage extends StatefulWidget {
  final MasterVariant variant;

  const MasterVariantOptionsPage({super.key, required this.variant});

  @override
  State<MasterVariantOptionsPage> createState() =>
      _MasterVariantOptionsPageState();
}

class _MasterVariantOptionsPageState extends State<MasterVariantOptionsPage> {
  List<MasterVariantOption> options = [];

  @override
  void initState() {
    super.initState();
    loadOptions();
  }

  Future<void> loadOptions() async {
    final db = await DbHelper.instance.database;

    final rows = await db.query(
      "master_variant_options",
      where: "master_variant_id = ?",
      whereArgs: [widget.variant.id],
      orderBy: "id DESC",
    );

    options = rows.map((e) => MasterVariantOption.fromMap(e)).toList();

    setState(() {});
  }

  Future<void> deleteOption(int id) async {
    final db = await DbHelper.instance.database;
    await db.delete("master_variant_options", where: "id = ?", whereArgs: [id]);
    loadOptions();
  }

  Future<void> openForm({Product? product}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MasterVariantOptionFormPage(variant: widget.variant),
      ),
    );
    loadOptions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Opsi: ${widget.variant.name}")),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        label: const Text("Tambah Opsi", style: TextStyle(color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: Colors.teal,
      ),

      body: options.isEmpty
          ? const Center(
              child: Text(
                "Belum ada opsi variant",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: options.length,
              itemBuilder: (_, i) {
                final o = options[i];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                        color: Colors.black.withOpacity(0.05),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // LEFT COLUMN
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              o.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              o.price > 0
                                  ? "Tambah: Rp ${o.price.toInt()}"
                                  : "Tidak ada tambahan harga",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ACTION BUTTONS
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MasterVariantOptionFormPage(
                                    variant: widget.variant,
                                    option: o,
                                  ),
                                ),
                              );
                              loadOptions();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => deleteOption(o.id!),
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
