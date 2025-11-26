import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';
import 'master_extra_form.dart';

class MasterExtrasPage extends StatefulWidget {
  const MasterExtrasPage({super.key});

  @override
  State<MasterExtrasPage> createState() => _MasterExtrasPageState();
}

class _MasterExtrasPageState extends State<MasterExtrasPage> {
  List<Extra> extras = [];

  @override
  void initState() {
    super.initState();
    loadExtras();
  }

  Future<void> loadExtras() async {
    final db = await DbHelper.instance.database;
    final rows = await db.query("extras", orderBy: "id DESC");
    setState(() {
      extras = rows.map((e) => Extra.fromMap(e)).toList();
    });
  }

  Future<void> deleteExtra(int id) async {
    final db = await DbHelper.instance.database;
    await db.delete("extras", where: "id = ?", whereArgs: [id]);
    loadExtras();
  }

  Future<void> openForm({Extra? extra}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MasterExtraForm(extra: extra)),
    );
    loadExtras();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Master Extras")),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        label: const Text(
          "Tambah Extras",
          style: TextStyle(color: Colors.white),
        ),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: Colors.teal,
      ),

      body: extras.isEmpty
          ? const Center(
              child: Text("Belum ada extras", style: TextStyle(fontSize: 16)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: extras.length,
              itemBuilder: (_, i) {
                final ex = extras[i];

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),

                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),

                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Extra Icon
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.add_circle,
                            color: Colors.purple,
                          ),
                        ),

                        const SizedBox(width: 14),

                        // Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                "Harga: Rp ${ex.price.toInt()}",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Switch Active
                        Switch(
                          value: ex.isActive,
                          activeColor: Colors.teal,
                          onChanged: (value) async {
                            final db = await DbHelper.instance.database;
                            await db.update(
                              "extras",
                              {"is_active": value ? 1 : 0},
                              where: "id = ?",
                              whereArgs: [ex.id],
                            );
                            loadExtras();
                          },
                        ),

                        // Edit button
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => openForm(extra: ex),
                        ),

                        // Delete button
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => deleteExtra(ex.id!),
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
