import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class MasterVariantOptionFormPage extends StatefulWidget {
  final MasterVariant variant;
  final MasterVariantOption? option;

  const MasterVariantOptionFormPage({
    super.key,
    required this.variant,
    this.option,
  });

  @override
  State<MasterVariantOptionFormPage> createState() =>
      _MasterVariantOptionFormPageState();
}

class _MasterVariantOptionFormPageState
    extends State<MasterVariantOptionFormPage> {
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();

    if (widget.option != null) {
      nameCtrl.text = widget.option!.name;
      priceCtrl.text = widget.option!.price.toInt().toString();
    }
  }

  Future<void> save() async {
    final db = await DbHelper.instance.database;

    final data = {
      "master_variant_id": widget.variant.id,
      "name": nameCtrl.text,
      "price": double.tryParse(priceCtrl.text) ?? 0,
    };

    if (widget.option == null) {
      await db.insert("master_variant_options", data);
    } else {
      await db.update(
        "master_variant_options",
        data,
        where: "id = ?",
        whereArgs: [widget.option!.id],
      );
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.option != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? "Edit Opsi Variant" : "Tambah Opsi Variant"),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nama Variant Group
            Text(
              widget.variant.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            // Input Nama Option
            Text(
              "Nama Opsi",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),

            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: "Nama Opsi",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Harga Tambahan",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Tombol Save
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
