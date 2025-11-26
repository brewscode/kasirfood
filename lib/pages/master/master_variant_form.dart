import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class MasterVariantFormPage extends StatefulWidget {
  final MasterVariant? variant;

  const MasterVariantFormPage({super.key, this.variant});

  @override
  State<MasterVariantFormPage> createState() => _MasterVariantFormPageState();
}

class _MasterVariantFormPageState extends State<MasterVariantFormPage> {
  final nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.variant != null) {
      nameCtrl.text = widget.variant!.name;
    }
  }

  Future<void> save() async {
    if (nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Nama variant harus diisi")));
      return;
    }

    final db = await DbHelper.instance.database;

    if (widget.variant == null) {
      await db.insert("master_variants", {"name": nameCtrl.text.trim()});
    } else {
      await db.update(
        "master_variants",
        {"name": nameCtrl.text.trim()},
        where: "id = ?",
        whereArgs: [widget.variant!.id],
      );
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.variant != null;

    return Scaffold(
      appBar: AppBar(title: Text(editing ? "Edit Variant" : "Tambah Variant")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // FORM CARD
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: "Nama Variant",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: save,
                icon: const Icon(Icons.check, color: Colors.white),
                label: const Text(
                  "Simpan",
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
