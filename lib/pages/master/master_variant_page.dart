import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';
import 'master_variant_form.dart';
import 'master_variant_options_page.dart';

class MasterVariantPage extends StatefulWidget {
  const MasterVariantPage({super.key});

  @override
  State<MasterVariantPage> createState() => _MasterVariantPageState();
}

class _MasterVariantPageState extends State<MasterVariantPage> {
  List<MasterVariant> variants = [];
  Map<int, int> optionCount = {}; // master_variant_id → jumlah opsi

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final db = await DbHelper.instance.database;

    // Ambil semua kelompok variant
    final rows = await db.query("master_variants", orderBy: "id DESC");
    variants = rows.map((e) => MasterVariant.fromMap(e)).toList();

    // Hitung jumlah opsi tiap variant group
    optionCount.clear();
    for (final v in variants) {
      final countRows = await db.rawQuery(
        "SELECT COUNT(*) as c FROM master_variant_options WHERE master_variant_id = ?",
        [v.id],
      );
      optionCount[v.id!] = countRows.first["c"] as int;
    }

    setState(() {});
  }

  Future<void> deleteVariant(int id) async {
    final db = await DbHelper.instance.database;

    await db.delete(
      "master_variant_options",
      where: "master_variant_id = ?",
      whereArgs: [id],
    );

    await db.delete("master_variants", where: "id = ?", whereArgs: [id]);

    loadData();
  }

  Future<void> openForm({Product? product}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MasterVariantFormPage()),
    );
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Master Variant")),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        label: const Text(
          "Tambah Variant",
          style: TextStyle(color: Colors.white),
        ),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: Colors.teal,
      ),

      body: variants.isEmpty
          ? const Center(
              child: Text("Belum ada variant", style: TextStyle(fontSize: 16)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: variants.length,
              itemBuilder: (_, i) {
                final mv = variants[i];
                final count = optionCount[mv.id] ?? 0;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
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
                      // Icon or leading
                      CircleAvatar(
                        backgroundColor: Colors.orange.withOpacity(0.15),
                        child: const Icon(Icons.layers, color: Colors.orange),
                      ),
                      const SizedBox(width: 12),

                      // TEXT
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mv.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "$count opsi",
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ACTION BUTTONS
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.list),
                            tooltip: "Kelola Opsi",
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      MasterVariantOptionsPage(variant: mv),
                                ),
                              );
                              loadData();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit),
                            tooltip: "Edit Variant",
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      MasterVariantFormPage(variant: mv),
                                ),
                              );
                              loadData();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            tooltip: "Hapus",
                            onPressed: () => deleteVariant(mv.id!),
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
