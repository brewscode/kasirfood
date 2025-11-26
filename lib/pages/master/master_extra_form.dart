import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class MasterExtraForm extends StatefulWidget {
  final Extra? extra;

  const MasterExtraForm({super.key, this.extra});

  @override
  State<MasterExtraForm> createState() => _MasterExtraFormState();
}

class _MasterExtraFormState extends State<MasterExtraForm> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  bool isActive = true;

  @override
  void initState() {
    super.initState();
    if (widget.extra != null) {
      _nameCtrl.text = widget.extra!.name;
      _priceCtrl.text = widget.extra!.price.toInt().toString();
      isActive = widget.extra!.isActive;
    }
  }

  Future<void> save() async {
    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim());

    if (name.isEmpty || price == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Isi semua field dengan benar")),
      );
      return;
    }

    final db = await DbHelper.instance.database;

    final ex = Extra(
      id: widget.extra?.id,
      name: name,
      price: price,
      isActive: isActive,
    );

    if (widget.extra == null) {
      await db.insert("extras", ex.toMap());
    } else {
      await db.update(
        "extras",
        ex.toMap(),
        where: "id = ?",
        whereArgs: [ex.id],
      );
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.extra != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Edit Extra" : "Tambah Extra")),

      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // NAMA EXTRA
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: "Nama Extra",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Harga Tambahan",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.money),
              ),
            ),

            const SizedBox(height: 20),

            // SWITCH AKTIF
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Aktif?",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Switch(
                  value: isActive,
                  activeColor: Colors.teal,
                  onChanged: (v) => setState(() => isActive = v),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // TOMBOL SIMPAN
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
